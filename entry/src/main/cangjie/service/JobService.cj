/**
 * Created on 2026/5/1
 */
package ohos_app_cangjie_entry.service

import ohos.net.http.*
import ohos.business_exception.BusinessException
import ohos.base.launch
import std.collection.*
import std.convert.*
import stdx.encoding.json.*
import ohos_app_cangjie_entry.models.*

public class RequestState {
    public var isLoading: Bool = false
    public var lastError: String = ""
    public var totalRequests: Int64 = 0
    public var failedRequests: Int64 = 0
    public var retryCount: Int64 = 0
}

public class JobService {
    public var currentUser: Option<User> = None
    public var lastErrorMessage: String = ""
    public let requestState = RequestState()
    
    // 模拟器访问电脑本地环境，必须用 10.0.2.2；真机请改为局域网 IP
    private let baseUrl = "http://10.0.2.2:8080" 
    private let maxRetryCount: Int64 = 1
    private var pendingRequestCount: Int64 = 0
    private var authToken: String = ""
    
    public init() {
        this.currentUser = None
        this.lastErrorMessage = ""
    }

    private func clearError() {
        this.lastErrorMessage = ""
        this.requestState.lastError = ""
    }

    public func getLastError(): String {
        return this.lastErrorMessage
    }

    public func isRequestLoading(): Bool {
        return this.requestState.isLoading
    }

    public func getRequestState(): RequestState {
        return this.requestState
    }

    private func markRequestStart() {
        this.pendingRequestCount += 1
        this.requestState.isLoading = true
        this.requestState.totalRequests += 1
    }

    private func markRequestEnd() {
        if (this.pendingRequestCount > 0) {
            this.pendingRequestCount -= 1
        }
        this.requestState.isLoading = this.pendingRequestCount > 0
    }

    private func dispatchToMainThread(callback: () -> Unit): Unit {
        launch(callback)
    }

    // ==========================================
    // 基础异步网络请求封装
    // ==========================================
    private func requestAsync(path: String, options: HttpRequestOptions, retryLeft: Int64, callback: (String) -> Unit): Unit {
        this.markRequestStart()
        let httpRequest = createHttp()
        let url = this.baseUrl + path

        httpRequest.request(url, options, { err: Option<BusinessException>, data: Option<HttpResponse> =>
            if (err.isNone()) {
                if (let Some(resp) <- data) {
                    this.markRequestEnd()
                    this.lastErrorMessage = ""
                    this.requestState.lastError = ""
                    let resultStr = match (resp.result) {
                        case HttpData.StringData(str) => str
                        case _ => ""
                    }
                    this.dispatchToMainThread({ => callback(resultStr) })
                } else {
                    this.markRequestEnd()
                    if (retryLeft > 0) {
                        this.requestState.retryCount += 1
                        httpRequest.destroy()
                        this.requestAsync(path, options, retryLeft - 1, callback)
                        return
                    }
                    this.lastErrorMessage = "网络请求失败，请稍后重试"
                    this.requestState.lastError = this.lastErrorMessage
                    this.requestState.failedRequests += 1
                    this.dispatchToMainThread({ => callback("error") })
                }
            } else {
                this.markRequestEnd()
                if (retryLeft > 0) {
                    this.requestState.retryCount += 1
                    httpRequest.destroy()
                    this.requestAsync(path, options, retryLeft - 1, callback)
                    return
                }
                this.lastErrorMessage = "网络请求失败，请稍后重试"
                this.requestState.lastError = this.lastErrorMessage
                this.requestState.failedRequests += 1
                this.dispatchToMainThread({ => callback("error") })
            }
            httpRequest.destroy()
        })
    }

    private func postAsync(path: String, bodyStr: String, callback: (String) -> Unit): Unit {
        let options = HttpRequestOptions(
            method: RequestMethod.Post,
            extraData: HttpData.StringData(bodyStr),
            expectDataType: HttpDataType.StringValue
        )
        this.requestAsync(path, options, this.maxRetryCount, callback)
    }

