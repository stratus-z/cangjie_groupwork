package ohos_app_cangjie_entry.ui

import ohos.base.*
import ohos.arkui.component.*
import ohos.arkui.state_management.*
import ohos.arkui.state_macro_manage.*
import std.collection.ArrayList
import std.sync.*
import std.time.*
import ohos_app_cangjie_entry.models.*
import ohos_app_cangjie_entry.service.JobService

@Component
public class MyDemandsView {
    var service: JobService
    @Prop var globalRefreshCounter: Int64
    var onGlobalRefresh: () -> Unit
    var onBack: () -> Unit

    @State var myJobs: ArrayList<Job> = ArrayList<Job>()
    @State var visibleJobs: ArrayList<Job> = ArrayList<Job>()
    @State var selectedJob: Option<Job> = Option<Job>.None
    @State var selectedStatus: String = TaskType.all
    @State var deletingJobId: Int64 = -1
    @State var showDeleteDialog: Bool = false
    @State var isRefreshing: Bool = false
    @State var message: String = ""
    @State var isError: Bool = false
    private var livePollSeq: Int64 = 0

    protected override func aboutToAppear(): Unit {
        this.fetchData()
        this.startLivePolling()
    }

    protected override func aboutToDisappear(): Unit {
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
        Timer.once(Duration.millisecond * 2200, { => this.pollLive(seq) })
    }

    func onGlobalRefreshChanged(): Unit {
        this.fetchData()
    }

    private func startManualRefresh(): Unit {
        this.isRefreshing = true
        this.isError = false
        this.message = "正在刷新..."
        this.fetchData()
    }

    private func finishRefresh(text: String, error: Bool): Unit {
        if (this.isRefreshing) {
            this.isRefreshing = false
            this.isError = error
            this.message = text
        } else if (error) {
            this.isError = true
            this.message = text
        }
    }

    private func applyFilter(): Unit {
        let filtered = ArrayList<Job>()
        for (job in this.myJobs) {
            if (this.selectedStatus == TaskType.all || statusForJob(job) == this.selectedStatus) {
                filtered.add(job)
            }
        }
        this.visibleJobs = filtered
    }

    private func fetchData() {
        this.service.getAllJobs({ list =>
            let filteredJobs = ArrayList<Job>()
            let userName = this.service.getCurrentUserName()
            for (job in list) {
                if (job.publisherName == userName) {
                    filteredJobs.add(job)
                }
            }
            this.myJobs = filteredJobs
            this.applyFilter()
            if (this.selectedJob.isSome()) {
                let selectedId = this.selectedJob.getOrThrow().id
                for (job in filteredJobs) {
                    if (job.id == selectedId) {
                        this.selectedJob = Some(job)
                        break
                    }
                }
            }
            if (list.size == 0 && this.service.getLastError().size > 0) {
                this.finishRefresh(this.service.getLastError(), true)
            } else if (this.isRefreshing) {
                this.finishRefresh("刷新完成，已同步我的发布", false)
            } else {
                this.isRefreshing = false
            }
        })
    }

    private func totalPending(): Int64 {
        var count = 0
        for (job in this.myJobs) {
            count += taskMetrics(job).pendingApplications
        }
        return count
    }

    private func expectedCost(): Int64 {
        var amount = 0
        for (job in this.myJobs) {
            amount += taskMetrics(job).expectedCost
        }
        return amount
    }

    private func requestDelete(jobId: Int64): Unit {
        this.deletingJobId = jobId
        this.showDeleteDialog = true
    }

    private func confirmDelete(): Unit {
        let jobId = this.deletingJobId
        this.showDeleteDialog = false
        this.service.removeJob(jobId, { success =>
            if (success) {
                this.isError = false
                this.message = "已关闭并删除该任务"
                this.fetchData()
                this.onGlobalRefresh()
            } else {
                this.isError = true
                this.message = this.service.getLastError()
            }
        })
    }

