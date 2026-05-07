/**
 * Created on 2026/5/1
 */
package ohos_app_cangjie_entry.service

import ohos.net.http.*   
import std.collection.*
import std.convert.*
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
    
    public init() {
        this.currentUser = None
        this.lastErrorMessage = ""
    }

    private func containsReservedDelimiter(value: String): Bool {
        return value.indexOf("@@").isSome() || value.indexOf("||").isSome() || value.indexOf(";;").isSome()
    }

    private func validateNoReservedDelimiter(value: String, fieldName: String): Bool {
        if (this.containsReservedDelimiter(value)) {
            this.lastErrorMessage = "${fieldName} 不能包含 @@、|| 或 ;;"
            return false
        }
        return true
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

    // ==========================================
    // 基础异步网络请求封装
    // ==========================================
    private func requestAsync(path: String, options: HttpRequestOptions, retryLeft: Int64, callback: (String) -> Unit): Unit {
        this.markRequestStart()
        let httpRequest = createHttp()
        let url = this.baseUrl + path

        httpRequest.request(url, { err, data =>
            if (err.isNone()) {
                if (let Some(resp) <- data) {
                    this.markRequestEnd()
                    this.lastErrorMessage = ""
                    this.requestState.lastError = ""
                    callback(resp.result.toString())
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
                    callback("error")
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
                callback("error")
            }
            httpRequest.destroy()
        }, options: options)
    }

    private func postAsync(path: String, bodyStr: String, callback: (String) -> Unit): Unit {
        let options = HttpRequestOptions(
            method: RequestMethod.POST,
            extraData: HttpData.STRING_DATA(bodyStr),
            expectDataType: HttpDataType.STRING
        )
        this.requestAsync(path, options, this.maxRetryCount, callback)
    }

    private func getAsync(path: String, callback: (String) -> Unit): Unit {
        let options = HttpRequestOptions(
            method: RequestMethod.GET,
            expectDataType: HttpDataType.STRING
        )
        this.requestAsync(path, options, this.maxRetryCount, callback)
    }

    // ==========================================
    // 业务逻辑全部改为异步回调 (Async Callback)
    // ==========================================

    public func registerUser(name: String, password: String, onResult: (Bool) -> Unit): Unit {
        this.clearError()
        if (!this.validateNoReservedDelimiter(name, "用户名") || !this.validateNoReservedDelimiter(password, "密码")) {
            onResult(false)
            return
        }
        let reqBody = "${name}@@${password}"
        this.postAsync("/api/register", reqBody, { res =>
            if (res == "success") {
                onResult(true)
            } else {
                if (this.lastErrorMessage.size == 0) {
                    this.lastErrorMessage = "注册失败：用户名已存在或请求无效"
                }
                onResult(false)
            }
        })
    }

    public func login(name: String, password: String, onResult: (Bool) -> Unit): Unit {
        this.clearError()
        if (!this.validateNoReservedDelimiter(name, "用户名") || !this.validateNoReservedDelimiter(password, "密码")) {
            onResult(false)
            return
        }
        let reqBody = "${name}@@${password}"
        this.postAsync("/api/login", reqBody, { res =>
            if (res.startsWith("success")) {
                let parts = res.split("@@")
                let u = User(name, password: password)
                if (parts.size >= 2) {
                    u.totalIncome = Int64.parse(parts[1])
                }
                this.currentUser = Some(u)
                onResult(true)
            } else {
                if (this.lastErrorMessage.size == 0) {
                    this.lastErrorMessage = "登录失败：用户名或密码错误"
                }
                onResult(false)
            }
        })
    }

    public func logout(): Unit {
        this.currentUser = None
    }

    public func isLoggedIn(): Bool {
        return this.currentUser.isSome()
    }

    public func switchUser(name: String, onResult: (Bool) -> Unit): Unit {
        this.clearError()
        if (!this.validateNoReservedDelimiter(name, "用户名")) {
            onResult(false)
            return
        }
        let reqBody = "${name}@@"
        this.postAsync("/api/switchUser", reqBody, { res =>
            if (res.startsWith("success")) {
                let parts = res.split("@@")
                let u = User(name)
                if (parts.size >= 2) {
                    u.totalIncome = Int64.parse(parts[1])
                }
                this.currentUser = Some(u)
                onResult(true)
            } else {
                if (this.lastErrorMessage.size == 0) {
                    this.lastErrorMessage = "切换账号失败"
                }
                onResult(false)
            }
        })
    }

    public func getAllJobs(onResult: (ArrayList<Job>) -> Unit): Unit {
        this.clearError()
        this.getAsync("/api/jobs", { res =>
            let jobsList = ArrayList<Job>()
            if (res == "error" || res.size == 0) { 
                onResult(jobsList)
                return 
            }

            try {
                let lines = res.split("\n", removeEmpty: true)
                for (line in lines) {
                    let fields = line.split("@@")
                    if (fields.size >= 10) {
                        let j = Job(Int64.parse(fields[0]), fields[1], Int64.parse(fields[2]), fields[3], fields[4], contactInfo: fields[5], location: fields[6], workingTime: fields[7], totalQuota: Int64.parse(fields[8]))
                        j.recruited = Int64.parse(fields[9])
                        if (fields.size >= 11 && fields[10].size > 0) {
                            let apps = fields[10].split("||", removeEmpty: true)
                            for (a in apps) {
                                let appParts = a.split(";;", removeEmpty: true)
                                if (appParts.size >= 3) {
                                    j.applications.append(Application(appParts[0], appParts[1], appParts[2]))
                                }
                            }
                        }
                        jobsList.append(j)
                    }
                }
            } catch (e: Exception) {
                this.lastErrorMessage = "数据解析失败：请检查输入中是否包含 @@、||、;;"
                onResult(ArrayList<Job>())
                return
            }
            onResult(jobsList)
        })
    }

    public func applyForJob(jobId: Int64, contact: String, onResult: (Bool) -> Unit): Unit {
        this.clearError()
        if (this.currentUser.isNone()) { 
            this.lastErrorMessage = "请先登录"
            onResult(false)
            return 
        }
        if (!this.validateNoReservedDelimiter(contact, "联系方式")) {
            onResult(false)
            return
        }
        let name = this.currentUser.getOrThrow().name
        let reqBody = "${jobId}@@${name}@@${contact}"
        this.postAsync("/api/apply", reqBody, { res =>
            if (res.startsWith("success")) {
                onResult(true)
            } else {
                if (this.lastErrorMessage.size == 0) {
                    this.lastErrorMessage = "报名失败：可能重复报名或名额已满"
                }
                onResult(false)
            }
        })
    }

    public func decideApplication(jobId: Int64, applicantName: String, decision: String, onResult: (Bool) -> Unit): Unit {
        this.clearError()
        if (this.currentUser.isNone()) { 
            this.lastErrorMessage = "请先登录"
            onResult(false)
            return 
        }
        let reqBody = "${jobId}@@${applicantName}@@${decision}"
        this.postAsync("/api/decideApplication", reqBody, { res =>
            if (res.startsWith("success")) {
                onResult(true)
            } else {
                if (this.lastErrorMessage.size == 0) {
                    this.lastErrorMessage = "操作失败：报名状态可能已变化"
                }
                onResult(false)
            }
        })
    }

    public func removeJob(jobId: Int64, onResult: (Bool) -> Unit): Unit {
        this.clearError()
        if (this.currentUser.isNone()) { 
            this.lastErrorMessage = "请先登录"
            onResult(false)
            return 
        }
        let name = this.currentUser.getOrThrow().name
        this.postAsync("/api/removeJob", "${jobId}@@${name}", { res =>
            if (res.startsWith("success")) {
                onResult(true)
            } else {
                if (this.lastErrorMessage.size == 0) {
                    this.lastErrorMessage = "删除失败：仅发布者可删除"
                }
                onResult(false)
            }
        })
    }

    public func publishJob(title: String, salary: Int64, desc: String, contactInfo: String, location: String, workingTime: String, totalQuota: Int64, onResult: (Bool) -> Unit): Unit {
        this.clearError()
        if (this.currentUser.isNone()) { 
            this.lastErrorMessage = "请先登录"
            onResult(false)
            return 
        }
        if (!this.validateNoReservedDelimiter(title, "标题")) { onResult(false); return }
        if (!this.validateNoReservedDelimiter(desc, "描述")) { onResult(false); return }
        if (!this.validateNoReservedDelimiter(contactInfo, "联系方式")) { onResult(false); return }
        if (!this.validateNoReservedDelimiter(location, "地点")) { onResult(false); return }
        if (!this.validateNoReservedDelimiter(workingTime, "时间")) { onResult(false); return }
        let name = this.currentUser.getOrThrow().name
        let reqBody = "${title}@@${salary}@@${desc}@@${name}@@${contactInfo}@@${location}@@${workingTime}@@${totalQuota}"
        this.postAsync("/api/publishJob", reqBody, { res =>
            if (res == "success") {
                onResult(true)
            } else {
                if (this.lastErrorMessage.size == 0) {
                    this.lastErrorMessage = "发布失败：请检查输入后重试"
                }
                onResult(false)
            }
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
