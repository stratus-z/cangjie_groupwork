package job_backend

import job_backend.apis.*
import job_backend.data.*
import job_backend.models.*
import std.collection.*
import std.io.*
import std.sync.*
import stdx.net.http.*

public let mtx = Mutex()

func readToEnd(input: InputStream): Array<Byte> {
    let buf = Array<Byte>(1024, repeat: 0)
    let result = ArrayList<Byte>()
    var len = input.read(buf)
    while (len > 0) {
        result.add(all: buf[0..len])
        len = input.read(buf)
    }
    return result.toArray()
}

func bodyOf(ctx: HttpContext): String {
    return String.fromUtf8(readToEnd(ctx.request.body))
}

func headersOf(ctx: HttpContext): HashMap<String, String> {
    let headers = HashMap<String, String>()
    for ((name, values) in ctx.request.headers) {
        for (value in values) {
            headers[name] = value
            if (name == "authorization") {
                headers["Authorization"] = value
            }
            break
        }
    }
    return headers
}

func statusCode(status: String): UInt16 {
    if (status.startsWith("200")) { return 200 }
    if (status.startsWith("400")) { return 400 }
    if (status.startsWith("401")) { return 401 }
    if (status.startsWith("404")) { return 404 }
    if (status.startsWith("409")) { return 409 }
    if (status.startsWith("500")) { return 500 }
    return 500
}

func respond(ctx: HttpContext, status: String, body: String): Unit {
    ctx.responseBuilder
        .status(statusCode(status))
        .header("Access-Control-Allow-Origin", "*")
        .header("Content-Type", "text/plain")
        .body(body)
}

func handleApi(ctx: HttpContext, expectedMethod: String, api: (HashMap<String, String>, String) -> (String, String)): Unit {
    if (ctx.request.method != expectedMethod) {
        respond(ctx, "404 Not Found", "{\"message\": \"api not found\"}")
        return
    }

    var status = ""
    var respBody = ""
    mtx.lock()
    try {
        (status, respBody) = api(headersOf(ctx), bodyOf(ctx))
    } catch (e: Exception) {
        status = "500 Internal Server Error"
        respBody = "{\"message\": \"error\"}"
    } finally {
        mtx.unlock()
    }
    respond(ctx, status, respBody)
}

func handleBodyOnlyApi(ctx: HttpContext, expectedMethod: String, api: (String) -> (String, String)): Unit {
    handleApi(ctx, expectedMethod, { _: HashMap<String, String>, body: String => api(body) })
}

main() {
    users["admin"] = User("admin", password: "123")
    tokens["admin"] = "admin-token"
    jobs.add(Job(nextJobId, "校园巡逻", 50, "负责校园晚间安全", "admin", "13800138000", "主校区", "18:00 - 22:00", 2))
    nextJobId += 1
    jobs.add(Job(nextJobId, "图书馆理员", 80, "整理图书", "admin", "13800138001", "图书馆", "08:00 - 12:00", 5))
    nextJobId += 1
    jobs.add(Job(nextJobId, "代码家教", 200, "辅导Cangjie编程", "admin", "13800138002", "线上", "周末", 1))
    nextJobId += 1

    let server = ServerBuilder()
        .addr("0.0.0.0")
        .port(8080)
        .build()

    server.distributor.register("/api/register", { ctx => handleBodyOnlyApi(ctx, "POST", register) })
    server.distributor.register("/api/login", { ctx => handleBodyOnlyApi(ctx, "POST", login) })
    server.distributor.register("/api/getJobs", { ctx =>
        if (ctx.request.method == "GET") {
            let (status, respBody) = getJobs()
            respond(ctx, status, respBody)
        } else {
            respond(ctx, "404 Not Found", "{\"message\": \"api not found\"}")
        }
    })
    server.distributor.register("/api/apply", { ctx => handleApi(ctx, "POST", apply) })
    server.distributor.register("/api/decideApplication", { ctx => handleApi(ctx, "POST", decideApplication) })
    server.distributor.register("/api/removeJob", { ctx => handleApi(ctx, "POST", removeJob) })
    server.distributor.register("/api/publishJob", { ctx => handleApi(ctx, "POST", publishJob) })

    println("Backend is running at http://127.0.0.1:8080")
    server.serve()
}
