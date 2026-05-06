/**
 * Created on 2026/5/6
 */
package ohos_app_cangjie_entry.ui

import ohos.base.*
import ohos.component.*
import ohos.state_manage.*
import ohos.state_macro_manage.*
import std.collection.*
import ohos_app_cangjie_entry.models.Job
import ohos_app_cangjie_entry.models.Application
import ohos_app_cangjie_entry.service.JobService

@Component
public class MyDemandsView {
    var service: JobService
    @Watch[onGlobalRefreshChanged]
    @Prop var globalRefreshCounter: Int64
    var onGlobalRefresh: () -> Unit
    var onBack: () -> Unit

    @State var myJobs: ArrayList<Job> = ArrayList<Job>()
    @State var selectedJob: Option<Job> = Option<Job>.None
    @State var uiRefreshTrigger: Int64 = 0

    protected override func aboutToAppear() {
        this.fetchData()
    }

    func onGlobalRefreshChanged(): Unit {
        this.fetchData()
    }

    private func fetchData() {
        this.service.getAllJobs({ list =>
            let filteredJobs = ArrayList<Job>()
            let userName = this.service.getUserInfo().name
            for (job in list) {
                if (job.publisherName == userName) {
                    filteredJobs.append(job)
                }
            }
            this.myJobs = filteredJobs
            this.uiRefreshTrigger++
        })
    }

