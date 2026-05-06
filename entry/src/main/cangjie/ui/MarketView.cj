/**
 * Created on 2026/5/1
 */
package ohos_app_cangjie_entry.ui

import ohos.base.*
import ohos.component.*
import ohos.state_manage.*
import ohos.state_macro_manage.*
import ohos.prompt_action.* 
import std.collection.*
import ohos_app_cangjie_entry.models.Job
import ohos_app_cangjie_entry.service.JobService

@Component
public class MarketView {
    var service: JobService
    @Watch[onGlobalRefreshChanged]
    @Prop var globalRefreshCounter: Int64
    var onGlobalRefresh: () -> Unit

    @State var jobs: ArrayList<Job> = ArrayList<Job>()
    @State var isPublishing: Bool = false
    @State var selectedJob: Option<Job> = Option<Job>.None
    
    // 🌟 核心修复 1：专门用于精确控制列表 UI 强刷新的触发器
    @State var uiRefreshTrigger: Int64 = 0 

    protected override func aboutToAppear() {
        this.fetchData()
    }

    // 监听全局刷新信号 (比如其他页面发布了新工作)
    func onGlobalRefreshChanged(): Unit {
        this.fetchData()
    }

    // 🌟 核心修复 2：封装统一的数据获取方法
    private func fetchData() {
        this.service.getAllJobs({ list =>
            this.jobs = list
            // 必须在“拿到最新数据后”，再让 UI 强制重建！
            this.uiRefreshTrigger++ 
        })
    }

    func build() {
        Column() {
            if (this.isPublishing) {
                PublishView(
                    onPublish: { title, salary, desc, contactInfo, location, workingTime, quota =>
                        this.service.publishJob(title, salary, desc, contactInfo, location, workingTime, quota, { success =>
                            if (success) {
                                this.onGlobalRefresh()
                                this.isPublishing = false
                            }
                        })
                    },
                    onCancel: { =>
                        this.isPublishing = false
                    }
                )
            } else if (this.selectedJob.isSome()) {
                JobDetailView(
                    job: this.selectedJob.getOrThrow(),
                    currentUserName: this.service.getUserInfo().name,
                    onBack: { => this.selectedJob = None },
                    onApply: { id => 
                        this.handleApply(id)
                        this.selectedJob = None 
                    },
                    onDelete: { id => 
                        this.handleDelete(id)
                        this.selectedJob = None 
                    }
                )
            } else {
                Row() {
                    Text("校园兼职集市")
                        .fontSize(24)
                        .fontWeight(FontWeight.Bold)
                        .margin(top: 20, bottom: 20)
                    
                    Blank()

                    Button("↻")
                        .fontSize(20)
                        .fontWeight(FontWeight.Bold)
                        .backgroundColor(Color.TRANSPARENT)
                        .fontColor(Color(0x32CD32))
                        .margin(right: 10)
                        .onClick({ _ =>
                            this.fetchData() // 直接调用 fetchData 拉取最新数据
                        })
                    
                    Button("发布需求")
                        .onClick({ _ => this.isPublishing = true })
                        .margin(top: 20, bottom: 20)
                }.width(90.percent)

                // 🌟 使用专门的 uiRefreshTrigger 进行渲染
                if (this.uiRefreshTrigger % 2 == 0) {
                    List(space: 15) {
                        ForEach(this.jobs, itemGenerator: { job: Job, index: Int64 =>
                            ListItem() {
                                JobCard(
                                    job: job,
                                    currentUserName: this.service.getUserInfo().name,
                                    refreshCounter: this.uiRefreshTrigger,
                                    onApply: { id => this.handleApply(id) },
                                    onDelete: { id => this.handleDelete(id) },
                                    onClick: { => this.selectedJob = Some(job) }
                                )
                            }
                        })
                    }
                    .width(90.percent)
                    .layoutWeight(1) // 使用 layoutWeight(1) 使其自动占据剩余空间
                    .padding(bottom: 10) // 轻微留白即可
                } else {
                    List(space: 15) {
                        ForEach(this.jobs, itemGenerator: { job: Job, index: Int64 =>
                            ListItem() {
                                JobCard(
                                    job: job,
                                    currentUserName: this.service.getUserInfo().name,
                                    refreshCounter: this.uiRefreshTrigger,
                                    onApply: { id => this.handleApply(id) },
                                    onDelete: { id => this.handleDelete(id) },
                                    onClick: { => this.selectedJob = Some(job) }
                                )
                            }
                        })
                    }
                    .width(90.percent)
                    .layoutWeight(1)
                    .padding(bottom: 10)
                }
            }
        }
        .width(100.percent)
        .height(100.percent)
        .backgroundColor(Color(0xF5F5F5))
    }

    private func handleApply(jobId: Int64) {
        // 🌟 核心修复 3：乐观更新 (Optimistic Update)
        // 用户点击报名后，无需等待网络请求，直接在本地假装已经成功，瞬间改变UI！
        for (i in 0..this.jobs.size) {
            if (this.jobs[i].id == jobId) {
                this.jobs[i].recruited += 1
                this.jobs[i].appliedUsers.append(this.service.getUserInfo().name)
                break
            }
        }
        this.uiRefreshTrigger++ // 立刻刷新本地UI，消除延迟感
        
        // 同时在后台默默发送真实的请求给后端
        this.service.applyForJob(jobId, { success =>
            if (success) {
                // 如果后端成功，通知外部（如让个人中心的余额也增加）
                this.onGlobalRefresh() 
            } else {
                // 容错：如果后端网络断开导致失败，则重新拉取真实数据纠正回原来的界面
                this.fetchData() 
            }
        })
    }

