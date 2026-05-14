package job_backend.apis

import job_backend.data.*
import job_backend.models.*
import std.collection.*
import std.random.*
import stdx.encoding.json.*
import stdx.encoding.hex.*

func getToken(headers: HashMap<String, String>): (String, String) {
    if (headers.contains("Authorization")) {
        let parts = headers["Authorization"].split(" ")
        if (parts.size == 2 && parts[0] == "Bearer") {
            return (parts[1], "")
        }
        return ("", "wrong format in 'Authorization'")
    }
    return ("", "header 'Authorization' not founded")
}

class FieldMissing <: Exception {
    let field: String
    init(field: String) {
        this.field = field
    }
}

func requireStr(json: JsonObject, field: String): String {
    match (json.get(field)) {
        case Some(v) => v.asString().getValue()
        case None => throw FieldMissing(field)
    }
}

func requireInt(json: JsonObject, field: String): Int64 {
    match (json.get(field)) {
        case Some(v) => v.asInt().getValue()
        case None => throw FieldMissing(field)
    }
}

func optionalStr(json: JsonObject, field: String, fallback: String): String {
    match (json.get(field)) {
        case Some(v) => return v.asString().getValue()
        case None => return fallback
    }
}

public func register(body: String): (String, String) {
    var status: String = ""
    let respBody = JsonObject()
    let json = JsonValue.fromStr(body).asObject()
    try {
        let name = requireStr(json, "name")
        let password = requireStr(json ,"password")
        if (users.contains(name)) {
            status = "409 Conflict"
            respBody.put("message", JsonString("user ${name} already exist"))
        }
        else {
            users[name] = User(name, password: password)
            tokens[name] = toHexString(Random().nextBytes(32))
            status = "200 OK"
        }
    } catch (e: FieldMissing) {
        status = "400 Bad Request"
        respBody.put("message", JsonString("field '${e.field}' not founded"))
    }
    return (status, respBody.toString())
}

public func login(body: String): (String, String) {
    var status: String = ""
    let respBody = JsonObject()
    let json = JsonValue.fromStr(body).asObject()
    try {
        let name = requireStr(json, "name")
        let password = requireStr(json ,"password")
        if (!users.contains(name)) {
            status = "401 Unauthorized"
            respBody.put("message", JsonString("no such user"))
        }
        else if(users[name].password != password){
            status = "401 Unauthorized"
            respBody.put("message", JsonString("wrong password"))
        }
        else{
            status = "200 OK"
            respBody.put("token", JsonString(tokens[name]))
            respBody.put("totalIncome", JsonInt(users[name].totalIncome))
        }
    } catch (e: FieldMissing) {
        status = "400 Bad Request"
        respBody.put("message", JsonString("field '${e.field}' not founded"))
    }
    return (status, respBody.toString())
}

public func getJobs(): (String, String) {
    var status: String = "200 OK"
    let respBody = JsonObject()
    let jobsJson = JsonArray()
    for (job in jobs) {
        let jobJson = JsonObject()
        jobJson.put("id", JsonInt(job.id))
        jobJson.put("title", JsonString(job.title))
        jobJson.put("salary", JsonInt(job.salary))
        jobJson.put("desc", JsonString(job.desc))
        jobJson.put("publisherName", JsonString(job.publisherName))
        jobJson.put("contactInfo", JsonString(job.contactInfo))
        jobJson.put("location", JsonString(job.location))
        jobJson.put("workingTime", JsonString(job.workingTime))
        jobJson.put("taskType", JsonString(job.taskType))
        jobJson.put("deadline", JsonString(job.deadline))
        jobJson.put("remark", JsonString(job.remark))
        jobJson.put("createdAt", JsonString(job.createdAt))
        jobJson.put("status", JsonString(job.status))
        let appsJson = JsonArray()
        for(app in job.applications) {
            let appJson = JsonObject()
            appJson.put("name",JsonString(app.name))
            appJson.put("contactInfo",JsonString(app.contactInfo))
            appJson.put("status",JsonString(app.status))
            appJson.put("applyMessage",JsonString(app.applyMessage))
            appJson.put("appliedAt",JsonString(app.appliedAt))
            appsJson.add(appJson)
        }
        jobJson.put("applications", appsJson)
        jobJson.put("totalQuota", JsonInt(job.totalQuota))
        jobJson.put("recruited", JsonInt(job.recruited))
        jobsJson.add(jobJson)
    }
    respBody.put("jobs",jobsJson)
    return (status, respBody.toString())
}

public func apply(headers: HashMap<String, String>, body: String): (String, String) {
    var status: String = ""
    let respBody = JsonObject()
    let (token, message) = getToken(headers)
    if (token == "") {
        status = "400 Bad Request"
        respBody.put("message", JsonString(message))
        return (status, respBody.toString())
    }
    let json = JsonValue.fromStr(body).asObject()
    try {
        let jobId = requireInt(json, "jobId")
        let name = requireStr(json, "name")
        let contact = requireStr(json ,"contact")
        if (token != tokens[name]) {
            status = "401 Unauthorized"
            respBody.put("message", JsonString("you can't do this"))
            return (status, respBody.toString())
        }
        match (findJob(jobId)) {
            case Some(job) =>
                var alreadyApplied = false
                for (app in job.applications) {
                    if (app.name == name) {
                        alreadyApplied = true
                        break
                    }
                }
                if (alreadyApplied) {
                    status = "409 Conflict"
                    respBody.put("message", JsonString("already applied"))
                }
                else if (job.recruited >= job.totalQuota) {
                    status = "401 Unauthorized"
                    respBody.put("message", JsonString("no quota left"))
                }
                else {
                    status = "200 OK"
                    job.applications.add(Application(name, contact))
                }
            case None =>
                status = "401 Unauthorized"
                respBody.put("message", JsonString("no such job"))
        }
    } catch (e: FieldMissing) {
        status = "400 Bad Request"
        respBody.put("message", JsonString("field '${e.field}' not founded"))
    }
    return (status, respBody.toString())
}

