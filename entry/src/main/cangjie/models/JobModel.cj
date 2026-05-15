package ohos_app_cangjie_entry.models

import std.collection.ArrayList

public class TaskType {
    public static let all: String = "all"
    public static let partTime: String = "part_time"
    public static let errand: String = "errand"
    public static let tutor: String = "tutor"
    public static let activity: String = "activity"
    public static let other: String = "other"

    public static func label(value: String): String {
        match (value) {
            case "part_time" => return "兼职"
            case "errand" => return "跑腿"
            case "tutor" => return "学习辅导"
            case "activity" => return "活动协助"
            case "other" => return "其他"
            case _ => return "全部"
        }
    }
}

public class TaskStatus {
    public static let recruiting: String = "recruiting"
    public static let reviewing: String = "reviewing"
    public static let inProgress: String = "in_progress"
    public static let completed: String = "completed"
    public static let closed: String = "closed"

    public static func label(value: String): String {
        match (value) {
            case "reviewing" => return "待审核"
            case "in_progress" => return "进行中"
            case "completed" => return "已完成"
            case "closed" => return "已关闭"
            case _ => return "招募中"
        }
    }
}

public class ApplicationStatus {
    public static let pending: String = "pending"
    public static let approved: String = "approved"
    public static let rejected: String = "rejected"
    public static let inProgress: String = "in_progress"
    public static let completed: String = "completed"

    public static func label(value: String): String {
        match (value) {
            case "approved" => return "已通过"
            case "rejected" => return "已拒绝"
            case "in_progress" => return "进行中"
            case "completed" => return "已完成"
            case _ => return "待审核"
        }
    }
}

public class Application {
    public let name: String
    public var status: String
    public var applyMessage: String
    public var appliedAt: String

    public init(
        name: String,
        status!: String = ApplicationStatus.pending,
        applyMessage!: String = "",
        appliedAt!: String = "刚刚"
    ) {
        this.name = name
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
        contactInfo!: String = "",
        location!: String = "",
        workingTime!: String = "",
        totalQuota!: Int64 = 1,
        taskType!: String = TaskType.partTime,
        deadline!: String = "",
        status!: String = TaskStatus.recruiting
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
        this.status = status
        this.applications = ArrayList<Application>()
        this.totalQuota = totalQuota
        this.recruited = 0
    }
}

public class User {
    public var name: String
    public var totalIncome: Int64

    public init(name: String) {
        this.name = name
        this.totalIncome = 0
    }
}