    private func handleDelete(jobId: Int64) {
        // 🌟 核心修复 4：乐观更新 (立刻在界面上移除该卡片)
        let newJobs = ArrayList<Job>()
        for (i in 0..this.jobs.size) {
            if (this.jobs[i].id != jobId) {
                newJobs.append(this.jobs[i])
            }
        }
        this.jobs = newJobs
        this.uiRefreshTrigger++ // 立刻刷新本地UI

        this.service.removeJob(jobId, { =>
            this.onGlobalRefresh() 
        })
    }
}

// 独立的商品(职位)卡片组件
@Component
class JobCard {
    let job: Job
    let currentUserName: String
    let refreshCounter: Int64
    let onApply: (Int64) -> Unit
    let onDelete: (Int64) -> Unit
    let onClick: () -> Unit

    func build() {
        Row() {
            Column() {
                Text(job.title)
                    .fontSize(18)
                    .fontWeight(FontWeight.Medium)
                Text("发布人: " + job.publisherName)
                    .fontSize(12)
                    .fontColor(Color(0x999999))
                    .margin(top: 2)
            }
            .alignItems(HorizontalAlign.Start)
            .width(60.percent)

            Column() {
                Text("￥${job.salary}")
                    .fontSize(18)
                    .fontColor(Color(0xFF4500))
                    .fontWeight(FontWeight.Bold)

                Text("(${job.recruited}/${job.totalQuota})")
                    .fontSize(12)
                    .fontColor(if (job.recruited >= job.totalQuota) { Color(0xFF0000) } else { Color(0x666666) })
                    .margin(top: 5)

                Row() {
                    if (this.job.publisherName == this.currentUserName) {
                        Button("删除")
                            .width(50)
                            .height(30)
                            .margin(top: 10, right: 5)
                            .backgroundColor(Color(0xFF6347))
                            .onClick({ _ => onDelete(job.id) })
                    }

                    Button(if (job.recruited >= job.totalQuota) { "已满" } else if (this.job.appliedUsers.contains(this.currentUserName)) { "已报" } else { "报名" })
                        .width(60)
                        .height(30)
                        .margin(top: 10)
                        .enabled(!this.job.appliedUsers.contains(this.currentUserName) && !(job.recruited >= job.totalQuota) && !(this.job.publisherName == this.currentUserName))
                        .onClick({ _ => onApply(job.id) })
                }
            }
            .alignItems(HorizontalAlign.End)
            .width(40.percent)
        }
        .padding(15)
        .backgroundColor(Color(0xFFFFFF))
        .borderRadius(10)
        .width(100.percent)
        .onClick({ _ => this.onClick() })
    }
}

@Component
class JobDetailView {
    let job: Job
    let currentUserName: String
    let onBack: () -> Unit
    let onApply: (Int64) -> Unit
    let onDelete: (Int64) -> Unit

    func build() {
        Column() {
            Row() {
                Button("←")
                    .onClick({ _ => this.onBack() })
                    .margin(right: 20)
                    .backgroundColor(Color(0xAAAAAA))

                Text("需求详情")
                    .fontSize(24)
                    .fontWeight(FontWeight.Bold)
            }
            .width(100.percent)
            .margin(top: 20, bottom: 20)

            Column() {
                Text(job.title)
                    .fontSize(22)
                    .fontWeight(FontWeight.Bold)
                    .margin(bottom: 10)

                Text("发布人: " + job.publisherName)
                    .fontSize(16)
                    .fontColor(Color(0x666666))
                    .margin(bottom: 5)

                Text("薪酬: ￥" + job.salary.toString())
                    .fontSize(18)
                    .fontColor(Color(0xFF4500))
                    .fontWeight(FontWeight.Bold)
                    .margin(bottom: 5)

                Text("招募进度: " + job.recruited.toString() + " / " + job.totalQuota.toString())
                    .fontSize(16)
                    .margin(bottom: 5)

                Text("工作地点: " + if(job.location.size > 0) { job.location } else { "未指定" })
                    .fontSize(16)
                    .margin(bottom: 5)

                Text("工作时间: " + if(job.workingTime.size > 0) { job.workingTime } else { "随时" })
                    .fontSize(16)
                    .margin(bottom: 5)

                Text("联系方式: " + if(job.contactInfo.size > 0) { job.contactInfo } else { "未提供" })
                    .fontSize(16)
                    .margin(bottom: 20)

                Text("需求描述:")
                    .fontSize(18)
                    .fontWeight(FontWeight.Medium)
                    .margin(bottom: 10)

                Text(job.desc)
                    .fontSize(16)
                    .fontColor(Color(0x333333))
                    .margin(bottom: 30)

                Row() {
                    if (this.job.publisherName == this.currentUserName) {
                        Button("删除发布")
                            .width(120)
                            .height(40)
                            .margin(right: 15)
                            .backgroundColor(Color(0xFF6347))
                            .onClick({ _ => this.onDelete(job.id) })
                    }

                    Button(if (job.recruited >= job.totalQuota) { "已满员" } else if (this.job.appliedUsers.contains(this.currentUserName)) { "已报名" } else { "报名兼职" })
                        .width(120)
                        .height(40)
                        .enabled(!this.job.appliedUsers.contains(this.currentUserName) && !(job.recruited >= job.totalQuota) && !(this.job.publisherName == this.currentUserName))
                        .onClick({ _ => this.onApply(job.id) })
                }
            }
            .alignItems(HorizontalAlign.Start)
            .padding(20)
            .backgroundColor(Color(0xFFFFFF))
            .borderRadius(10)
            .width(90.percent)
        }
        .width(100.percent)
        .height(100.percent)
        .backgroundColor(Color(0xF5F5F5))
    }
}