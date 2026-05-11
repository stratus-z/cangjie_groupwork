/**
 * Created on 2026/5/1
 */
package ohos_app_cangjie_entry.service

import ohos.net.http.*   
import std.collection.*
import std.convert.*
import ohos_app_cangjie_entry.models.*

public class JobService {
    public var currentUser: Option<User> = None
    
    // 模拟器访问电脑本地环境，必须用 10.0.2.2；真机请改为局域网 IP
    private let baseUrl = "http://10.0.2.2:8080" 
    
    public init() {
        this.currentUser = None
    }

    // ==========================================
    // 基础异步网络请求封装
    // ==========================================
    private func postAsync(path: String, bodyStr: String, callback: (String) -> Unit): Unit {
        let httpRequest = createHttp()
        let url = this.baseUrl + path
        
        // 🌟 修复1 & 2：一次性在构造器中完成初始化，并将字符串包裹为 HttpData
        let options = HttpRequestOptions(
            method: RequestMethod.POST,
            extraData: HttpData.STRING_DATA(bodyStr),
            expectDataType: HttpDataType.STRING
        )
        
        // 🌟 修复3：将 callback 闭包作为第二个参数，options 作为命名参数放在最后
        httpRequest.request(url, { err, data =>
            if (err.isNone()) {
                // 如果没有报错，提取出 response
                if (let Some(resp) <- data) {
                    callback(resp.result.toString())
                } else {
                    callback("error")
                }
            } else {
                callback("error")
            }
            httpRequest.destroy()
        }, options: options)
    }

    private func getAsync(path: String, callback: (String) -> Unit): Unit {
        let httpRequest = createHttp()
        let url = this.baseUrl + path
        
        // 🌟 同理，一次性在构造器中完成初始化
        let options = HttpRequestOptions(
            method: RequestMethod.GET,
            expectDataType: HttpDataType.STRING
        )
        
        // 🌟 使用正确的传参顺序和解包方式
        httpRequest.request(url, { err, data =>
            if (err.isNone()) {
                if (let Some(resp) <- data) {
                    callback(resp.result.toString())
                } else {
                    callback("error")
                }
            } else {
                callback("error")
            }
            httpRequest.destroy()
        }, options: options)
    }

    // ==========================================
    // 业务逻辑全部改为异步回调 (Async Callback)
    // ==========================================

    public func registerUser(name: String, password: String, onResult: (Bool) -> Unit): Unit {
        let reqBody = "${name}@@${password}"
        this.postAsync("/api/register", reqBody, { res =>
            onResult(res == "success")
        })
    }

    public func login(name: String, password: String, onResult: (Bool) -> Unit): Unit {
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

    public func switchUser(name: String, onResult: () -> Unit): Unit {
        let reqBody = "${name}@@"
        this.postAsync("/api/switchUser", reqBody, { res =>
            let u = User(name)
            if (res.startsWith("success")) {
                let parts = res.split("@@")
                if (parts.size >= 2) {
                    u.totalIncome = Int64.parse(parts[1])
                }
            }
            this.currentUser = Some(u)
            onResult() // 回调通知 UI 刷新
        })
    }

    public func getAllJobs(onResult: (ArrayList<Job>) -> Unit): Unit {
        this.getAsync("/api/jobs", { res =>
            let jobsList = ArrayList<Job>()
            if (res == "error" || res.size == 0) { 
                onResult(jobsList)
                return 
            }
            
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
            onResult(jobsList)
        })
    }

    public func applyForJob(jobId: Int64, contact: String, onResult: (Bool) -> Unit): Unit {
        if (this.currentUser.isNone()) { 
            onResult(false)
            return 
        }
        let name = this.currentUser.getOrThrow().name
        let reqBody = "${jobId}@@${name}@@${contact}"
        this.postAsync("/api/apply", reqBody, { res =>
            if (res.startsWith("success")) {
                onResult(true)
            } else {
                onResult(false)
            }
        })
    }

    public func decideApplication(jobId: Int64, applicantName: String, decision: String, onResult: (Bool) -> Unit): Unit {
        if (this.currentUser.isNone()) { 
            onResult(false)
            return 
        }
        let reqBody = "${jobId}@@${applicantName}@@${decision}"
        this.postAsync("/api/decideApplication", reqBody, { res =>
            onResult(res.startsWith("success"))
        })
    }

    public func removeJob(jobId: Int64, onResult: () -> Unit): Unit {
        if (this.currentUser.isNone()) { 
            onResult()
            return 
        }
        let name = this.currentUser.getOrThrow().name
        this.postAsync("/api/removeJob", "${jobId}@@${name}", { res =>
            onResult()
        })
    }

    public func publishJob(title: String, salary: Int64, desc: String, contactInfo: String, location: String, workingTime: String, totalQuota: Int64, onResult: (Bool) -> Unit): Unit {
        if (this.currentUser.isNone()) { 
            onResult(false)
            return 
        }
        let name = this.currentUser.getOrThrow().name
        let reqBody = "${title}@@${salary}@@${desc}@@${name}@@${contactInfo}@@${location}@@${workingTime}@@${totalQuota}"
        this.postAsync("/api/publishJob", reqBody, { res =>
            onResult(res == "success")
        })
    }

    public func getUserInfo(): User {
        return this.currentUser.getOrThrow()
    }
}
