package ohos_app_cangjie_entry.ui
import ohos.base.*
import ohos.arkui.component.*
import ohos.arkui.state_management.*
import ohos.arkui.state_macro_manage.*
import std.sync.*
import std.time.*
import ohos_app_cangjie_entry.models.*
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
            if (countApplications(this.job, ApplicationStatus.pending) > 0) {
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
            let pending = countApplications(this.job, ApplicationStatus.pending)
            if (pending > 0) {
                return "待审核 " + pending.toString()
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
                UiText(text: TaskType.label(this.job.taskType), size: UI_FONT_SIZE_CAPTION, color: UI_COLOR_TEXT_WEAK)
            }.width(100.percent).margin(bottom: 12)
            Row() {
                Column() {
                    UiText(text: this.job.title, size: 20, bold: true, lines: 2)
                    UiText(text: "发布者 · " + this.job.publisherName, size: UI_FONT_SIZE_CAPTION, color: UI_COLOR_TEXT_WEAK, top: 6)
                }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                MoneyText(amount: this.job.salary)
            }.width(100.percent)
            UiText(text: this.job.desc, size: UI_FONT_SIZE_HINT, color: UI_COLOR_TEXT_SECONDARY, lines: 2, top: 12)
            Row() {
                UiText(text: "地点 " + if (this.job.location.size > 0) { this.job.location } else { "待定" }, size: UI_FONT_SIZE_CAPTION, color: UI_COLOR_TEXT_SECONDARY)
                Blank()
                UiText(text: "截止 " + if (this.job.deadline.size > 0) { this.job.deadline } else { this.job.workingTime }, size: UI_FONT_SIZE_CAPTION, color: UI_COLOR_TEXT_SECONDARY)
            }.width(100.percent).margin(top: 14)
            Row() {
                UiText(text: "报名 " + this.job.applications.size.toString() + " 人", size: UI_FONT_SIZE_CAPTION, color: UI_COLOR_TEXT_WEAK)
                Blank()
                UiText(text: "名额 " + this.job.recruited.toString() + "/" + this.job.totalQuota.toString(), size: UI_FONT_SIZE_CAPTION, color: if (this.job.recruited >= this.job.totalQuota) { UI_COLOR_DANGER } else { UI_COLOR_TEXT_WEAK })
            }.width(100.percent).margin(top: 8)
        }.padding(top: 18, bottom: 18, left: 18, right: 18).backgroundColor(UI_COLOR_CARD_BG).borderRadius(UI_RADIUS_CARD).shadow(radius: Float64(10), color: Color(0x10000000)).opacity(this.cardOpacity).width(100.percent).onClick({ _: ClickEvent => this.triggerCardClick() })
    }
}
