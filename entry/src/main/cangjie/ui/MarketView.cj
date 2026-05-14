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
public class MarketView {
    var service: JobService
    @Prop var globalRefreshCounter: Int64
    var onGlobalRefresh: () -> Unit

    @State var jobs: ArrayList<Job> = ArrayList<Job>()
    @State var visibleJobs: ArrayList<Job> = ArrayList<Job>()
    @State var selectedJob: Option<Job> = Option<Job>.None
    @State var keyword: String = ""
    @State var selectedType: String = TaskType.all
    @State var isRefreshing: Bool = false
    @State var message: String = ""
    @State var isError: Bool = false
    @State var enterOffset: Int64 = 0
    @State var enterOpacity: Float64 = 1.0
    private var livePollSeq: Int64 = 0

    protected override func aboutToAppear(): Unit {
        this.fetchData()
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
        this.fetchData()
        Timer.once(Duration.millisecond * 2200, { =>
            this.pollLive(seq)
        })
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
        for (job in this.jobs) {
            if (hasKeyword(job, this.keyword) && matchesTaskType(job, this.selectedType)) {
                filtered.add(job)
            }
        }
        this.visibleJobs = filtered
    }

    private func fetchData() {
        this.service.getAllJobs({ list: ArrayList<Job> =>
            this.jobs = list
            this.applyFilter()
            if (this.selectedJob.isSome()) {
                let selectedId = this.selectedJob.getOrThrow().id
                for (job in list) {
                    if (job.id == selectedId) {
                        this.selectedJob = Some(job)
                        break
                    }
                }
            }
            if (list.size == 0 && this.service.getLastError().size > 0) {
                this.finishRefresh(this.service.getLastError(), true)
            } else if (this.isRefreshing) {
                this.finishRefresh("刷新完成，已同步最新任务", false)
            } else {
                this.isRefreshing = false
            }
        })
    }