    private func postJsonAsync(path: String, bodyStr: String, needAuth: Bool, callback: (String) -> Unit): Unit {
        let headers = HashMap<String, String>([
            ("Content-Type", "application/json")
        ])
        if (needAuth && this.authToken.size > 0) {
            headers["Authorization"] = "Bearer " + this.authToken
        }
        let options = HttpRequestOptions(
            method: RequestMethod.Post,
            extraData: HttpData.StringData(bodyStr),
            expectDataType: HttpDataType.StringValue,
            header: headers
        )
        this.requestAsync(path, options, this.maxRetryCount, callback)
    }

    private func getAsync(path: String, callback: (String) -> Unit): Unit {
        let options = HttpRequestOptions(
            method: RequestMethod.Get,
            expectDataType: HttpDataType.StringValue
        )
        this.requestAsync(path, options, this.maxRetryCount, callback)
    }

    // ==========================================
    // 业务逻辑提取的辅助复用方法
    // ==========================================
    
    private func checkAuth(onResult: (Bool) -> Unit): Bool {
        if (this.currentUser.isNone() || this.authToken.size == 0) { 
            this.lastErrorMessage = "请先登录"
            onResult(false)
            return false 
        }
        return true
    }

    private func getBackendMessage(res: String): String {
        try {
            let obj = JsonValue.fromStr(res).asObject()
            match (obj.get("message")) {
                case Some(v) => return v.asString().getValue()
                case None => return ""
            }
        } catch (e: Exception) {
            return ""
        }
    }

    private func optionalString(json: JsonObject, field: String, fallback: String): String {
        match (json.get(field)) {
            case Some(v) => return v.asString().getValue()
            case None => return fallback
        }
    }

    private func inferTaskType(title: String, desc: String): String {
        let text = title + " " + desc
        if (text.indexOf("跑腿").isSome() || text.indexOf("代取").isSome() || text.indexOf("取件").isSome()) {
            return TaskType.errand
        }
        if (text.indexOf("辅导").isSome() || text.indexOf("家教").isSome() || text.indexOf("作业").isSome()) {
            return TaskType.tutor
        }
        if (text.indexOf("活动").isSome() || text.indexOf("志愿").isSome() || text.indexOf("协助").isSome()) {
            return TaskType.activity
        }
        if (text.indexOf("二手").isSome() || text.indexOf("转让").isSome()) {
            return TaskType.secondHand
        }
        return TaskType.partTime
    }

    private func handleResult(res: String, errorMsg: String, onResult: (Bool) -> Unit): Unit {
        if (res != "error" && this.getBackendMessage(res).size == 0) {
            onResult(true)
        } else {
            let backendMsg = this.getBackendMessage(res)
            if (backendMsg.size > 0) {
                this.lastErrorMessage = backendMsg
            } else if (this.lastErrorMessage.size == 0) {
                this.lastErrorMessage = errorMsg
            }
            onResult(false)
        }
    }

    private func parseUserLoginResult(res: String, u: User, errorMsg: String, onResult: (Bool) -> Unit): Unit {
        try {
            let obj = JsonValue.fromStr(res).asObject()
            match (obj.get("token")) {
                case Some(v) =>
                    this.authToken = v.asString().getValue()
                case None =>
                    this.lastErrorMessage = errorMsg
                    onResult(false)
                    return
            }
            match (obj.get("totalIncome")) {
                case Some(v) => u.totalIncome = v.asInt().getValue()
                case None => ()
            }
            this.currentUser = Some(u)
            onResult(true)
        } catch (e: Exception) {
            let backendMsg = this.getBackendMessage(res)
            if (backendMsg.size > 0) {
                this.lastErrorMessage = backendMsg
            } else if (this.lastErrorMessage.size == 0) {
                this.lastErrorMessage = errorMsg
            }
            onResult(false)
        }
    }

    // ==========================================
    // 业务逻辑全部改为异步回调 (Async Callback)
    // ==========================================

