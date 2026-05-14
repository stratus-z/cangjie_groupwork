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
    public var status: String
    public var applyMessage: String
    public var appliedAt: String

    public init(name: String, contactInfo: String, status!: String = "pending", applyMessage!: String = "", appliedAt!: String = "刚刚") {
        this.name = name
        this.contactInfo = contactInfo
        this.status = status
        this.applyMessage = applyMessage
        this.appliedAt = appliedAt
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
    public let taskType: String
    public let deadline: String
    public let remark: String
    public let createdAt: String
    public var status: String
    public var applications: ArrayList<Application>
    public var totalQuota: Int64
    public var recruited: Int64

    public init(
        id: Int64,
        title: String,
        salary: Int64,
        desc: String,
        publisherName: String,
        contactInfo: String,
        location: String,
        workingTime: String,
        totalQuota: Int64,
        taskType!: String = "part_time",
        deadline!: String = "",
        remark!: String = "",
        createdAt!: String = "今天",
        status!: String = "recruiting"
    ) {
        this.id = id
        this.title = title
        this.salary = salary
        this.desc = desc
        this.publisherName = publisherName
        this.contactInfo = contactInfo
        this.location = location
        this.workingTime = workingTime
        this.taskType = taskType
        this.deadline = deadline
        this.remark = remark
        this.createdAt = createdAt
        this.status = status
        this.applications = ArrayList<Application>()
        this.totalQuota = totalQuota
        this.recruited = 0
    }
}
