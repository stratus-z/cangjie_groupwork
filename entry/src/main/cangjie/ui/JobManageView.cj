package ohos_app_cangjie_entry.ui
import ohos.base.*
import ohos.arkui.component.*
import ohos.arkui.state_management.*
import ohos.arkui.state_macro_manage.*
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
    protected override func aboutToAppear(): Unit { this.refreshCurrentJob() }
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
    private func handleReject(app: Application) {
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
                    AppButton(text: "拒绝", bg: UI_COLOR_DANGER_SOFT, fg: UI_COLOR_DANGER, marginRight: 8, onClick: this.onReject)
                    AppButton(text: "通过", bg: UI_COLOR_ACCENT, onClick: this.onApprove)
                }
            }.width(100.percent).margin(top: 14)
        }.alignItems(HorizontalAlign.Start).width(100.percent).padding(16).backgroundColor(if (this.app.status == ApplicationStatus.approved) { UI_COLOR_SUCCESS_SOFT } else { UI_COLOR_CARD_BG }).borderRadius(UI_RADIUS_CARD_SMALL).shadow(radius: Float64(8), color: Color(0x0D000000))
    }
}