    public func registerUser(name: String, password: String, onResult: (Bool) -> Unit): Unit {
        this.clearError()
        let reqBody = JsonObject()
        reqBody.put("name", JsonString(name))
        reqBody.put("password", JsonString(password))
        this.postJsonAsync("/api/register", reqBody.toString(), false, { res =>
            this.handleResult(res, "注册失败：用户名已存在或请求无效", onResult)
        })
    }

    public func login(name: String, password: String, onResult: (Bool) -> Unit): Unit {
        this.clearError()
        let reqBody = JsonObject()
        reqBody.put("name", JsonString(name))
        reqBody.put("password", JsonString(password))
        this.postJsonAsync("/api/login", reqBody.toString(), false, { res =>
            this.parseUserLoginResult(res, User(name, password: password), "登录失败：用户名或密码错误", onResult)
        })
    }

    public func logout(): Unit {
        this.currentUser = None
        this.authToken = ""
    }

    public func isLoggedIn(): Bool {
        return this.currentUser.isSome()
    }

    public func switchUser(name: String, onResult: (Bool) -> Unit): Unit {
        this.clearError()
        this.lastErrorMessage = "当前后端不支持免密切换账号，请退出后重新登录"
        onResult(false)
    }

    public func getAllJobs(onResult: (ArrayList<Job>) -> Unit): Unit {
        this.clearError()
        this.getAsync("/api/getJobs", { res =>
            let jobsList = ArrayList<Job>()
            if (res == "error" || res.size == 0) { 
                onResult(jobsList)
                return 
            }

            try {
                let root = JsonValue.fromStr(res).asObject()
                let jobsJson = root["jobs"].asArray()
                var jobIndex = 0
                while (true) {
                    match (jobsJson.get(jobIndex)) {
                        case Some(jobValue) =>
                            let jobObj = jobValue.asObject()
                            let contact = match (jobObj.get("contactInfo")) {
                                case Some(v) => v.asString().getValue()
                                case None => ""
                            }
                            let location = match (jobObj.get("location")) {
                                case Some(v) => v.asString().getValue()
                                case None => ""
                            }
                            let workingTime = match (jobObj.get("workingTime")) {
                                case Some(v) => v.asString().getValue()
                                case None => ""
                            }
                            let title = jobObj["title"].asString().getValue()
                            let desc = jobObj["desc"].asString().getValue()
                            let taskType = this.optionalString(jobObj, "taskType", this.inferTaskType(title, desc))
                            let deadline = this.optionalString(jobObj, "deadline", workingTime)
                            let remark = this.optionalString(jobObj, "remark", "")
                            let createdAt = this.optionalString(jobObj, "createdAt", "今天")
                            let status = this.optionalString(jobObj, "status", TaskStatus.recruiting)
                            let j = Job(
                                jobObj["id"].asInt().getValue(),
                                title,
                                jobObj["salary"].asInt().getValue(),
                                desc,
                                jobObj["publisherName"].asString().getValue(),
                                contactInfo: contact,
                                location: location,
                                workingTime: workingTime,
                                totalQuota: jobObj["totalQuota"].asInt().getValue(),
                                taskType: taskType,
                                deadline: deadline,
                                remark: remark,
                                createdAt: createdAt,
                                status: status
                            )
                            match (jobObj.get("recruited")) {
                                case Some(v) => j.recruited = v.asInt().getValue()
                                case None => ()
                            }
                            match (jobObj.get("applications")) {
                                case Some(appValue) =>
                                    let appsJson = appValue.asArray()
                                    var appIndex = 0
                                    while (true) {
                                        match (appsJson.get(appIndex)) {
                                            case Some(appItem) =>
                                                let appObj = appItem.asObject()
                                                let applyMessage = this.optionalString(appObj, "applyMessage", "")
                                                let appliedAt = this.optionalString(appObj, "appliedAt", "刚刚")
                                                j.applications.add(Application(
                                                    appObj["name"].asString().getValue(),
                                                    appObj["contactInfo"].asString().getValue(),
                                                    status: appObj["status"].asString().getValue(),
                                                    applyMessage: applyMessage,
                                                    appliedAt: appliedAt
                                                ))
                                                appIndex++
                                            case None => break
                                        }
                                    }
                                case None => ()
                            }
                            jobsList.add(j)
                            jobIndex++
                        case None => break
                    }
                }
            } catch (e: Exception) {
                this.lastErrorMessage = "数据解析失败"
                onResult(ArrayList<Job>())
                return
            }
            onResult(jobsList)
        })
    }

