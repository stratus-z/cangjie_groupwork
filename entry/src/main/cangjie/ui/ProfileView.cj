package ohos_app_cangjie_entry.ui
import ohos.base.*
import ohos.arkui.component.*
import ohos.arkui.state_management.*
import ohos.arkui.state_macro_manage.*
import std.collection.ArrayList
import ohos_app_cangjie_entry.models.*
import ohos_app_cangjie_entry.service.JobService
@Component
public class ProfileView {
    var service: JobService
    @Prop var globalRefreshCounter: Int64
    var onLogout: () -> Unit
    @State var currentUserName: String = ""
    @State var currentUserIncome: Int64 = 0
    @State var publishedJobCount: Int64 = 0
    @State var appliedJobCount: Int64 = 0
    @State var pendingReviewCount: Int64 = 0
    protected override func aboutToAppear(): Unit {
        this.refreshUser()
    }
    func onGlobalRefreshChanged(): Unit {
        this.refreshUser()
    }
    private func refreshUser() {
        let currentUser = this.service.getCurrentUser()
        if (currentUser.isNone()) {
            this.currentUserName = ""
            this.currentUserIncome = 0
            this.publishedJobCount = 0
            this.appliedJobCount = 0
            this.pendingReviewCount = 0
            return
        }
        let user = currentUser.getOrThrow()
        this.currentUserName = user.name
        this.currentUserIncome = 0
        this.service.getAllJobs({ list: ArrayList<Job> =>
            var published = 0
            var applied = 0
            var pending = 0
            var income = 0
            for (job in list) {
                if (isPublisher(job, this.currentUserName)) {
                    published++
                    pending += countApplications(job, ApplicationStatus.pending)
                }
                match (findApplication(job, this.currentUserName)) {
                    case Some(app) =>
                        applied++
                        if (app.status == ApplicationStatus.approved || app.status == ApplicationStatus.inProgress || app.status == ApplicationStatus.completed) {
                            income += job.salary
                        }
                    case None => ()
                }
            }
            this.publishedJobCount = published
            this.appliedJobCount = applied
            this.pendingReviewCount = pending
            this.currentUserIncome = income
        })
    }
    func build() {
        Scroll() {
                Column() {
                    Column() {
                        Row() {
                            Stack() {
                                Circle(width: Float64(72), height: Float64(72)).fill(UI_COLOR_PRIMARY)
                                UiText(text: "校", size: 24, bold: true, color: Color(0xFFFFFFFF))
                            }.margin(right: 14)
                            Column() {
                                UiText(text: this.currentUserName, size: 24, bold: true, color: Color(0xFFFFFFFF))
                                UiText(text: "星河大学 · 信用 4.8", size: UI_FONT_SIZE_HINT, color: Color(0xDFFFFFFF), top: 5)
                            }.alignItems(HorizontalAlign.Start)
                            Blank()
                        }.width(100.percent)
                        Row() {
                            UiText(text: "累计收益 ￥" + this.currentUserIncome.toString(), size: UI_FONT_SIZE_BODY, bold: true, color: Color(0xFFFFFFFF))
                            Blank()
                            StatusTag(status: TaskStatus.recruiting, text: "校内认证")
                        }.width(100.percent).margin(top: 18)
                    }.padding(22).width(92.percent).backgroundColor(UI_COLOR_PRIMARY).borderRadius(24).shadow(radius: Float64(18), color: Color(0x242F6BFF)).margin(top: 24, bottom: 16)
                    Row() {
                        StatCard(label: "我的发布", value: this.publishedJobCount.toString(), accent: UI_COLOR_PRIMARY)
                        StatCard(label: "我的报名", value: this.appliedJobCount.toString(), accent: UI_COLOR_ACCENT)
                    }.width(92.percent).margin(bottom: 10)
                    Row() {
                        StatCard(label: "待审核", value: this.pendingReviewCount.toString(), accent: UI_COLOR_WARNING)
                        StatCard(label: "累计收益", value: "￥" + this.currentUserIncome.toString(), accent: UI_COLOR_DANGER)
                    }.width(92.percent).margin(bottom: 16)
                    AppButton(text: "退出登录", bg: UI_COLOR_DANGER_SOFT, fg: UI_COLOR_DANGER, heightValue: 44, radius: UI_RADIUS_BUTTON, percentWidth: 92, marginTop: 6, marginBottom: 110, onClick: { =>
                            this.service.logout()
                            this.onLogout()
                        })
                }.width(100.percent).alignItems(HorizontalAlign.Center)
            }.width(100.percent).height(100.percent).backgroundColor(UI_COLOR_PAGE_BG)
    }
}
