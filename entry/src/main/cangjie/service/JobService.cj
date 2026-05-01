/**
 * Created on 2026/5/1
 */
package ohos_app_cangjie_entry.service

import std.collection.*
import ohos_app_cangjie_entry.models.*

// 模拟后端服务
public class JobService {
    public var jobs: ArrayList<Job>
    public var currentUser: User
    public var allUsers: ArrayList<User>

    public init() {
        this.allUsers = ArrayList<User>()
        let defaultUser = User("北航学子")
        this.allUsers.append(defaultUser)
        this.currentUser = defaultUser
        // 模拟连接数据库后初始化的空表或者从数据库拉取
        this.jobs = ArrayList<Job>()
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

    // 获取所有职位列表
    public func getAllJobs(): ArrayList<Job> {
        // 返回一个全新的数组实例以强制触发前端 @State 的刷新机制
        let freshList = ArrayList<Job>()
        for (item in this.jobs) {
            freshList.append(item)
        }
        return freshList
    }

    // 报名兼职逻辑：自己不能报自己的，且一人只能报一次
    public func applyForJob(jobId: Int64): Bool {
        for (job in this.jobs) {
            if (job.id == jobId) {
                // 判断逻辑：不能是发布者自己，没报过名，且名额未满
                if (job.publisherName != this.currentUser.name && 
                    !job.appliedUsers.contains(this.currentUser.name) && 
                    job.recruited < job.totalQuota) {
                    
                    job.recruited++
                    job.appliedUsers.append(this.currentUser.name)
                    // 模拟结算：报名成功即增加预计收入
                    this.currentUser.totalIncome += job.salary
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
            if (this.jobs[i].id == jobId && this.jobs[i].publisherName == this.currentUser.name) {
                indexToRemove = i
                break
            }
        }
        if (indexToRemove != -1) {
            this.jobs.remove(indexToRemove)
        }
    }

    // 用户自己发布需求
    public func publishJob(title: String, salary: Int64, desc: String, totalQuota: Int64): Bool {
        let newId = Int64(this.jobs.size + 1)
        let job = Job(newId, title, salary, desc, this.currentUser.name, totalQuota: totalQuota)
        this.jobs.append(job)
        return true
    }

    // 获取当前用户信息
    public func getUserInfo(): User {
        return this.currentUser
    }
}