    public func applyForJob(jobId: Int64, contact: String, onResult: (Bool) -> Unit): Unit {
        this.clearError()
        if (!this.checkAuth(onResult)) { return }
        let name = this.currentUser.getOrThrow().name
        let reqBody = JsonObject()
        reqBody.put("jobId", JsonInt(jobId))
        reqBody.put("name", JsonString(name))
        reqBody.put("contact", JsonString(contact))
        this.postJsonAsync("/api/apply", reqBody.toString(), true, { res =>
            this.handleResult(res, "报名失败：可能重复报名或名额已满", onResult)
        })
    }

    public func decideApplication(jobId: Int64, applicantName: String, decision: String, onResult: (Bool) -> Unit): Unit {
        this.clearError()
        if (!this.checkAuth(onResult)) { return }
        let reqBody = JsonObject()
        reqBody.put("jobId", JsonInt(jobId))
        reqBody.put("applicantName", JsonString(applicantName))
        reqBody.put("decision", JsonString(decision))
        this.postJsonAsync("/api/decideApplication", reqBody.toString(), true, { res =>
            this.handleResult(res, "操作失败：报名状态可能已变化", onResult)
        })
    }

    public func removeJob(jobId: Int64, onResult: (Bool) -> Unit): Unit {
        this.clearError()
        if (!this.checkAuth(onResult)) { return }
        let reqBody = JsonObject()
        reqBody.put("jobId", JsonInt(jobId))
        this.postJsonAsync("/api/removeJob", reqBody.toString(), true, { res =>
            this.handleResult(res, "删除失败：仅发布者可删除", onResult)
        })
    }

    public func publishJob(title: String, salary: Int64, desc: String, contactInfo: String, location: String, workingTime: String, totalQuota: Int64, onResult: (Bool) -> Unit): Unit {
        this.publishTask(title, TaskType.partTime, salary, desc, contactInfo, location, workingTime, workingTime, totalQuota, "", onResult)
    }

    public func publishTask(
        title: String,
        taskType: String,
        salary: Int64,
        desc: String,
        contactInfo: String,
        location: String,
        workingTime: String,
        deadline: String,
        totalQuota: Int64,
        remark: String,
        onResult: (Bool) -> Unit
    ): Unit {
        this.clearError()
        if (!this.checkAuth(onResult)) { return }
        let name = this.currentUser.getOrThrow().name
        let reqBody = JsonObject()
        reqBody.put("title", JsonString(title))
        reqBody.put("taskType", JsonString(taskType))
        reqBody.put("salary", JsonInt(salary))
        reqBody.put("desc", JsonString(desc))
        reqBody.put("name", JsonString(name))
        reqBody.put("contactInfo", JsonString(contactInfo))
        reqBody.put("location", JsonString(location))
        reqBody.put("workingTime", JsonString(workingTime))
        reqBody.put("deadline", JsonString(deadline))
        reqBody.put("totalQuota", JsonInt(totalQuota))
        reqBody.put("remark", JsonString(remark))
        reqBody.put("createdAt", JsonString("今天"))
        reqBody.put("status", JsonString(TaskStatus.recruiting))
        this.postJsonAsync("/api/publishJob", reqBody.toString(), true, { res =>
            this.handleResult(res, "发布失败：请检查输入后重试", onResult)
        })
    }

    public func getCurrentUser(): Option<User> {
        return this.currentUser
    }

    public func getCurrentUserName(): String {
        if (let Some(user) <- this.currentUser) {
            return user.name
        }
        return ""
    }

    public func getUserInfo(): User {
        return this.currentUser.getOrThrow()
    }
}

public type TaskService = JobService
public type ApplicationService = JobService
public type UserService = JobService
public type IncomeService = JobService
