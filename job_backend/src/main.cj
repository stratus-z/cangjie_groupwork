package job_backend

import std.net.*
import std.collection.*
import std.sync.*
import std.convert.*

class User {
    var name: String
    var password: String
    var totalIncome: Int64 = 0

    init(name: String, password!: String = "") {
        this.name = name
        this.password = password
    }
}

class Application {
    let name: String
    let contactInfo: String
    var status: String // "pending", "approved"

    init(name: String, contactInfo: String, status!: String = "pending") {
        this.name = name
        this.contactInfo = contactInfo
        this.status = status
    }
}

class Job {
    let id: Int64
    let title: String
    let salary: Int64
    let desc: String
    let publisherName: String
    let contactInfo: String
    let location: String
    let workingTime: String
    var applications: ArrayList<Application> = ArrayList<Application>()
    var totalQuota: Int64
    var recruited: Int64 = 0

    init(id: Int64, title: String, salary: Int64, desc: String, publisherName: String, contactInfo: String, location: String, workingTime: String, totalQuota: Int64) {
        this.id = id
        this.title = title
        this.salary = salary
        this.desc = desc
        this.publisherName = publisherName
        this.contactInfo = contactInfo
        this.location = location
        this.workingTime = workingTime
        this.totalQuota = totalQuota
    }
}

let users = HashMap<String, User>()
let jobs = ArrayList<Job>()
var nextJobId: Int64 = 1
let mtx = Mutex()

func getHttpRequest(client: TcpSocket): (String, String, String) {
    let buf = Array<UInt8>(1024, repeat: 0)
    var bytesRead = client.read(buf)
    if (bytesRead <= 0) { return ("", "", "") }
    var reqStr = String.fromUtf8(buf[0..bytesRead])
    
    // Find double newline "\r\n\r\n"
    var headerEnd = reqStr.indexOf("\r\n\r\n")
    var contentLength: Int64 = 0
    if (headerEnd.isSome()) {
        let idx = headerEnd.getOrThrow()
        let headers = reqStr[0..idx]
        // Parse content length natively without regex
        let lines = headers.split("\r\n")
        for (line in lines) {
            if (line.toAsciiLower().startsWith("content-length:")) {
                let parts = line.split(":")
                if (parts.size >= 2) {
                    let lenStr = parts[1].trimAscii()
                    contentLength = Int64.parse(lenStr)
                }
            }
        }
        
        var body = reqStr[idx + 4 .. reqStr.size]
        while (Int64(body.size) < contentLength) {
            let chunkBuf = Array<UInt8>(1024, repeat: 0)
            let n = client.read(chunkBuf)
            if (n <= 0) { break }
            body += String.fromUtf8(chunkBuf[0..n])
        }
        
        // Parse method and path
        let flines = headers.split("\r\n")
        if (flines.size > 0) {
            let firstLineParts = flines[0].split(" ")
            if (firstLineParts.size >= 2) {
                return (firstLineParts[0], firstLineParts[1], body)
            }
        }
    }
    return ("", "", "")
}

func sendHttpResponse(client: TcpSocket, statusCode: String, body: String) {
    let response = "HTTP/1.1 ${statusCode}\r\n" +
                   "Access-Control-Allow-Origin: *\r\n" +
                   "Content-Type: text/plain\r\n" +
                   "Content-Length: ${body.size}\r\n" +
                   "Connection: close\r\n\r\n" +
                   body
    client.write(response.toArray())
}

