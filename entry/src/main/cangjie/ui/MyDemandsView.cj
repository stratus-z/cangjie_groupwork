/**
 * Created on 2026/5/6
 */
package ohos_app_cangjie_entry.ui

import ohos.base.*
import ohos.arkui.component.*
import ohos.arkui.state_management.*
import ohos.arkui.state_macro_manage.*
import std.collection.ArrayList
import std.sync.*
import std.time.*
import ohos_app_cangjie_entry.models.Job
import ohos_app_cangjie_entry.models.Application
import ohos_app_cangjie_entry.service.JobService

@Component
public class MyDemandsView {
    var service: JobService
    @Prop var globalRefreshCounter: Int64
    var onGlobalRefresh: () -> Unit
    var onBack: () -> Unit

    @State var myJobs: ArrayList<Job> = ArrayList<Job>()
    @State var selectedJob: Option<Job> = Option<Job>.None
    @State var uiRefreshTrigger: Int64 = 0
    @State var isRefreshing: Bool = false
    @State var message: String = ""
    @State var isError: Bool = false
    private var livePollSeq: Int64 = 0

    protected override func aboutToAppear() {
        this.fetchData()
        this.startLivePolling()
    }

    protected override func aboutToDisappear() {
        this.livePollSeq++
    }

    private func startLivePolling() {
        this.livePollSeq++
        this.pollLive(this.livePollSeq)
    }

    private func pollLive(seq: Int64): Unit {
        if (seq != this.livePollSeq) {
            return
        }
        this.fetchData()
        Timer.once(Duration.millisecond * 1800, { =>
            this.pollLive(seq)
        })
    }

    func onGlobalRefreshChanged(): Unit {
        this.fetchData()
    }

    private func fetchData() {
        this.service.getAllJobs({ list =>
            let filteredJobs = ArrayList<Job>()
            let userName = this.service.getCurrentUserName()
            if (userName.size == 0) {
                this.myJobs = filteredJobs
                this.uiRefreshTrigger++
                if (this.isRefreshing) {
                    Timer.once(Duration.millisecond * 320, { =>
                        this.isRefreshing = false
                    })
                }
                return
            }
            for (job in list) {
                if (job.publisherName == userName) {
                    filteredJobs.add(job)
                }
            }
            this.myJobs = filteredJobs
            if (this.selectedJob.isSome()) {
                let selectedId = this.selectedJob.getOrThrow().id
                for (job in filteredJobs) {
                    if (job.id == selectedId) {
                        this.selectedJob = Some(job)
                        break
                    }
                }
            }
            this.uiRefreshTrigger++
            if (this.isRefreshing) {
                Timer.once(Duration.millisecond * 320, { =>
                    this.isRefreshing = false
                })
            } else {
                this.isRefreshing = false
            }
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
                PageHeaderView(title: "我发布的需求", subtitle: "查看和管理你发布的岗位", onBack: this.onBack, onRefresh: { => this.fetchData() })

                StatusMessageView(message: this.message, isError: this.isError)

                Refresh(RefreshOptions(refreshing: this.isRefreshing)) {
                    Column() {
                        if (this.myJobs.size == 0) {
                            EmptyStateView(text: "暂无发布的需求")
                        } else {
                            List(space: 15) {
                                ForEach(this.myJobs, itemGenerator: { job: Job, index: Int64 =>
                                    ListItem() {
                                        JobCard(
                                            job: job,
                                            currentUserName: this.service.getCurrentUserName(),
                                            refreshCounter: this.uiRefreshTrigger,
                                            onApply: { id: Int64, contact: String => },
                                            onDelete: { id: Int64 => this.handleDelete(id) },
                                            onCardClick: { => this.selectedJob = Some(job) }
                                        )
                                    }
                                })
                                ListItem() {
                                    Row() {}
                                        .height(118)
                                }
                            }
                            .width(92.percent)
                            .layoutWeight(1)
                            .padding(bottom: 16)
                        }
                    }
                    .width(100.percent)
                    .layoutWeight(1)
                }
                .onRefreshing({ =>
                    if (!this.isRefreshing) {
                        this.isRefreshing = true
                        this.fetchData()
                    }
                })
                .width(100.percent)
                .layoutWeight(1)
            }
        }
        .width(100.percent)
        .height(100.percent)
        .backgroundColor(UI_COLOR_PAGE_BG)
    }

    private func handleDelete(jobId: Int64) {
        let newJobs = ArrayList<Job>()
        for (i in 0..this.myJobs.size) {
            if (this.myJobs[i].id != jobId) {
                newJobs.add(this.myJobs[i])
            }
        }
        this.myJobs = newJobs
        this.uiRefreshTrigger++

        this.service.removeJob(jobId, { success =>
            if (success) {
                this.isError = false
                this.message = "删除成功"
                this.onGlobalRefresh()
            } else {
                this.isError = true
                this.message = this.service.getLastError()
                this.fetchData()
            }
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
    @State var message: String = ""
    @State var isError: Bool = false
    private var livePollSeq: Int64 = 0

    protected override func aboutToAppear() {
        this.startLivePolling()
    }

    protected override func aboutToDisappear() {
        this.livePollSeq++
    }

    private func startLivePolling(): Unit {
        this.livePollSeq++
        this.pollLive(this.livePollSeq)
    }

    private func pollLive(seq: Int64): Unit {
        if (seq != this.livePollSeq) {
            return
        }
        this.refreshCurrentJob()
        Timer.once(Duration.millisecond * 1200, { =>
            this.pollLive(seq)
        })
    }

    private func refreshCurrentJob() {
        this.service.getAllJobs({ list =>
            for (item in list) {
                if (item.id == this.job.id) {
                    this.job = item
                    this.uiRefresh++
                    return
                }
            }
        })
    }

    private func handleReject(app: Application) {
        this.isError = false
        this.message = "正在拒绝该报名..."
        this.uiRefresh++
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
                this.refreshCurrentJob()
                this.isError = false
                this.message = "已拒绝该报名"
            } else {
                this.isError = true
                this.message = this.service.getLastError()
            }
        })
    }