    func build() {
        Stack() {
            Column() {
                if (this.selectedJob.isSome()) {
                    JobManageView(
                        job: this.selectedJob.getOrThrow(),
                        service: this.service,
                        onBack: { => this.selectedJob = None },
                        onRefresh: { => this.onGlobalRefresh() }
                    )
                } else {
                    Column() {
                        Row() {
                            Column() {
                                Text("我的发布")
                                    .fontSize(UI_FONT_SIZE_HERO)
                                    .fontWeight(FontWeight.Bold)
                                    .fontColor(Color(0xFFFFFFFF))
                                Text("管理任务与报名审核")
                                    .fontSize(UI_FONT_SIZE_HINT)
                                    .fontColor(Color(0xDFFFFFFF))
                                    .margin(top: 4)
                            }
                            .alignItems(HorizontalAlign.Start)
                            Blank()
                            StatusTag(status: TaskStatus.reviewing, text: "发布者")
                        }
                        .width(100.percent)
                    }
                    .width(92.percent)
                    .padding(top: 22, bottom: 22, left: 18, right: 18)
                    .borderRadius(24)
                    .backgroundColor(UI_COLOR_PRIMARY)
                    .margin(top: 18, bottom: 16)
                    .shadow(radius: Float64(18), color: Color(0x242F6BFF))

                    Column() {
                        StatusFilterBar(
                            selectedStatus: this.selectedStatus,
                            onStatusChange: { value =>
                                this.selectedStatus = value
                                this.applyFilter()
                            }
                        )
                    }
                    .width(92.percent)

                    StatusMessageView(message: this.message, isError: this.isError)

                    Refresh(RefreshOptions(refreshing: this.isRefreshing)) {
                        Column() {
                            if (this.visibleJobs.size == 0) {
                                EmptyStateView(text: "这里会展示你发布过的任务，以及待审核报名。")
                            } else {
                                List(space: 14) {
                                    ForEach(this.visibleJobs, itemGenerator: { job: Job, index: Int64 =>
                                        ListItem() {
                                            Column() {
                                                TaskCard(
                                                    job: job,
                                                    currentUserName: this.service.getCurrentUserName(),
                                                    onCardClick: { => this.selectedJob = Some(job) }
                                                )
                                                Row() {
                                                    Button("审核报名")
                                                        .layoutWeight(1)
                                                        .height(38)
                                                        .borderRadius(UI_RADIUS_BUTTON)
                                                        .backgroundColor(UI_COLOR_PRIMARY)
                                                        .fontColor(Color(0xFFFFFFFF))
                                                        .margin(right: 10)
                                                        .onClick({ _: ClickEvent => this.selectedJob = Some(job) })
                                                    Button("关闭")
                                                        .width(88)
                                                        .height(38)
                                                        .borderRadius(UI_RADIUS_BUTTON)
                                                        .backgroundColor(UI_COLOR_DANGER_SOFT)
                                                        .fontColor(UI_COLOR_DANGER)
                                                        .onClick({ _: ClickEvent => this.requestDelete(job.id) })
                                                }
                                                .width(100.percent)
                                                .margin(top: 8)
                                            }
                                        }
                                    })
                                    ListItem() { Row() {}.height(110) }
                                }
                                .width(92.percent)
                                .layoutWeight(1)
                            }
                        }
                        .width(100.percent)
                        .layoutWeight(1)
                    }
                    .onRefreshing({ =>
                        this.startManualRefresh()
                    })
                    .width(100.percent)
                    .layoutWeight(1)
                }
            }
            .width(100.percent)
            .height(100.percent)
            .backgroundColor(UI_COLOR_PAGE_BG)

            ConfirmDialog(
                visible: this.showDeleteDialog,
                title: "确认关闭任务？",
                message: "关闭后将从列表中移除，已报名同学会失去该任务入口。",
                confirmText: "关闭",
                onConfirm: { => this.confirmDelete() },
                onCancel: { => this.showDeleteDialog = false }
            )
        }
        .width(100.percent)
        .height(100.percent)
    }

    private func countByStatus(status: String): Int64 {
        var count = 0
        for (job in this.myJobs) {
            if (statusForJob(job) == status) {
                count++
            }
        }
        return count
    }
}

@Component
public class JobManageView {
    var job: Job
    var service: JobService
    var onBack: () -> Unit
    var onRefresh: () -> Unit

    @State var message: String = ""
    @State var isError: Bool = false
    @State var actionOpacity: Float64 = 1.0
    private var livePollSeq: Int64 = 0

    protected override func aboutToAppear(): Unit {
        this.startLivePolling()
    }

    protected override func aboutToDisappear(): Unit {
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
        Timer.once(Duration.millisecond * 1800, { => this.pollLive(seq) })
    }

    private func refreshCurrentJob() {
        this.service.getAllJobs({ list =>
            for (item in list) {
                if (item.id == this.job.id) {
                    this.job = item
                    return
                }
            }
        })
    }

