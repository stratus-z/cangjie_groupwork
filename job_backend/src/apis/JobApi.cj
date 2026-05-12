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

public func register(body: String): (String, String) {
    var status: String = ""
    let respBody = JsonObject()
    let json = JsonValue.fromStr(body).asObject()
    var name: String = ""
    var password: String = ""
    match (json.get("name")) {
        case Some(v) =>
            name = v.asString().getValue()
        case None =>
            status = "400 Bad Request"
            respBody.put("message", JsonString("field 'name' not founded"))
            return (status, respBody.toString())
    }
    match (json.get("password")) {
        case Some(v) =>
            password = v.asString().getValue()
        case None =>
            status = "400 Bad Request"
            respBody.put("message", JsonString("field 'password' not founded"))
            return (status, respBody.toString())
    }
    if (users.contains(name)) {
        status = "409 Conflict"
        respBody.put("message", JsonString("user ${name} already exist"))
        return (status, respBody.toString())
    }
    else {
        users[name] = User(name, password: password)
        tokens[name] = toHexString(Random().nextBytes(32))
        status = "200 OK"
    }
    return (status, respBody.toString())
}

public func login(body: String): (String, String) {
    var status: String = ""
    let respBody = JsonObject()
    let json = JsonValue.fromStr(body).asObject()
    var name: String = ""
    var password: String = ""
    match (json.get("name")) {
        case Some(v) =>
            name = v.asString().getValue()
        case None =>
            status = "400 Bad Request"
            respBody.put("message", JsonString("field 'name' not founded"))
            return (status, respBody.toString())
    }
    match (json.get("password")) {
        case Some(v) =>
            password = v.asString().getValue()
        case None =>
            status = "400 Bad Request"
            respBody.put("message", JsonString("field 'password' not founded"))
            return (status, respBody.toString())
    }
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
        let appsJson = JsonArray()
        for(app in job.applications) {
            let appJson = JsonObject()
            appJson.put("name",JsonString(app.name))
            appJson.put("contactInfo",JsonString(app.contactInfo))
            appJson.put("status",JsonString(app.status))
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
    var jobId: Int64 = 0
    var name: String = ""
    var contact: String = ""
    match (json.get("jobId")) {
        case Some(v) =>
            jobId = v.asInt().getValue()
        case None =>
            status = "400 Bad Request"
            respBody.put("message", JsonString("field 'jobId' not founded"))
            return (status, respBody.toString())
    }
    match (json.get("name")) {
        case Some(v) =>
            name = v.asString().getValue()
        case None =>
            status = "400 Bad Request"
            respBody.put("message", JsonString("field 'name' not founded"))
            return (status, respBody.toString())
    }
    match (json.get("contact")) {
        case Some(v) =>
            contact = v.asString().getValue()
        case None =>
            status = "400 Bad Request"
            respBody.put("message", JsonString("field 'contact' not founded"))
            return (status, respBody.toString())
    }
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
    var jobId: Int64 = 0
    var applicantName: String = ""
    var decision: String = ""
    match (json.get("jobId")) {
        case Some(v) =>
            jobId = v.asInt().getValue()
        case None =>
            status = "400 Bad Request"
            respBody.put("message", JsonString("field 'jobId' not founded"))
            return (status, respBody.toString())
    }
    match (json.get("applicantName")) {
        case Some(v) =>
            applicantName = v.asString().getValue()
        case None =>
            status = "400 Bad Request"
            respBody.put("message", JsonString("field 'applicantName' not founded"))
            return (status, respBody.toString())
    }
    match (json.get("decision")) {
        case Some(v) =>
            decision = v.asString().getValue()
            if (decision != "approve" && decision != "reject") {
                status = "400 Bad Request"
                respBody.put("message", JsonString("'decision' should be 'approve' or 'reject'"))
                return (status, respBody.toString())
            }
        case None =>
            status = "400 Bad Request"
            respBody.put("message", JsonString("field 'decision' not founded"))
            return (status, respBody.toString())
    }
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
                        job.applications.remove(index .. index + 1)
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
    var jobId: Int64 = 0
    match (json.get("jobId")) {
        case Some(v) =>
            jobId = v.asInt().getValue()
        case None =>
            status = "400 Bad Request"
            respBody.put("message", JsonString("field 'jobId' not founded"))
            return (status, respBody.toString())
    }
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
    var title: String = ""
    var salary: Int64 = 0
    var desc: String = ""
    var name: String = ""
    var contactInfo: String = ""
    var location: String = ""
    var workingTime: String = ""
    var totalQuota: Int64 = 0
    match (json.get("title")) {
        case Some(v) =>
            title = v.asString().getValue()
        case None =>
            status = "400 Bad Request"
            respBody.put("message", JsonString("field 'title' not founded"))
            return (status, respBody.toString())
    }
    match (json.get("salary")) {
        case Some(v) =>
            salary = v.asInt().getValue()
        case None =>
            status = "400 Bad Request"
            respBody.put("message", JsonString("field 'salary' not founded"))
            return (status, respBody.toString())
    }
    match (json.get("desc")) {
        case Some(v) =>
            desc = v.asString().getValue()
        case None =>
            status = "400 Bad Request"
            respBody.put("message", JsonString("field 'desc' not founded"))
            return (status, respBody.toString())
    }
    match (json.get("name")) {
        case Some(v) =>
            name = v.asString().getValue()
        case None =>
            status = "400 Bad Request"
            respBody.put("message", JsonString("field 'name' not founded"))
            return (status, respBody.toString())
    }
    match (json.get("contactInfo")) {
        case Some(v) =>
            contactInfo = v.asString().getValue()
        case None =>
            status = "400 Bad Request"
            respBody.put("message", JsonString("field 'contactInfo' not founded"))
            return (status, respBody.toString())
    }
    match (json.get("location")) {
        case Some(v) =>
            location = v.asString().getValue()
        case None =>
            status = "400 Bad Request"
            respBody.put("message", JsonString("field 'location' not founded"))
            return (status, respBody.toString())
    }
    match (json.get("workingTime")) {
        case Some(v) =>
            workingTime = v.asString().getValue()
        case None =>
            status = "400 Bad Request"
            respBody.put("message", JsonString("field 'workingTime' not founded"))
            return (status, respBody.toString())
    }
    match (json.get("totalQuota")) {
        case Some(v) =>
            totalQuota = v.asInt().getValue()
        case None =>
            status = "400 Bad Request"
            respBody.put("message", JsonString("field 'totalQuota' not founded"))
            return (status, respBody.toString())
    }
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
        jobs.add(Job(nextJobId, title, salary, desc, name, contactInfo, location, workingTime, totalQuota))
        nextJobId += 1
    }
    return (status, respBody.toString())
}