    private func handleApprove(app: Application) {
        this.isError = false
        this.message = "正在通过该报名..."
        this.uiRefresh++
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
                this.refreshCurrentJob()
                this.isError = false
                this.message = "已通过该报名"
            } else {
                this.isError = true
                this.message = this.service.getLastError()
            }
        })
    }

    func build() {
        Column() {
            Row() {
                Button("←")
                    .onClick({ _: ClickEvent => this.onBack() })
                    .margin(right: 20)
                    .backgroundColor(UI_COLOR_PRIMARY_SOFT)
                    .fontColor(UI_COLOR_TEXT_SECONDARY)
                    .borderRadius(UI_RADIUS_PILL)
                    .height(36)

                Text("管理报名: " + job.title)
                    .fontSize(22)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(UI_COLOR_TEXT_MAIN)
            }
            .width(100.percent)
            .margin(top: 24, bottom: 16)

            StatusMessageView(message: this.message, isError: this.isError)
            Text(this.uiRefresh.toString())
                .fontSize(1)
                .fontColor(Color.Transparent)
                .height(1)

            Text("招募进度: " + job.recruited.toString() + " / " + job.totalQuota.toString())
                .fontSize(16)
                .fontColor(UI_COLOR_TEXT_SECONDARY)
                .margin(bottom: 20)

            Text("待处理的报名:")
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(UI_COLOR_TEXT_MAIN)
                .margin(bottom: 10)

            List(space: 10) {
                ForEach(this.job.applications, itemGenerator: { app: Application, idx: Int64 =>
                    if (app.status == "pending") {
                        ListItem() {
                            Row() {
                                    Column() {
                                        Text(app.name).fontSize(17).fontWeight(FontWeight.Bold).fontColor(UI_COLOR_TEXT_MAIN)
                                        Text("联系方式: " + app.contactInfo).fontSize(13).fontColor(UI_COLOR_TEXT_SECONDARY).margin(top: 4)
                                        Row() {
                                            Text("待处理")
                                                .fontSize(11)
                                                .fontColor(UI_COLOR_WARNING)
                                        }
                                        .padding(top: 4, bottom: 4, left: 8, right: 8)
                                        .backgroundColor(Color(0xFFFFF6E8))
                                        .borderRadius(UI_RADIUS_PILL)
                                        .margin(top: 8)
                                    }.alignItems(HorizontalAlign.Start).width(50.percent)

                                Row() {
                                    Button("拒绝")
                                        .backgroundColor(UI_COLOR_DANGER)
                                        .fontColor(Color(0xFFFFFFFF))
                                        .borderRadius(UI_RADIUS_PILL)
                                        .margin(right: 6)
                                        .height(32)
                                        .onClick({ _: ClickEvent => this.handleReject(app) })

                                    Button("同意")
                                        .backgroundColor(UI_COLOR_ACCENT)
                                        .fontColor(Color(0xFFFFFFFF))
                                        .borderRadius(UI_RADIUS_PILL)
                                        .height(32)
                                        .onClick({ _: ClickEvent => this.handleApprove(app) })
                                }.width(50.percent).justifyContent(FlexAlign.End)
                            }
                            .width(100.percent)
                            .padding(top: 14, bottom: 14, left: 14, right: 14)
                            .backgroundColor(UI_COLOR_CARD_BG)
                            .borderRadius(UI_RADIUS_INPUT)
                            .shadow(radius: Float64(8), color: Color(0x0E000000))
                        }
                    }
                })
            }.width(100.percent).layoutWeight(1)

            Text("已通过的报名:")
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(UI_COLOR_TEXT_MAIN)
                .margin(top: 20, bottom: 10)

            List(space: 10) {
                ForEach(this.job.applications, itemGenerator: { app: Application, idx: Int64 =>
                    if (app.status == "approved") {
                        ListItem() {
                            Row() {
                                Column() {
                                    Text(app.name).fontSize(17).fontWeight(FontWeight.Bold).fontColor(UI_COLOR_TEXT_MAIN)
                                    Text("联系方式: " + app.contactInfo).fontSize(13).fontColor(UI_COLOR_TEXT_SECONDARY).margin(top: 4)
                                    Row() {
                                        Text("已通过")
                                            .fontSize(11)
                                            .fontColor(UI_COLOR_SUCCESS)
                                    }
                                    .padding(top: 4, bottom: 4, left: 8, right: 8)
                                    .backgroundColor(UI_COLOR_APPROVED_BG)
                                    .borderRadius(UI_RADIUS_PILL)
                                    .margin(top: 8)
                                }.alignItems(HorizontalAlign.Start)
                            }
                            .width(100.percent)
                            .padding(top: 14, bottom: 14, left: 14, right: 14)
                            .backgroundColor(UI_COLOR_APPROVED_BG)
                            .borderRadius(UI_RADIUS_INPUT)
                        }
                    }
                })
            }.width(100.percent).layoutWeight(1)
        }
        .width(92.percent)
        .height(100.percent)
        .padding(bottom: 20)
    }
}