    private func pulse(): Unit {
        this.getUIContext().animateTo(AnimateParam(duration: 90, curve: Curve.EaseIn), { =>
            this.actionOpacity = 0.72
        })
        Timer.once(Duration.millisecond * 110, { =>
            this.getUIContext().animateTo(AnimateParam(duration: 180, curve: Curve.EaseOut), { =>
                this.actionOpacity = 1.0
            })
        })
    }

    private func handleReject(app: Application) {
        this.pulse()
        this.message = "正在拒绝 " + app.name + " 的报名..."
        this.isError = false
        this.service.decideApplication(this.job.id, app.name, "reject", { ok =>
            if (ok) {
                this.message = "已拒绝该报名"
                this.isError = false
                this.onRefresh()
                this.refreshCurrentJob()
            } else {
                this.isError = true
                this.message = this.service.getLastError()
            }
        })
    }

    private func handleApprove(app: Application) {
        this.pulse()
        this.message = "正在通过 " + app.name + " 的报名..."
        this.isError = false
        this.service.decideApplication(this.job.id, app.name, "approve", { ok =>
            if (ok) {
                this.message = "已通过报名，名额已更新"
                this.isError = false
                this.onRefresh()
                this.refreshCurrentJob()
            } else {
                this.isError = true
                this.message = this.service.getLastError()
            }
        })
    }

    func build() {
        Column() {
            PageHeaderView(title: "报名审核", subtitle: this.job.title, onBack: this.onBack, onRefresh: { => this.refreshCurrentJob() })
            StatusMessageView(message: this.message, isError: this.isError)

            Row() {
                StatCard(label: "待审核", value: countApplications(this.job, ApplicationStatus.pending).toString(), accent: UI_COLOR_WARNING)
                StatCard(label: "已通过", value: countApplications(this.job, ApplicationStatus.approved).toString(), accent: UI_COLOR_SUCCESS)
            }
            .width(92.percent)
            .margin(bottom: 14)

            List(space: 12) {
                ForEach(this.job.applications, itemGenerator: { app: Application, idx: Int64 =>
                    ListItem() {
                        ApplicationReviewCard(
                            app: app,
                            opacityValue: this.actionOpacity,
                            onApprove: { => this.handleApprove(app) },
                            onReject: { => this.handleReject(app) }
                        )
                    }
                })
                ListItem() { Row() {}.height(88) }
            }
            .width(92.percent)
            .layoutWeight(1)
        }
        .width(100.percent)
        .height(100.percent)
        .backgroundColor(UI_COLOR_PAGE_BG)
    }
}

@Component
class ApplicationReviewCard {
    var app: Application
    var opacityValue: Float64
    var onApprove: () -> Unit
    var onReject: () -> Unit

    func build() {
        Column() {
            Row() {
                UserBriefCard(name: this.app.name, subtitle: "报名时间 " + this.app.appliedAt, score: "4.8")
            }
            .width(100.percent)
            if (this.app.applyMessage.size > 0) {
                Text(this.app.applyMessage)
                    .fontSize(UI_FONT_SIZE_HINT)
                    .fontColor(UI_COLOR_TEXT_SECONDARY)
                    .margin(top: 10)
                    .width(100.percent)
            }
            Row() {
                StatusTag(status: this.app.status)
                Blank()
                if (this.app.status == ApplicationStatus.pending) {
                    Button("拒绝")
                        .height(34)
                        .borderRadius(UI_RADIUS_PILL)
                        .backgroundColor(UI_COLOR_DANGER_SOFT)
                        .fontColor(UI_COLOR_DANGER)
                        .margin(right: 8)
                        .opacity(this.opacityValue)
                        .onClick({ _: ClickEvent => this.onReject() })
                    Button("通过")
                        .height(34)
                        .borderRadius(UI_RADIUS_PILL)
                        .backgroundColor(UI_COLOR_ACCENT)
                        .fontColor(Color(0xFFFFFFFF))
                        .opacity(this.opacityValue)
                        .onClick({ _: ClickEvent => this.onApprove() })
                }
            }
            .width(100.percent)
            .margin(top: 14)
        }
        .alignItems(HorizontalAlign.Start)
        .width(100.percent)
        .padding(16)
        .backgroundColor(if (this.app.status == ApplicationStatus.approved) { UI_COLOR_SUCCESS_SOFT } else { UI_COLOR_CARD_BG })
        .borderRadius(UI_RADIUS_CARD_SMALL)
        .shadow(radius: Float64(8), color: Color(0x0D000000))
    }
}
