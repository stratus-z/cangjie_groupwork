package job_backend.models

import std.collection.*

public class User {
    public var name: String
    public var password: String
    public var totalIncome: Int64 = 0

    public init(name: String, password!: String = "") {
        this.name = name
        this.password = password
    }
}

public class Application {
    public let name: String
    public let contactInfo: String
    public var status: String // "pending", "approved"

    public init(name: String, contactInfo: String, status!: String = "pending") {
        this.name = name
        this.contactInfo = contactInfo
        this.status = status
    }
}

public class Job {
    public let id: Int64
    public let title: String
    public let salary: Int64
    public let desc: String
    public let publisherName: String
    public let contactInfo: String
    public let location: String
    public let workingTime: String
    public var applications: ArrayList<Application>
    public var totalQuota: Int64
    public var recruited: Int64

    public init(id: Int64, title: String, salary: Int64, desc: String, publisherName: String, contactInfo: String, location: String, workingTime: String, totalQuota: Int64) {
        this.id = id
        this.title = title
        this.salary = salary
        this.desc = desc
        this.publisherName = publisherName
        this.contactInfo = contactInfo
        this.location = location
        this.workingTime = workingTime
        this.applications = ArrayList<Application>()
        this.totalQuota = totalQuota
        this.recruited = 0
    }
}