public func decideApplication(headers: HashMap<String, String>, body: String): (String, String) {
    var status: String = ""
    let respBody = JsonObject()
    let (token, message) = getToken(headers)
    if (token == "") {
        status = "400 Bad Request"
        respBody.put("message", JsonString(message))
        return (status, respBody.toString())
    }
    let json = JsonValue.fromStr(body).asObject()
    try {
        let jobId = requireInt(json, "jobId")
        let applicantName = requireStr(json, "applicantName")
        let decision = requireStr(json ,"decision")
        if (!users.contains(applicantName)) {
            status = "401 Unauthorized"
            respBody.put("message", JsonString("no such user"))
            return (status, respBody.toString())
        }
        match (findJob(jobId)) {
            case Some(job) =>
                if (token != tokens[job.publisherName]) {
                    status = "401 Unauthorized"
                    respBody.put("message", JsonString("you can't do this"))
                    return (status, respBody.toString())
                }
                for (index in 0 .. job.applications.size) {
                    let app = job.applications[index]
                    if (app.name == applicantName) {
                        if (decision == "approve") {
                            if (app.status == "approved") {
                                status = "409 Conflict"
                                respBody.put("message", JsonString("already approved"))
                            }
                            else if (job.recruited >= job.totalQuota) {
                                status = "401 Unauthorized"
                                respBody.put("message", JsonString("no quota left"))
                            }
                            else {
                                status = "200 OK"
                                app.status = "approved"
                                job.recruited += 1
                                users[applicantName].totalIncome += job.salary
                            }
                        }
                        else {
                            status = "200 OK"
                            if (app.status == "approved") {
                                job.recruited -= 1
                            }
                            app.status = "rejected"
                        }
                        break
                    }
                }
                if (status == "") {
                    status = "401 Unauthorized"
                    respBody.put("message", JsonString("no such applicant"))
                }
            case None =>
                status = "401 Unauthorized"
                respBody.put("message", JsonString("no such job"))
        }
    } catch (e: FieldMissing) {
        status = "400 Bad Request"
        respBody.put("message", JsonString("field '${e.field}' not founded"))
    }
    return (status, respBody.toString())
}

public func removeJob(headers: HashMap<String, String>, body: String): (String, String) {
    var status: String = ""
    let respBody = JsonObject()
    let (token, message) = getToken(headers)
    if (token == "") {
        status = "400 Bad Request"
        respBody.put("message", JsonString(message))
        return (status, respBody.toString())
    }
    let json = JsonValue.fromStr(body).asObject()
    try {
        let jobId = requireInt(json, "jobId")
        match (findJob(jobId)) {
            case Some(job) =>
                if (token != tokens[job.publisherName]) {
                    status = "401 Unauthorized"
                    respBody.put("message", JsonString("you can't do this"))
                    return (status, respBody.toString())
                }
                status = "200 OK"
                removeJob(jobId)
            case None =>
                status = "401 Unauthorized"
                respBody.put("message", JsonString("no such job"))
        }
    } catch (e: FieldMissing) {
        status = "400 Bad Request"
        respBody.put("message", JsonString("field '${e.field}' not founded"))
    }
    return (status, respBody.toString())
}

public func publishJob(headers: HashMap<String, String>, body: String): (String, String) {
    var status: String = ""
    let respBody = JsonObject()
    let (token, message) = getToken(headers)
    if (token == "") {
        status = "400 Bad Request"
        respBody.put("message", JsonString(message))
        return (status, respBody.toString())
    }
    let json = JsonValue.fromStr(body).asObject()
    try {
        let title = requireStr(json, "title")
        let salary = requireInt(json, "salary")
        let desc = requireStr(json, "desc")
        let name = requireStr(json, "name")
        let contactInfo = requireStr(json, "contactInfo")
        let location = requireStr(json, "location")
        let workingTime = requireStr(json, "workingTime")
        let totalQuota = requireInt(json, "totalQuota")
        let taskType = optionalStr(json, "taskType", "part_time")
        let deadline = optionalStr(json, "deadline", workingTime)
        let remark = optionalStr(json, "remark", "")
        let createdAt = optionalStr(json, "createdAt", "今天")
        let jobStatus = optionalStr(json, "status", "recruiting")
        if (!users.contains(name)) {
            status = "401 Unauthorized"
            respBody.put("message", JsonString("no such user"))
        }
        else if (token != tokens[name]) {
            status = "401 Unauthorized"
            respBody.put("message", JsonString("you can't do this"))
        }
        else{
            status = "200 OK"
            jobs.add(Job(
                nextJobId,
                title,
                salary,
                desc,
                name,
                contactInfo,
                location,
                workingTime,
                totalQuota,
                taskType: taskType,
                deadline: deadline,
                remark: remark,
                createdAt: createdAt,
                status: jobStatus
            ))
            nextJobId += 1
        }
    } catch (e: FieldMissing) {
        status = "400 Bad Request"
        respBody.put("message", JsonString("field '${e.field}' not founded"))
    }
    return (status, respBody.toString())
}