    func build() {
        Column() {
            if (this.selectedJob.isSome()) {
                JobManageView(
                    job: this.selectedJob.getOrThrow(),
                    service: this.service,
                    onBack: { => this.selectedJob = None },
                    onRefresh: { => this.onGlobalRefresh() }
                )
            } else {
                Row() {
                    Button("←")
                        .backgroundColor(Color(0xAAAAAA))
                        .margin(right: 10)
                        .onClick({ _ => this.onBack() })

                    Text("我发布的需求")
                        .fontSize(24)
                        .fontWeight(FontWeight.Bold)
                    
                    Blank()

                    Button("↻")
                        .fontSize(20)
                        .fontWeight(FontWeight.Bold)
                        .backgroundColor(Color.TRANSPARENT)
                        .fontColor(Color(0x32CD32))
                        .onClick({ _ => this.fetchData() })
                }.width(90.percent).margin(top: 20, bottom: 20)

                // 强制刷新渲染
                if (this.uiRefreshTrigger % 2 == 0) {
                    if (this.myJobs.size == 0) {
                        Column() {
                            Text("暂无发布的需求")
                                .fontSize(16)
                                .fontColor(Color(0x999999))
                                .margin(top: 50)
                        }.width(100.percent)
                    } else {
                        List(space: 15) {
                            ForEach(this.myJobs, itemGenerator: { job: Job, index: Int64 =>
                                ListItem() {
                                    JobCard(
                                        job: job,
                                        currentUserName: this.service.getUserInfo().name,
                                        refreshCounter: this.uiRefreshTrigger,
                                        onApply: { id, contact => }, // 已屏蔽
                                        onDelete: { id => this.handleDelete(id) },
                                        onCardClick: { => this.selectedJob = Some(job) }
                                    )
                                }
                            })
                        }
                        .width(90.percent)
                        .layoutWeight(1)
                        .padding(bottom: 10)
                    }
                } else {
                    if (this.myJobs.size == 0) {
                        Column() {
                            Text("暂无发布的需求")
                                .fontSize(16)
                                .fontColor(Color(0x999999))
                                .margin(top: 50)
                        }.width(100.percent)
                    } else {
                        List(space: 15) {
                            ForEach(this.myJobs, itemGenerator: { job: Job, index: Int64 =>
                                ListItem() {
                                    JobCard(
                                        job: job,
                                        currentUserName: this.service.getUserInfo().name,
                                        refreshCounter: this.uiRefreshTrigger,
                                        onApply: { id, contact => }, // 已屏蔽
                                        onDelete: { id => this.handleDelete(id) },
                                        onCardClick: { => this.selectedJob = Some(job) }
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
        }
        .width(100.percent)
        .height(100.percent)
        .backgroundColor(Color(0xF5F5F5))
    }

    private func handleDelete(jobId: Int64) {
        let newJobs = ArrayList<Job>()
        for (i in 0..this.myJobs.size) {
            if (this.myJobs[i].id != jobId) {
                newJobs.append(this.myJobs[i])
            }
        }
        this.myJobs = newJobs
        this.uiRefreshTrigger++

        this.service.removeJob(jobId, { =>
            this.onGlobalRefresh() 
        })
    }
}

@Component
class JobManageView {
    var job: Job
    var service: JobService
    var onBack: () -> Unit
    var onRefresh: () -> Unit

    @State var uiRefresh: Int64 = 0

    // 🌟 新增：将复杂的 for-in 处理逻辑抽离到类的方法中，避开 build 宏的误判
    private func handleReject(app: Application) {
        this.service.decideApplication(this.job.id, app.name, "reject", { ok =>
            if (ok) {
                for (i in 0..this.job.applications.size) {
                    if (this.job.applications[i].name == app.name) {
                        this.job.applications.remove(i..i+1)
                        break
                    }
                }
                this.uiRefresh++
                this.onRefresh()
            }
        })
    }

    // 🌟 新增：提取同意的逻辑
    private func handleApprove(app: Application) {
        this.service.decideApplication(this.job.id, app.name, "approve", { ok =>
            if (ok) {
                for (i in 0..this.job.applications.size) {
                    if (this.job.applications[i].name == app.name) {
                        this.job.applications[i].status = "approved"
                        this.job.recruited += 1
                        break
                    }
                }
                this.uiRefresh++
                this.onRefresh()
            }
        })
    }

    func build() {
        Column() {
            if (this.uiRefresh % 2 == 0) {
                Row() {
                    Button("←")
                        .onClick({ _ => this.onBack() })
                        .margin(right: 20)
                        .backgroundColor(Color(0xAAAAAA))

                    Text("管理报名: " + job.title)
                        .fontSize(18)
                        .fontWeight(FontWeight.Bold)
                }
                .width(100.percent)
                .margin(top: 20, bottom: 20)
                
                Text("招募进度: " + job.recruited.toString() + " / " + job.totalQuota.toString())
                    .fontSize(16).margin(bottom: 20)
                
                Text("待处理的报名:")
                    .fontSize(16).fontWeight(FontWeight.Bold).margin(bottom: 10)
                
                List(space: 10) {
                    ForEach(this.job.applications, itemGenerator: { app: Application, idx: Int64 =>
                        if (app.status == "pending") {
                            ListItem() {
                                Row() {
                                    Column() {
                                        Text(app.name).fontSize(16).fontWeight(FontWeight.Bold)
                                        Text("联系方式: " + app.contactInfo).fontSize(14).fontColor(Color(0x666666))
                                    }.alignItems(HorizontalAlign.Start).width(50.percent)
                                    
                                    Row() {
                                        Button("拒绝")
                                            .backgroundColor(Color(0xFF6347)).margin(right: 5).height(30)
                                             .onClick({ _ => this.handleReject(app) }) 

                                        Button("同意")
                                            .backgroundColor(Color(0x32CD32)).height(30)
                                            .enabled(this.job.recruited < this.job.totalQuota)
                                            .onClick({ _ => this.handleApprove(app) })
                                    }.width(50.percent).justifyContent(FlexAlign.End)
                                }.width(100.percent).padding(10).backgroundColor(Color(0xFFFFFFFF)).borderRadius(8)
                            }
                        }
                    })
                }.width(100.percent).layoutWeight(1)

                Text("已通过的报名:")
                    .fontSize(16).fontWeight(FontWeight.Bold).margin(top: 20, bottom: 10)
                
                List(space: 10) {
                    ForEach(this.job.applications, itemGenerator: { app: Application, idx: Int64 =>
                        if (app.status == "approved") {
                            ListItem() {
                                Row() {
                                    Column() {
                                        Text(app.name).fontSize(16).fontWeight(FontWeight.Bold)
                                        Text("联系方式: " + app.contactInfo).fontSize(14).fontColor(Color(0x666666))
                                    }.alignItems(HorizontalAlign.Start)
                                }.width(100.percent).padding(10).backgroundColor(Color(0xFFEEFFEE)).borderRadius(8)
                            }
                        }
                    })
                }.width(100.percent).layoutWeight(1)
            } else {
                Row() {
                    Button("←")
                        .onClick({ _ => this.onBack() })
                        .margin(right: 20)
                        .backgroundColor(Color(0xAAAAAA))

                    Text("管理报名: " + job.title)
                        .fontSize(18)
                        .fontWeight(FontWeight.Bold)
                }
                .width(100.percent)
                .margin(top: 20, bottom: 20)
                
                Text("招募进度: " + job.recruited.toString() + " / " + job.totalQuota.toString())
                    .fontSize(16).margin(bottom: 20)
                
                Text("待处理的报名:")
                    .fontSize(16).fontWeight(FontWeight.Bold).margin(bottom: 10)
                
                List(space: 10) {
                    ForEach(this.job.applications, itemGenerator: { app: Application, idx: Int64 =>
                        if (app.status == "pending") {
                            ListItem() {
                                Row() {
                                    Column() {
                                        Text(app.name).fontSize(16).fontWeight(FontWeight.Bold)
                                        Text("联系方式: " + app.contactInfo).fontSize(14).fontColor(Color(0x666666))
                                    }.alignItems(HorizontalAlign.Start).width(50.percent)
                                    
                                    Row() {
                                        Button("拒绝")
                                            .backgroundColor(Color(0xFF6347)).margin(right: 5).height(30)
                                             .onClick({ _ => this.handleReject(app) }) 

                                        Button("同意")
                                            .backgroundColor(Color(0x32CD32)).height(30)
                                            .enabled(this.job.recruited < this.job.totalQuota)
                                            .onClick({ _ => this.handleApprove(app) })
                                    }.width(50.percent).justifyContent(FlexAlign.End)
                                }.width(100.percent).padding(10).backgroundColor(Color(0xFFFFFFFF)).borderRadius(8)
                            }
                        }
                    })
                }.width(100.percent).layoutWeight(1)

                Text("已通过的报名:")
                    .fontSize(16).fontWeight(FontWeight.Bold).margin(top: 20, bottom: 10)
                
                List(space: 10) {
                    ForEach(this.job.applications, itemGenerator: { app: Application, idx: Int64 =>
                        if (app.status == "approved") {
                            ListItem() {
                                Row() {
                                    Column() {
                                        Text(app.name).fontSize(16).fontWeight(FontWeight.Bold)
                                        Text("联系方式: " + app.contactInfo).fontSize(14).fontColor(Color(0x666666))
                                    }.alignItems(HorizontalAlign.Start)
                                }.width(100.percent).padding(10).backgroundColor(Color(0xFFEEFFEE)).borderRadius(8)
                            }
                        }
                    })
                }.width(100.percent).layoutWeight(1)
            }
        }.width(90.percent).height(100.percent).padding(bottom: 20)
    }
}
