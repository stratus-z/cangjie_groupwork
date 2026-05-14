package ohos_app_cangjie_entry.models

import std.collection.ArrayList

public class TaskType {
    public static let all: String = "all"
    public static let partTime: String = "part_time"
    public static let errand: String = "errand"
    public static let tutor: String = "tutor"
    public static let activity: String = "activity"
    public static let secondHand: String = "second_hand"
    public static let other: String = "other"

    public static func label(value: String): String {
        match (value) {
            case "part_time" => return "兼职"
            case "errand" => return "跑腿"
            case "tutor" => return "学习辅导"
            case "activity" => return "活动协助"
            case "second_hand" => return "二手交易"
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
    public let contactInfo: String
    public var status: String
    public var applyMessage: String
    public var appliedAt: String

    public init(
        name: String,
        contactInfo: String,
        status!: String = ApplicationStatus.pending,
        applyMessage!: String = "",
        appliedAt!: String = "刚刚"
    ) {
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
        contactInfo!: String = "",
        location!: String = "",
        workingTime!: String = "",
        totalQuota!: Int64 = 1,
        taskType!: String = TaskType.partTime,
        deadline!: String = "",
        remark!: String = "",
        createdAt!: String = "今天",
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
        this.remark = remark
        this.createdAt = createdAt
        this.status = status
        this.applications = ArrayList<Application>()
        this.totalQuota = totalQuota
        this.recruited = 0
    }
}

public type Task = Job

public class User {
    public var name: String
    public var password: String
    public var totalIncome: Int64
    public var school: String
    public var rating: Float64

    public init(name: String, password!: String = "", school!: String = "星河大学", rating!: Float64 = 4.8) {
        this.name = name
        this.password = password
        this.totalIncome = 0
        this.school = school
        this.rating = rating
    }
}

public class UserProfile {
    public let id: String
    public let name: String
    public let school: String
    public let rating: Float64

    public init(id: String, name: String, school: String, rating: Float64) {
        this.id = id
        this.name = name
        this.school = school
        this.rating = rating
    }
}

public class PublisherInfo {
    public let name: String
    public let school: String
    public let rating: Float64

    public init(name: String, school!: String = "校内认证用户", rating!: Float64 = 4.8) {
        this.name = name
        this.school = school
        this.rating = rating
    }
}

public class IncomeRecord {
    public let taskTitle: String
    public let amount: Int64
    public let status: String
    public let settledAt: String

    public init(taskTitle: String, amount: Int64, status: String, settledAt: String) {
        this.taskTitle = taskTitle
        this.amount = amount
        this.status = status
        this.settledAt = settledAt
    }
}

public class IncomeSummary {
    public let totalEarned: Int64
    public let monthEarned: Int64
    public let earnedCount: Int64
    public let records: ArrayList<IncomeRecord>

    public init(
        totalEarned: Int64,
        monthEarned: Int64,
        earnedCount: Int64,
        records: ArrayList<IncomeRecord>
    ) {
        this.totalEarned = totalEarned
        this.monthEarned = monthEarned
        this.earnedCount = earnedCount
        this.records = records
    }
}
