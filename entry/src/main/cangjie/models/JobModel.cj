/**
 * Created on 2026/5/1
 */
package ohos_app_cangjie_entry.models

import std.collection.ArrayList

// 兼职岗位数据模型
public class Application {
    public let name: String
    public let contactInfo: String
    public var status: String

    public init(name: String, contactInfo: String, status: String) {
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

    public init(id: Int64, title: String, salary: Int64, desc: String, publisherName: String, contactInfo!: String = "", location!: String = "", workingTime!: String = "", totalQuota!: Int64 = 1) {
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

// 用户数据模型
public class User {
    public var name: String
    public var password: String  // 新增密码
    public var totalIncome: Int64

    public init(name: String, password!: String = "") {
        this.name = name
        this.password = password
        this.totalIncome = 0
    }
}
