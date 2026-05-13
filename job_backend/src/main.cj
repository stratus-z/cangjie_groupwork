package job_backend

import job_backend.models.*
import job_backend.data.*
import std.net.*
import std.collection.*
import std.sync.*
import std.convert.*
import job_backend.apis.*

public let mtx = Mutex()

//---@return (method, path, headers, body)
func getHttpRequest(client: TcpSocket): (String, String, HashMap<String, String>, String) {
    let buf = Array<UInt8>(1024, repeat: 0)
    var method: String = ""
    var path: String = ""
    var headers = HashMap<String,String>()
    var body: String = ""
    var bytesRead = client.read(buf)
    if (bytesRead <= 0) {
        return (method, path, headers, body)
    }
    var reqStr = String.fromUtf8(buf[0 .. bytesRead])
    // println("*******************")
    // println(reqStr)
    // println("*******************")
    let parts = reqStr.split("\r\n\r\n")
    let lines = parts[0].split("\r\n")
    let firstLineParts = lines[0].split(" ")
    var contentLength: Int64 = 0
    if (firstLineParts.size >= 2){
        method = firstLineParts[0]
        path = firstLineParts[1]
    }
    for (i in 1 .. lines.size) {
        let lineParts = lines[i].split(": ")
        if (lineParts.size==2) {
            headers[lineParts[0]]=lineParts[1]
            if (lineParts[0].toAsciiLower()=="content-length") {
                contentLength = Int64.parse(lineParts[1])
            }
        }
    }
    for (i in 1 .. parts.size) {
        body += parts[i]
    }
    while (Int64(body.size) < contentLength) {
        let chunkBuf = Array<UInt8>(1024, repeat: 0)
        let n = client.read(chunkBuf)
        if (n <= 0) { break }
        body += String.fromUtf8(chunkBuf[0 .. n])
    }
    // println(method)
    // println(path)
    // println(headers)
    // println(body)
    return (method, path, headers, body)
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
    let (method, path, headers, body) = getHttpRequest(client)
    if (method == "" || path == "") { return }
    var respBody = ""
    var status = ""
    mtx.lock()
    try {
        if (path == "/api/register" && method == "POST") {
            (status, respBody) = register(body)
        } else if (path == "/api/login" && method == "POST") {
            (status, respBody) = login(body)
        } else if (path == "/api/getJobs" && method == "GET") {
            (status, respBody) = getJobs()
        } else if (path == "/api/apply" && method == "POST") {
            (status, respBody) = apply(headers, body)
        } else if (path == "/api/decideApplication" && method == "POST") {
            (status, respBody) = decideApplication(headers, body)
        } else if (path == "/api/removeJob" && method == "POST") {
            (status, respBody) = removeJob(headers, body)
        } else if (path == "/api/publishJob" && method == "POST") {
            (status, respBody) = publishJob(headers, body)
        } else {
            status = "404 Not Found"
            respBody = "{\"message\": \"api not found\"}"
        }
    } catch (e: Exception) {
        status = "500 Internal Server Error"
        respBody = "{\"message\": \"error\"}"
    } finally {
        mtx.unlock()
    }
    
    sendHttpResponse(client, status, respBody)
}

main() {
    // Some initial data
    users["admin"] = User("admin", password: "123")
    tokens["admin"] = "admin-token"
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
