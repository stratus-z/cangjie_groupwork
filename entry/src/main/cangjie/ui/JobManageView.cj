package ohos_app_cangjie_entry.ui
import ohos.base.*
import ohos.arkui.component.*
import ohos.arkui.state_management.*
import ohos.arkui.state_macro_manage.*
import std.sync.*
import std.time.*
import ohos_app_cangjie_entry.models.*
import ohos_app_cangjie_entry.service.JobService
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
            }.width(92.percent).margin(bottom: 14)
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
                ListItem() { ListSpacer(heightValue: 88) }
            }.width(92.percent).layoutWeight(1)
        }.width(100.percent).height(100.percent).backgroundColor(UI_COLOR_PAGE_BG)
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
            }.width(100.percent)
            if (this.app.applyMessage.size > 0) {
                UiText(text: this.app.applyMessage, size: UI_FONT_SIZE_HINT, color: UI_COLOR_TEXT_SECONDARY, top: 10)
            }
            Row() {
                StatusTag(status: this.app.status)
                Blank()
                if (this.app.status == ApplicationStatus.pending) {
                    AppButton(text: "拒绝", bg: UI_COLOR_DANGER_SOFT, fg: UI_COLOR_DANGER, marginRight: 8, opacityValue: this.opacityValue, onClick: this.onReject)
                    AppButton(text: "通过", bg: UI_COLOR_ACCENT, opacityValue: this.opacityValue, onClick: this.onApprove)
                }
            }.width(100.percent).margin(top: 14)
        }.alignItems(HorizontalAlign.Start).width(100.percent).padding(16).backgroundColor(if (this.app.status == ApplicationStatus.approved) { UI_COLOR_SUCCESS_SOFT } else { UI_COLOR_CARD_BG }).borderRadius(UI_RADIUS_CARD_SMALL).shadow(radius: Float64(8), color: Color(0x0D000000))
    }
}
