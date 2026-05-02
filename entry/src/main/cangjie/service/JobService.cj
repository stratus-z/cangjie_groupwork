/**
 * Created on 2026/5/1
 */
package ohos_app_cangjie_entry.service

import std.collection.*
import ohos_app_cangjie_entry.models.*

public class JobService {
    public var jobs: ArrayList<Job>
    public var currentUser: Option<User> // 默认为 None，表示未登录
    public var allUsers: ArrayList<User> // 存储所有注册的用户
    
    // 假设引入了 RdbStore 实例
    // private var rdbStore: RdbStore? = None

    public init() {
        this.currentUser = None
        this.jobs = ArrayList<Job>()
        this.allUsers = ArrayList<User>()
        // 初始化数据库表结构（在真实环境中在此执行建表 SQL）
        this.initDatabase()
    }

    private func initDatabase(): Unit {
        // 例：CREATE TABLE IF NOT EXISTS users (name TEXT PRIMARY KEY, password TEXT, income INTEGER);
        // 例：CREATE TABLE IF NOT EXISTS jobs (id INTEGER PRIMARY KEY, title TEXT, ...);
        // 此处封装标准 sql 执行
    }

    // 注册账号
    public func registerUser(name: String, password: String): Bool {
        for (u in this.allUsers) {
            if (u.name == name) {
                return false // 用户名重复，注册失败
            }
        }
        let newUser = User(name, password: password)
        this.allUsers.append(newUser)
        return true
    }

    // 登录验证
    public func login(name: String, password: String): Bool {
        for (u in this.allUsers) {
            if (u.name == name && u.password == password) {
                this.currentUser = Some(u)
                return true // 匹配成功，登录成功
            }
        }
        return false // 失败
    }

    // 自动重置登录态
    public func logout(): Unit {
        this.currentUser = None
    }

    // 判断是否已登录
    public func isLoggedIn(): Bool {
        return this.currentUser.isSome()
    }

    // 切换账号（如果不存在则自动注册）
    public func switchUser(name: String): Unit {
        for (u in this.allUsers) {
            if (u.name == name) {
                this.currentUser = u
                return
            }
        }
        let newUser = User(name)
        this.allUsers.append(newUser)
        this.currentUser = newUser
    }

    // 模拟从数据库拉取列表
    public func fetchJobsFromDB(): ArrayList<Job> {
        return this.jobs
    }

    // 获取所有职位列表，深拷贝返回触发刷新
    public func getAllJobs(): ArrayList<Job> {
        let freshList = ArrayList<Job>()
        for (item in this.jobs) {
            let copy = Job(item.id, item.title, item.salary, item.desc, item.publisherName, contactInfo: item.contactInfo, location: item.location, workingTime: item.workingTime, totalQuota: item.totalQuota)
            copy.recruited = item.recruited
            for (u in item.appliedUsers) {
                copy.appliedUsers.append(u)
            }
            freshList.append(copy)
        }
        return freshList
    }

    // 报名兼职逻辑：自己不能报自己的，且一人只能报一次
    public func applyForJob(jobId: Int64): Bool {
        for (job in this.jobs) {
            if (job.id == jobId) {
                // 判断逻辑：不能是发布者自己，没报过名，且名额未满
                if (job.publisherName != this.currentUser.getOrThrow().name && 
                    !job.appliedUsers.contains(this.currentUser.getOrThrow().name) && 
                    job.recruited < job.totalQuota) {
                    
                    job.recruited++
                    job.appliedUsers.append(this.currentUser.getOrThrow().name)
                    // 模拟结算：报名成功即增加预计收入
                    this.currentUser.getOrThrow().totalIncome += job.salary
                    return true
                }
            }
        }
        return false
    }

    // 取消或删除自己发布的招满岗位的逻辑
    public func removeJob(jobId: Int64): Unit {
        var indexToRemove = -1
        for (i in 0..this.jobs.size) {
            if (this.jobs[i].id == jobId && this.jobs[i].publisherName == this.currentUser.getOrThrow().name) {
                indexToRemove = i
                break
            }
        }
        if (indexToRemove != -1) {
            this.jobs.remove(indexToRemove)
        }
    }

    // 用户自己发布需求
    public func publishJob(title: String, salary: Int64, desc: String, contactInfo: String, location: String, workingTime: String, totalQuota: Int64): Bool {
        let newId = Int64(this.jobs.size + 1)
        let job = Job(newId, title, salary, desc, this.currentUser.getOrThrow().name, contactInfo: contactInfo, location: location, workingTime: workingTime, totalQuota: totalQuota)
        this.jobs.append(job)
        return true
    }

    // 获取当前用户信息
    public func getUserInfo(): User {
        return this.currentUser.getOrThrow()
    }
}