    func build() {
        Column() {
            if (this.selectedJob.isSome()) {
                if (isPublisher(this.selectedJob.getOrThrow(), this.service.getCurrentUserName())) {
                    JobManageView(
                        job: this.selectedJob.getOrThrow(),
                        service: this.service,
                        onBack: { => this.selectedJob = None },
                        onRefresh: { => this.onGlobalRefresh() }
                    )
                } else {
                    JobDetailView(
                        job: this.selectedJob.getOrThrow(),
                        currentUserName: this.service.getCurrentUserName(),
                        onBack: { => this.selectedJob = None },
                        onApply: { id: Int64, contact: String => this.handleApply(id, contact) }
                    )
                }
            } else {
                Column() {
                    Column() {
                        Row() {
                            Column() {
                                Text("校园集市")
                                    .fontSize(UI_FONT_SIZE_HERO)
                                    .fontWeight(FontWeight.Bold)
                                    .fontColor(Color(0xFFFFFFFF))
                                Text("找兼职、接任务、赚生活费")
                                    .fontSize(UI_FONT_SIZE_HINT)
                                    .fontColor(Color(0xDFFFFFFF))
                                    .margin(top: 4)
                            }
                            .alignItems(HorizontalAlign.Start)
                            Blank()
                            StatusTag(status: TaskStatus.recruiting, text: "校内认证")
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
                        SearchFilterBar(
                            keyword: this.keyword,
                            selectedType: this.selectedType,
                            onKeywordChange: { value: String =>
                                this.keyword = value
                                this.applyFilter()
                            },
                            onTypeChange: { value: String =>
                                this.selectedType = value
                                this.applyFilter()
                            }
                        )
                    }
                    .width(92.percent)
                    .margin(bottom: 12)

                    StatusMessageView(message: this.message, isError: this.isError)

                    Refresh(RefreshOptions(refreshing: this.isRefreshing)) {
                        Column() {
                            if (this.visibleJobs.size == 0) {
                                EmptyStateView(text: "换个关键词或分类试试，新的校园任务会显示在这里。")
                            } else {
                                List(space: 14) {
                                    ForEach(this.visibleJobs, itemGenerator: { job: Job, index: Int64 =>
                                        ListItem() {
                                            TaskCard(
                                                job: job,
                                                currentUserName: this.service.getCurrentUserName(),
                                                onCardClick: { => this.selectedJob = Some(job) }
                                            )
                                        }
                                    })
                                    ListItem() {
                                        Row() {}
                                            .height(110)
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
                        this.startManualRefresh()
                    })
                    .width(100.percent)
                    .layoutWeight(1)
                }
                .width(100.percent)
                .height(100.percent)
                .opacity(this.enterOpacity)
                .translate(y: Float64(this.enterOffset))
            }
        }
        .width(100.percent)
        .height(100.percent)
        .backgroundColor(UI_COLOR_PAGE_BG)
    }

    private func countCanApply(): Int64 {
        var count = 0
        let userName = this.service.getCurrentUserName()
        for (job in this.visibleJobs) {
            if (canApply(job, userName)) {
                count++
            }
        }
        return count
    }

    private func handleApply(jobId: Int64, contact: String) {
        if (contact.trimAscii().size == 0) {
            this.isError = true
            this.message = "请填写联系方式后再报名"
            return
        }
        this.service.applyForJob(jobId, contact, { success: Bool =>
            if (success) {
                this.isError = false
                this.message = "报名成功，等待发布者审核"
                this.selectedJob = None
                this.fetchData()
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
public class TaskCard {
    var job: Job
    var currentUserName: String
    var onCardClick: () -> Unit
    @State var cardOpacity: Float64 = 1.0

    private func triggerCardClick() {
        this.getUIContext().animateTo(AnimateParam(duration: 90, curve: Curve.EaseIn), { =>
            this.cardOpacity = 0.76
        })
        Timer.once(Duration.millisecond * 95, { =>
            this.getUIContext().animateTo(AnimateParam(duration: 180, curve: Curve.EaseOut), { =>
                this.cardOpacity = 1.0
            })
        })
        this.onCardClick()
    }

    private func actionStatus(): String {
        if (isPublisher(this.job, this.currentUserName)) {
            let metrics = taskMetrics(this.job)
            if (metrics.pendingApplications > 0) {
                return TaskStatus.reviewing
            }
            return statusForJob(this.job)
        }
        let appStatus = applicationStatusOf(this.job, this.currentUserName)
        if (appStatus.size > 0) {
            return appStatus
        }
        return statusForJob(this.job)
    }

    private func statusText(): String {
        if (isPublisher(this.job, this.currentUserName)) {
            let metrics = taskMetrics(this.job)
            if (metrics.pendingApplications > 0) {
                return "待审核 " + metrics.pendingApplications.toString()
            }
            return TaskStatus.label(statusForJob(this.job))
        }
        let appStatus = applicationStatusOf(this.job, this.currentUserName)
        if (appStatus.size > 0) {
            return ApplicationStatus.label(appStatus)
        }
        if (this.job.recruited >= this.job.totalQuota) {
            return "名额已满"
        }
        return "可报名"
    }

    func build() {
        Column() {
            Row() {
                StatusTag(status: this.actionStatus(), text: this.statusText())
                Blank()
                Text(TaskType.label(this.job.taskType))
                    .fontSize(UI_FONT_SIZE_CAPTION)
                    .fontColor(UI_COLOR_TEXT_WEAK)
            }
            .width(100.percent)
            .margin(bottom: 12)

            Row() {
                Column() {
                    Text(this.job.title)
                        .fontSize(20)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(UI_COLOR_TEXT_MAIN)
                        .maxLines(2)
                    Text("发布者 · " + this.job.publisherName)
                        .fontSize(UI_FONT_SIZE_CAPTION)
                        .fontColor(UI_COLOR_TEXT_WEAK)
                        .margin(top: 6)
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                MoneyText(amount: this.job.salary)
            }
            .width(100.percent)

            Text(this.job.desc)
                .fontSize(UI_FONT_SIZE_HINT)
                .fontColor(UI_COLOR_TEXT_SECONDARY)
                .maxLines(2)
                .margin(top: 12)
                .width(100.percent)

            Row() {
                Text("地点 " + if (this.job.location.size > 0) { this.job.location } else { "待定" })
                    .fontSize(UI_FONT_SIZE_CAPTION)
                    .fontColor(UI_COLOR_TEXT_SECONDARY)
                Blank()
                Text("截止 " + if (this.job.deadline.size > 0) { this.job.deadline } else { this.job.workingTime })
                    .fontSize(UI_FONT_SIZE_CAPTION)
                    .fontColor(UI_COLOR_TEXT_SECONDARY)
            }
            .width(100.percent)
            .margin(top: 14)

            Row() {
                Text("报名 " + this.job.applications.size.toString() + " 人")
                    .fontSize(UI_FONT_SIZE_CAPTION)
                    .fontColor(UI_COLOR_TEXT_WEAK)
                Blank()
                Text("名额 " + this.job.recruited.toString() + "/" + this.job.totalQuota.toString())
                    .fontSize(UI_FONT_SIZE_CAPTION)
                    .fontColor(if (this.job.recruited >= this.job.totalQuota) { UI_COLOR_DANGER } else { UI_COLOR_TEXT_WEAK })
            }
            .width(100.percent)
            .margin(top: 8)
        }
        .padding(top: 18, bottom: 18, left: 18, right: 18)
        .backgroundColor(UI_COLOR_CARD_BG)
        .borderRadius(UI_RADIUS_CARD)
        .shadow(radius: Float64(10), color: Color(0x10000000))
        .opacity(this.cardOpacity)
        .width(100.percent)
        .onClick({ _: ClickEvent => this.triggerCardClick() })
    }
}

@Component
public class JobDetailView {
    var job: Job
    var currentUserName: String
    var onBack: () -> Unit
    var onApply: (Int64, String) -> Unit

    @State var applyContact: String = ""
    @State var applyError: String = ""
    @State var submitting: Bool = false

    private func currentApplyStatus(): String {
        return applicationStatusOf(this.job, this.currentUserName)
    }

    private func primaryText(): String {
        if (isPublisher(this.job, this.currentUserName)) { return "进入管理" }
        let status = this.currentApplyStatus()
        if (status.size > 0) { return ApplicationStatus.label(status) }
        if (this.job.recruited >= this.job.totalQuota) { return "名额已满" }
        return if (this.submitting) { "提交中..." } else { "立即报名" }
    }

    func build() {
        Stack(alignContent: Alignment.Bottom) {
            Scroll() {
                Column() {
                    PageHeaderView(title: "任务详情", subtitle: "确认信息后再报名", onBack: this.onBack, onRefresh: { => () })

                    Column() {
                        Row() {
                            StatusTag(status: statusForJob(this.job))
                            Blank()
                            Text(TaskType.label(this.job.taskType))
                                .fontSize(UI_FONT_SIZE_HINT)
                                .fontColor(UI_COLOR_TEXT_WEAK)
                        }
                        .width(100.percent)
                        Text(this.job.title)
                            .fontSize(26)
                            .fontWeight(FontWeight.Bold)
                            .fontColor(UI_COLOR_TEXT_MAIN)
                            .margin(top: 16)
                            .width(100.percent)
                        Text(this.job.desc)
                            .fontSize(UI_FONT_SIZE_BODY)
                            .fontColor(UI_COLOR_TEXT_SECONDARY)
                            .margin(top: 12)
                            .width(100.percent)
                        Row() {
                            MoneyText(amount: this.job.salary, size: 32)
                            Blank()
                            Text("名额 " + this.job.recruited.toString() + "/" + this.job.totalQuota.toString())
                                .fontSize(UI_FONT_SIZE_HINT)
                                .fontColor(UI_COLOR_TEXT_SECONDARY)
                        }
                        .width(100.percent)
                        .margin(top: 18)
                    }
                    .alignItems(HorizontalAlign.Start)
                    .padding(20)
                    .width(92.percent)
                    .backgroundColor(UI_COLOR_CARD_BG)
                    .borderRadius(UI_RADIUS_CARD)
                    .shadow(radius: Float64(12), color: Color(0x10000000))

                    Column() {
                        UserBriefCard(name: this.job.publisherName, subtitle: "校内发布者 · 信息已记录")
                    }
                    .width(92.percent)
                    .padding(18)
                    .backgroundColor(UI_COLOR_CARD_BG)
                    .borderRadius(UI_RADIUS_CARD)
                    .margin(top: 14)

                    Column() {
                        SectionCard(title: "任务信息", subtitle: "地点、时间、联系方式")
                        Text("地点：" + if (this.job.location.size > 0) { this.job.location } else { "待定" })
                            .fontSize(UI_FONT_SIZE_BODY)
                            .fontColor(UI_COLOR_TEXT_MAIN)
                            .margin(top: 12)
                            .width(100.percent)
                        Text("时间：" + if (this.job.workingTime.size > 0) { this.job.workingTime } else { "待定" })
                            .fontSize(UI_FONT_SIZE_BODY)
                            .fontColor(UI_COLOR_TEXT_MAIN)
                            .margin(top: 8)
                            .width(100.percent)
                        Text("截止：" + if (this.job.deadline.size > 0) { this.job.deadline } else { "以发布者确认为准" })
                            .fontSize(UI_FONT_SIZE_BODY)
                            .fontColor(UI_COLOR_TEXT_MAIN)
                            .margin(top: 8)
                            .width(100.percent)
                        Text("联系：" + if (this.job.contactInfo.size > 0) { this.job.contactInfo } else { "报名通过后可见" })
                            .fontSize(UI_FONT_SIZE_BODY)
                            .fontColor(UI_COLOR_TEXT_MAIN)
                            .margin(top: 8)
                            .width(100.percent)
                    }
                    .alignItems(HorizontalAlign.Start)
                    .width(92.percent)
                    .padding(18)
                    .backgroundColor(UI_COLOR_CARD_BG)
                    .borderRadius(UI_RADIUS_CARD)
                    .margin(top: 14)

                    if (!isPublisher(this.job, this.currentUserName) && this.currentApplyStatus().size == 0) {
                        Column() {
                            Text("报名联系方式")
                                .fontSize(UI_FONT_SIZE_SECTION)
                                .fontWeight(FontWeight.Bold)
                                .fontColor(UI_COLOR_TEXT_MAIN)
                                .width(100.percent)
                            TextInput(placeholder: "手机号 / 微信号 / 校园邮箱", text: this.applyContact)
                                .height(46)
                                .backgroundColor(UI_COLOR_SURFACE_SOFT)
                                .borderRadius(UI_RADIUS_INPUT)
                                .margin(top: 12)
                                .onChange({ value: String =>
                                    this.applyContact = value
                                    this.applyError = ""
                                })
                            if (this.applyError.size > 0) {
                                Text(this.applyError)
                                    .fontSize(UI_FONT_SIZE_CAPTION)
                                    .fontColor(UI_COLOR_ERROR)
                                    .margin(top: 8)
                                    .width(100.percent)
                            }
                        }
                        .width(92.percent)
                        .padding(18)
                        .backgroundColor(UI_COLOR_CARD_BG)
                        .borderRadius(UI_RADIUS_CARD)
                        .margin(top: 14)
                    }

                    Row() {}
                        .height(88)
                }
                .width(100.percent)
                .alignItems(HorizontalAlign.Center)
            }
            .width(100.percent)
            .height(100.percent)

            ActionBar(
                primaryText: this.primaryText(),
                secondaryText: "返回",
                enabled: canApply(this.job, this.currentUserName) && !this.submitting,
                onPrimary: { =>
                    if (this.applyContact.trimAscii().size == 0) {
                        this.applyError = "请先填写报名联系方式"
                        return
                    }
                    this.submitting = true
                    this.onApply(this.job.id, this.applyContact)
                },
                onSecondary: this.onBack
            )
        }
        .width(100.percent)
        .height(100.percent)
        .backgroundColor(UI_COLOR_PAGE_BG)
    }
}
