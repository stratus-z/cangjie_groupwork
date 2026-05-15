package ohos_app_cangjie_entry.ui
import ohos.base.*
import ohos.arkui.component.*
import ohos.arkui.state_management.*
import ohos.arkui.state_macro_manage.*
import ohos_app_cangjie_entry.models.*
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
                            UiText(text: TaskType.label(this.job.taskType), size: UI_FONT_SIZE_HINT, color: UI_COLOR_TEXT_WEAK)
                        }.width(100.percent)
                        UiText(text: this.job.title, size: 26, bold: true, top: 16)
                        UiText(text: this.job.desc, size: UI_FONT_SIZE_BODY, color: UI_COLOR_TEXT_SECONDARY, top: 12)
                        Row() {
                            MoneyText(amount: this.job.salary, size: 32)
                            Blank()
                            UiText(text: "名额 " + this.job.recruited.toString() + "/" + this.job.totalQuota.toString(), size: UI_FONT_SIZE_HINT, color: UI_COLOR_TEXT_SECONDARY)
                        }.width(100.percent).margin(top: 18)
                    }.alignItems(HorizontalAlign.Start).padding(20).width(92.percent).backgroundColor(UI_COLOR_CARD_BG).borderRadius(UI_RADIUS_CARD).shadow(radius: Float64(12), color: Color(0x10000000))
                    Column() {
                        UserBriefCard(name: this.job.publisherName, subtitle: "校内发布者 · 信息已记录")
                    }.width(92.percent).padding(18).backgroundColor(UI_COLOR_CARD_BG).borderRadius(UI_RADIUS_CARD).margin(top: 14)
                    Column() {
                        SectionCard(title: "任务信息", subtitle: "地点、时间、联系方式")
                        InfoLine(label: "地点：", value: if (this.job.location.size > 0) { this.job.location } else { "待定" }, top: 12)
                        InfoLine(label: "时间：", value: if (this.job.workingTime.size > 0) { this.job.workingTime } else { "待定" })
                        InfoLine(label: "截止：", value: if (this.job.deadline.size > 0) { this.job.deadline } else { "以发布者确认为准" })
                        InfoLine(label: "联系：", value: if (this.job.contactInfo.size > 0) { this.job.contactInfo } else { "报名通过后可见" })
                    }.alignItems(HorizontalAlign.Start).width(92.percent).padding(18).backgroundColor(UI_COLOR_CARD_BG).borderRadius(UI_RADIUS_CARD).margin(top: 14)
                    if (!isPublisher(this.job, this.currentUserName) && this.currentApplyStatus().size == 0) {
                        Column() {
                            SectionTitle(text: "报名联系方式", bottom: 0)
                            TextInput(placeholder: "手机号 / 微信号 / 校园邮箱", text: this.applyContact).height(46).backgroundColor(UI_COLOR_SURFACE_SOFT).borderRadius(UI_RADIUS_INPUT).margin(top: 12).onChange({ value: String =>
                                    this.applyContact = value
                                    this.applyError = ""
                                })
                            if (this.applyError.size > 0) {
                                UiText(text: this.applyError, size: UI_FONT_SIZE_CAPTION, color: UI_COLOR_ERROR, top: 8)
                            }
                        }.width(92.percent).padding(18).backgroundColor(UI_COLOR_CARD_BG).borderRadius(UI_RADIUS_CARD).margin(top: 14)
                    }
                    ListSpacer(heightValue: 88)
                }.width(100.percent).alignItems(HorizontalAlign.Center)
            }.width(100.percent).height(100.percent)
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
        }.width(100.percent).height(100.percent).backgroundColor(UI_COLOR_PAGE_BG)
    }
}
