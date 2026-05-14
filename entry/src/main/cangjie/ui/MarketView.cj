/**
 * Created on 2026/5/1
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
import ohos_app_cangjie_entry.service.JobService

@Component
public class MarketView {
    var service: JobService
    @Prop var globalRefreshCounter: Int64
    var onGlobalRefresh: () -> Unit

    @State var jobs: ArrayList<Job> = ArrayList<Job>()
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
        this.service.getAllJobs({ list: ArrayList<Job> =>
            this.jobs = list
            if (this.selectedJob.isSome()) {
                let selectedId = this.selectedJob.getOrThrow().id
                for (job in list) {
                    if (job.id == selectedId) {
                        this.selectedJob = Some(job)
                        break
                    }
                }
            }
            this.uiRefreshTrigger++ 
            if (this.isRefreshing) {
                Timer.once(Duration.millisecond * 420, { =>
                    this.isRefreshing = false
                })
            } else {
                this.isRefreshing = false
            }
            if (list.size == 0 && this.service.getLastError().size > 0) {
                this.isError = true
                this.message = this.service.getLastError()
            }
        })
    }

    func build() {
        Column() {
            if (this.selectedJob.isSome()) {
                if (this.selectedJob.getOrThrow().publisherName == this.service.getCurrentUserName()) {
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
                        onApply: { id: Int64, contact: String =>
                            this.handleApply(id, contact)
                            this.selectedJob = None
                        },
                        onDelete: { id: Int64 =>
                            this.handleDelete(id)
                            this.selectedJob = None
                        }
                    )
                }
            } else {
                Column() {
                    Column() {
                        Text("校园兼职集市")
                            .fontSize(28)
                            .fontWeight(FontWeight.Bold)
                            .fontColor(UI_COLOR_TEXT_MAIN)
                        Text("发现靠谱兼职，也可以快速发布你的需求")
                            .fontSize(13)
                            .fontColor(UI_COLOR_TEXT_WEAK)
                            .margin(top: 4)
                    }
                    .width(92.percent)
                    .margin(top: 24, bottom: 16)

                    StatusMessageView(message: this.message, isError: this.isError)

                    Refresh(RefreshOptions(refreshing: this.isRefreshing)) {
                        List(space: 15) {
                            ForEach(this.jobs, itemGenerator: { job: Job, index: Int64 =>
                                ListItem() {
                                    JobCard(
                                        job: job,
                                        currentUserName: this.service.getCurrentUserName(),
                                        refreshCounter: this.uiRefreshTrigger,
                                        onApply: { id: Int64, contact: String => this.handleApply(id, contact) },
                                        onDelete: { id => this.handleDelete(id) },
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
                    .onRefreshing({ =>
                        if (!this.isRefreshing) {
                            this.isRefreshing = true
                            this.fetchData()
                        }
                    })
                    .width(100.percent)
                    .layoutWeight(1)
                }
                .width(100.percent)
                .height(100.percent)
            }
        }
        .width(100.percent)
        .height(100.percent)
        .backgroundColor(UI_COLOR_PAGE_BG)
    }

    private func handleApply(jobId: Int64, contact: String) {
        let currentUserName = this.service.getCurrentUserName()
        if (currentUserName.size == 0) {
            this.isError = true
            this.message = "请先登录后再报名"
            return
        }

        this.service.applyForJob(jobId, contact, { success: Bool =>
            if (success) {
                this.isError = false
                this.message = "报名成功，等待审核"
                this.fetchData()
                this.onGlobalRefresh() 
            } else {
                this.isError = true
                this.message = this.service.getLastError()
                this.fetchData() 
            }
        })
    }

    private func handleDelete(jobId: Int64) {
        let newJobs = ArrayList<Job>()
        for (i in 0..this.jobs.size) {
            if (this.jobs[i].id != jobId) {
                newJobs.add(this.jobs[i])
            }
        }
        this.jobs = newJobs
        this.uiRefreshTrigger++ 

        this.service.removeJob(jobId, { success: Bool =>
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

// 独立的商品(职位)卡片组件
@Component
class JobCard {
    var job: Job
    var currentUserName: String
    var refreshCounter: Int64
    var onApply: (Int64, String) -> Unit
    var onDelete: (Int64) -> Unit
    var onCardClick: () -> Unit
    @State var cardOpacity: Float64 = 1.0

    private func getPendingApplicationCount(): Int64 {
        var count: Int64 = 0
        for (a in this.job.applications) {
            if (a.status == "pending") {
                count++
            }
        }
        return count
    }

    private func getApprovedApplicationCount(): Int64 {
        var count: Int64 = 0
        for (a in this.job.applications) {
            if (a.status == "approved") {
                count++
            }
        }
        return count
    }

    private func hasPendingApplications(): Bool {
        return this.getPendingApplicationCount() > 0
    }

    private func getPublisherStatusText(): String {
        if (this.getPendingApplicationCount() > 0) {
            return "待审核 " + this.getPendingApplicationCount().toString()
        }
        if (this.getApprovedApplicationCount() > 0) {
            return "已通过 " + this.getApprovedApplicationCount().toString()
        }
        return "暂无报名"
    }

    private func getPublisherStatusBgColor(): Color {
        if (this.getPendingApplicationCount() > 0) {
            return Color(0xFFFFF6E8)
        }
        if (this.getApprovedApplicationCount() > 0) {
            return UI_COLOR_APPROVED_BG
        }
        return UI_COLOR_SURFACE_SOFT
    }

    private func getPublisherStatusFontColor(): Color {
        if (this.getPendingApplicationCount() > 0) {
            return UI_COLOR_WARNING
        }
        if (this.getApprovedApplicationCount() > 0) {
            return UI_COLOR_SUCCESS
        }
        return UI_COLOR_TEXT_SECONDARY
    }

    // 计算按钮文本 (抽取逻辑，避免在 build 内部出现 let)
    func getStatusText(): String {
        for (a in job.applications) {
            if (a.name == currentUserName) { 
                if (a.status == "approved") { return "已通过" }
                return "待审核" 
            }
        }
        if (job.recruited >= job.totalQuota) { return "已满" }
        return "报名"
    }

    private func getStatusBgColor(): Color {
        let status = this.getStatusText()
        if (status == "已通过") { return UI_COLOR_APPROVED_BG }
        if (status == "待审核") { return Color(0xFFFFF6E8) }
        if (status == "已满") { return Color(0xFFFFEEF1) }
        return UI_COLOR_PRIMARY_SOFT
    }

    private func getStatusFontColor(): Color {
        let status = this.getStatusText()
        if (status == "已通过") { return UI_COLOR_SUCCESS }
        if (status == "待审核") { return UI_COLOR_WARNING }
        if (status == "已满") { return UI_COLOR_DANGER }
        return UI_COLOR_PRIMARY
    }

    private func triggerCardClick() {
        this.onCardClick()
        this.getUIContext().animateTo(AnimateParam(duration: 90, curve: Curve.EaseIn), { =>
            this.cardOpacity = 0.75
        })
        Timer.once(Duration.millisecond * 95, { =>
            this.getUIContext().animateTo(AnimateParam(duration: 180, curve: Curve.EaseOut), { =>
                this.cardOpacity = 1.0
            })
        })
    }

    func build() {
        Column() {
            Row() {
                Column() {
                    Text(job.title)
                        .fontSize(20)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(UI_COLOR_TEXT_MAIN)
                        .width(100.percent)

                    Text("发布人 · " + job.publisherName)
                        .fontSize(12)
                        .fontColor(UI_COLOR_TEXT_WEAK)
                        .margin(top: 6)
                }
                .alignItems(HorizontalAlign.Start)
                .width(68.percent)

                Blank()

                if (this.job.publisherName == this.currentUserName) {
                    Row() {
                        Row() {
                            Text(this.getPublisherStatusText())
                                .fontSize(12)
                                .fontWeight(FontWeight.Medium)
                                .fontColor(this.getPublisherStatusFontColor())
                        }
                        .padding(top: 6, bottom: 6, left: 12, right: 12)
                        .backgroundColor(this.getPublisherStatusBgColor())
                        .borderRadius(UI_RADIUS_PILL)
                        .margin(right: 8)

                        Text("删除")
                            .fontSize(12)
                            .fontColor(Color(0xFFFFFFFF))
                            .fontWeight(FontWeight.Medium)
                    }
                        .height(32)
                        .padding(left: 12, right: 12)
                        .backgroundColor(UI_COLOR_DANGER)
                        .borderRadius(UI_RADIUS_PILL)
                        .onClick({ _: ClickEvent => onDelete(job.id) })
                } else {
                    Row() {
                        Text(this.getStatusText())
                            .fontSize(12)
                            .fontWeight(FontWeight.Medium)
                            .fontColor(this.getStatusFontColor())
                    }
                    .padding(top: 6, bottom: 6, left: 12, right: 12)
                    .backgroundColor(this.getStatusBgColor())
                    .borderRadius(UI_RADIUS_PILL)
                }
            }
            .width(100.percent)
            .margin(bottom: 12)

            Row() {
                Row() {
                    Text("地点: " + if (job.location.size > 0) { job.location } else { "待定" })
                        .fontSize(12)
                        .fontColor(UI_COLOR_TEXT_SECONDARY)
                }
                .padding(top: 5, bottom: 5, left: 10, right: 10)
                .backgroundColor(UI_COLOR_SURFACE_SOFT)
                .borderRadius(UI_RADIUS_PILL)

                Blank()

                Row() {
                    Text("时间: " + if (job.workingTime.size > 0) { job.workingTime } else { "待定" })
                        .fontSize(12)
                        .fontColor(UI_COLOR_TEXT_SECONDARY)
                }
                .padding(top: 5, bottom: 5, left: 10, right: 10)
                .backgroundColor(UI_COLOR_SURFACE_SOFT)
                .borderRadius(UI_RADIUS_PILL)
            }
            .width(100.percent)
            .margin(bottom: 12)

            Row() {
                Column() {
                    Text("￥${job.salary}")
                        .fontSize(26)
                        .fontColor(UI_COLOR_WARNING)
                        .fontWeight(FontWeight.Bold)
                    Text("进度 ${job.recruited}/${job.totalQuota}")
                        .fontSize(12)
                        .fontColor(if (job.recruited >= job.totalQuota) { UI_COLOR_ERROR } else { UI_COLOR_TEXT_SECONDARY })
                        .margin(top: 2)
                }
                .alignItems(HorizontalAlign.Start)

                Blank()

                if (this.job.publisherName == this.currentUserName && this.hasPendingApplications()) {
                    Row() {
                        Text("点击审核")
                            .fontSize(12)
                            .fontWeight(FontWeight.Medium)
                            .fontColor(UI_COLOR_WARNING)
                    }
                    .padding(top: 6, bottom: 6, left: 12, right: 12)
                    .backgroundColor(Color(0xFFFFF6E8))
                    .borderRadius(UI_RADIUS_PILL)
                }
            }
            .width(100.percent)
        }
        .padding(top: 20, bottom: 20, left: 18, right: 18)
        .backgroundColor(UI_COLOR_CARD_BG)
        .borderRadius(UI_RADIUS_CARD)
        .shadow(radius: Float64(10), color: Color(0x10000000))
        .opacity(this.cardOpacity)
        .width(100.percent)
        .onClick({ _: ClickEvent => this.triggerCardClick() })
    }
}

@Component
class JobDetailView {
    var job: Job
    var currentUserName: String
    var onBack: () -> Unit
    var onApply: (Int64, String) -> Unit
    var onDelete: (Int64) -> Unit

    @State var applyContact: String = ""

    // 🌟 修复点：将计算逻辑抽取成类的私有方法
    private func getApplyStatus(): String {
        for (a in this.job.applications) {
            if (a.name == this.currentUserName) { return a.status }
        }
        return ""
    }

    private func isApplied(): Bool {
        return this.getApplyStatus().size > 0
    }

    private func isFull(): Bool {
        return this.job.recruited >= this.job.totalQuota
    }

    private func getSubmitBtnText(): String {
        if (this.isFull()) { return "已满员" }
        let status = this.getApplyStatus()
        if (status.size > 0) {
            if (status == "approved") { return "已通过" } else { return "待审核" }
        }
        return "提交报名"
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

                Text("需求详情")
                    .fontSize(24)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(UI_COLOR_TEXT_MAIN)
            }
            .width(100.percent)
            .margin(top: 24, bottom: 16)

            Column() {
                Text(job.title)
                    .fontSize(24)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(UI_COLOR_TEXT_MAIN)
                    .margin(bottom: 12)

                Text("发布人: " + job.publisherName)
                    .fontSize(16)
                    .fontColor(UI_COLOR_TEXT_SECONDARY)
                    .margin(bottom: 8)

                Text("薪酬: ￥" + job.salary.toString())
                    .fontSize(20)
                    .fontColor(UI_COLOR_WARNING)
                    .fontWeight(FontWeight.Bold)
                    .margin(bottom: 8)

                Text("招募进度: " + job.recruited.toString() + " / " + job.totalQuota.toString())
                    .fontSize(16)
                    .fontColor(UI_COLOR_TEXT_MAIN)
                    .margin(bottom: 8)

                Text("工作地点: " + if(job.location.size > 0) { job.location } else { "未指定" })
                    .fontSize(16)
                    .fontColor(UI_COLOR_TEXT_MAIN)
                    .margin(bottom: 8)

                Text("工作时间: " + if(job.workingTime.size > 0) { job.workingTime } else { "随时" })
                    .fontSize(16)
                    .fontColor(UI_COLOR_TEXT_MAIN)
                    .margin(bottom: 8)

                Text("发布者联系方式: " + if(job.contactInfo.size > 0) { job.contactInfo } else { "未提供" })
                    .fontSize(16)
                    .fontColor(UI_COLOR_TEXT_MAIN)
                    .margin(bottom: 20)

                Text("需求描述:")
                    .fontSize(18)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(UI_COLOR_TEXT_MAIN)
                    .margin(bottom: 10)

                Text(job.desc)
                    .fontSize(16)
                    .fontColor(UI_COLOR_TEXT_SECONDARY)
                    .margin(bottom: 30)

                if (this.job.publisherName != this.currentUserName) {
                    // 🌟 修复点：直接调用判断方法
                    if (this.isApplied()) {
                        Text("当前状态: " + if(this.getApplyStatus() == "approved"){ "已通过" } else { "待审核" })
                            .fontSize(15)
                            .fontColor(UI_COLOR_PRIMARY)
                            .padding(top: 8, bottom: 8, left: 12, right: 12)
                            .backgroundColor(UI_COLOR_PRIMARY_SOFT)
                            .borderRadius(UI_RADIUS_INPUT)
                            .margin(bottom: 20)
                    } else {
                        Text("你的联系方式")
                            .fontSize(14)
                            .fontColor(UI_COLOR_TEXT_SECONDARY)
                            .margin(bottom: 6)
                        TextInput(placeholder: "请输入您的联系方式(微信号/手机号)", text: this.applyContact)
                            .onChange({ val => this.applyContact = val })
                            .width(100.percent)
                            .height(46)
                            .backgroundColor(UI_COLOR_SURFACE_SOFT)
                            .borderRadius(UI_RADIUS_INPUT)
                            .margin(bottom: 20)
                    }
                }

                Row() {
                    if (this.job.publisherName == this.currentUserName) {
                        Button("删除发布")
                        .width(120)
                            .height(42)
                            .margin(right: 15)
                            .backgroundColor(UI_COLOR_DANGER)
                            .fontColor(Color(0xFFFFFFFF))
                            .borderRadius(UI_RADIUS_PILL)
                            .onClick({ _: ClickEvent => this.onDelete(job.id) })
                    }

                    // 🌟 修复点：移除了原本在这里的 let 语句，直接调用属性
                    Button(this.getSubmitBtnText())
                        .width(120)
                        .height(42)
                        .backgroundColor(UI_COLOR_PRIMARY)
                        .fontColor(Color(0xFFFFFFFF))
                        .borderRadius(UI_RADIUS_PILL)
                        // 逻辑判断直接调用分离好的方法
                        .enabled(!this.isApplied() && !this.isFull() && (this.job.publisherName != this.currentUserName) && this.applyContact.size > 0)
                        .onClick({ _: ClickEvent => this.onApply(job.id, this.applyContact) })
                }
            }
            .alignItems(HorizontalAlign.Start)
            .padding(22)
            .backgroundColor(UI_COLOR_CARD_BG)
            .borderRadius(UI_RADIUS_CARD)
            .shadow(radius: Float64(14), color: Color(0x14000000))
            .width(92.percent)
        }
        .width(100.percent)
        .height(100.percent)
        .backgroundColor(UI_COLOR_PAGE_BG)
    }
}