func handleConnection(client: TcpSocket) {
    let (method, path, body) = getHttpRequest(client)
    if (method == "" || path == "") { return }
    
    var respBody = ""
    var status = "200 OK"
    
    mtx.lock()
    try {
        if (path == "/api/register" && method == "POST") {
            let parts = body.split("@@")
            if (parts.size >= 2) {
                let name = parts[0]
                let password = parts[1]
                if (users.contains(name)) {
                    respBody = "error"
                } else {
                    users[name] = User(name, password: password)
                    respBody = "success"
                }
            } else {
                respBody = "error"
            }
        } else if (path == "/api/login" && method == "POST") {
            let parts = body.split("@@")
            if (parts.size >= 2) {
                let name = parts[0]
                let password = parts[1]
                if (users.contains(name) && users[name].password == password) {
                    respBody = "success@@${users[name].totalIncome}"
                } else {
                    respBody = "error"
                }
            } else {
                respBody = "error"
            }
        } else if (path == "/api/switchUser" && method == "POST") {
            let parts = body.split("@@")
            if (parts.size >= 2) {
                let name = parts[0]
                let password = parts[1]
                if (users.contains(name) && users[name].password == password) {
                    respBody = "success@@${users[name].totalIncome}"
                } else {
                    respBody = "error"
                }
            } else {
                respBody = "error"
            }
        } else if (path == "/api/jobs" && method == "GET") {
            let sb = StringBuilder()
            for (j in jobs) {
                sb.append("${j.id}@@${j.title}@@${j.salary}@@${j.desc}@@${j.publisherName}@@${j.contactInfo}@@${j.location}@@${j.workingTime}@@${j.totalQuota}@@${j.recruited}@@")
                for (i in 0..j.applications.size) {
                    let app = j.applications[i]
                    sb.append("${app.name};;${app.contactInfo};;${app.status}")
                    if (i < j.applications.size - 1) {
                        sb.append("||")
                    }
                }
                sb.append("\n")
            }
            respBody = sb.toString()
        } else if (path == "/api/apply" && method == "POST") {
            let parts = body.split("@@")
            if (parts.size >= 3) {
                let jobId = Int64.parse(parts[0])
                let name = parts[1]
                let contact = parts[2]
                var foundJob: Option<Job> = None
                for (j in jobs) {
                    if (j.id == jobId) {
                        foundJob = Some(j)
                        break
                    }
                }
                if (foundJob.isSome()) {
                    let j = foundJob.getOrThrow()
                    var alreadyApplied = false
                    for (app in j.applications) {
                        if (app.name == name) {
                            alreadyApplied = true
                            break
                        }
                    }
                    if (!alreadyApplied && j.recruited < j.totalQuota) {
                        j.applications.add(Application(name, contact))
                        respBody = "success"
                    } else {
                        respBody = "error"
                    }
                } else {
                    respBody = "error"
                }
            } else {
                respBody = "error"
            }
        } else if (path == "/api/decideApplication" && method == "POST") {
            let parts = body.split("@@")
            if (parts.size >= 3) {
                let jobId = Int64.parse(parts[0])
                let applicantName = parts[1]
                let decision = parts[2] // "approve" or "reject"
                var foundJob: Option<Job> = None
                for (j in jobs) {if (j.id == jobId) {foundJob = Some(j); break}}
                if (foundJob.isSome()) {
                    let j = foundJob.getOrThrow()
                    var appNode: Option<Application> = None
                    var appIdx = -1
                    for (i in 0..j.applications.size) {
                        if (j.applications[i].name == applicantName) {
                            appNode = Some(j.applications[i])
                            appIdx = i
                            break
                        }
                    }
                    if (appNode.isSome() && appNode.getOrThrow().status == "pending") {
                        if (decision == "approve") {
                            if (j.recruited < j.totalQuota) {
                                appNode.getOrThrow().status = "approved"
                                j.recruited += 1
                                if (users.contains(applicantName)) {
                                    users[applicantName].totalIncome += j.salary
                                } else {
                                    let u = User(applicantName)
                                    u.totalIncome = j.salary
                                    users[applicantName] = u
                                }
                                respBody = "success"
                            } else {
                                respBody = "error"
                            }
                        } else if (decision == "reject") {
                            j.applications.remove(appIdx..appIdx+1)
                            respBody = "success"
                        } else {
                            respBody = "error"
                        }
                    } else {
                        respBody = "error"
                    }
                } else {
                    respBody = "error"
                }
            } else {
                respBody = "error"
            }
        } else if (path == "/api/removeJob" && method == "POST") {
            let parts = body.split("@@")
            if (parts.size >= 2) {
                let jobId = Int64.parse(parts[0])
                let name = parts[1]
                var idx = -1
                for (i in 0..jobs.size) {
                    if (jobs[i].id == jobId && jobs[i].publisherName == name) {
                        idx = i
                        break
                    }
                }
                if (idx >= 0) {
                    jobs.remove(idx..idx+1)
                    respBody = "success"
                } else {
                    respBody = "error"
                }
            } else {
                respBody = "error"
            }
        } else if (path == "/api/publishJob" && method == "POST") {
            let parts = body.split("@@")
            if (parts.size >= 8) {
                let title = parts[0]
                let salary = Int64.parse(parts[1])
                let desc = parts[2]
                let name = parts[3]
                let contactInfo = parts[4]
                let location = parts[5]
                let workingTime = parts[6]
                let totalQuota = Int64.parse(parts[7])
                
                let j = Job(nextJobId, title, salary, desc, name, contactInfo, location, workingTime, totalQuota)
                nextJobId += 1
                jobs.add(j)
                respBody = "success"
            } else {
                respBody = "error"
            }
        } else {
            status = "404 Not Found"
            respBody = "Not Found"
        }
    } catch (e: Exception) {
        status = "500 Internal Server Error"
        respBody = "Error"
    } finally {
        mtx.unlock()
    }
    
    sendHttpResponse(client, status, respBody)
}

main() {
    // Some initial data
    users["admin"] = User("admin", password: "123")
    jobs.add(Job(nextJobId, "校园巡逻", 50, "负责校园晚间安全", "admin", "13800138000", "主校区", "18:00 - 22:00", 2))
    nextJobId += 1
    jobs.add(Job(nextJobId, "图书馆理员", 80, "整理图书", "admin", "13800138001", "图书馆", "08:00 - 12:00", 5))
    nextJobId += 1
    jobs.add(Job(nextJobId, "代码家教", 200, "辅导Cangjie编程", "admin", "13800138002", "线上", "周末", 1))
    nextJobId += 1

    let serverSocket = TcpServerSocket(bindAt: 8080)
    serverSocket.bind()
    println("Backend is running at http://127.0.0.1:8080")

    while (true) {
        let client = serverSocket.accept()
        spawn {
            try {
                handleConnection(client)
            } catch (e: Exception) {
                // Ignore connection errors
            } finally {
                client.close()
            }
        }
    }
}