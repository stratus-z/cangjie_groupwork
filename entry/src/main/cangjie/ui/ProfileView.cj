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
    var onGlobalRefresh: () -> Unit

    @State var currentUserName: String = ""
    @State var currentUserIncome: Int64 = 0
    @State var publishedJobCount: Int64 = 0
    @State var appliedJobCount: Int64 = 0
    @State var pendingReviewCount: Int64 = 0
    @State var showMyDemands: Bool = false
    @State var showAppliedDemands: Bool = false
    @State var showIncome: Bool = false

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
        if (this.showMyDemands) {
            MyDemandsView(
                service: this.service,
                globalRefreshCounter: this.globalRefreshCounter,
                onGlobalRefresh: this.onGlobalRefresh,
                onBack: { => this.showMyDemands = false }
            )
        } else if (this.showAppliedDemands) {
            AppliedDemandsView(
                service: this.service,
                globalRefreshCounter: this.globalRefreshCounter,
                onGlobalRefresh: this.onGlobalRefresh,
                onBack: { => this.showAppliedDemands = false }
            )
        } else if (this.showIncome) {
            IncomeView(
                service: this.service,
                globalRefreshCounter: this.globalRefreshCounter,
                onBack: { => this.showIncome = false }
            )
        } else {
            Scroll() {
                Column() {
                    Column() {
                        Row() {
                            Stack() {
                                Circle(width: Float64(72), height: Float64(72))
                                    .fill(UI_COLOR_PRIMARY)
                                Text("校")
                                    .fontSize(24)
                                    .fontWeight(FontWeight.Bold)
                                    .fontColor(Color(0xFFFFFFFF))
                            }
                            .margin(right: 14)
                            Column() {
                                Text(this.currentUserName)
                                    .fontSize(24)
                                    .fontWeight(FontWeight.Bold)
                                    .fontColor(Color(0xFFFFFFFF))
                                Text("星河大学 · 信用 4.8")
                                    .fontSize(UI_FONT_SIZE_HINT)
                                    .fontColor(Color(0xDFFFFFFF))
                                    .margin(top: 5)
                            }
                            .alignItems(HorizontalAlign.Start)
                            Blank()
                        }
                        .width(100.percent)
                        Row() {
                            Text("累计收益 ￥" + this.currentUserIncome.toString())
                                .fontSize(UI_FONT_SIZE_BODY)
                                .fontWeight(FontWeight.Bold)
                                .fontColor(Color(0xFFFFFFFF))
                            Blank()
                            StatusTag(status: TaskStatus.recruiting, text: "校内认证")
                        }
                        .width(100.percent)
                        .margin(top: 18)
                    }
                    .padding(22)
                    .width(92.percent)
                    .backgroundColor(UI_COLOR_PRIMARY)
                    .borderRadius(24)
                    .shadow(radius: Float64(18), color: Color(0x242F6BFF))
                    .margin(top: 24, bottom: 16)

                    Row() {
                        StatCard(label: "我的发布", value: this.publishedJobCount.toString(), accent: UI_COLOR_PRIMARY)
                        StatCard(label: "我的报名", value: this.appliedJobCount.toString(), accent: UI_COLOR_ACCENT)
                    }
                    .width(92.percent)
                    .margin(bottom: 10)
                    Row() {
                        StatCard(label: "待审核", value: this.pendingReviewCount.toString(), accent: UI_COLOR_WARNING)
                        StatCard(label: "累计收益", value: "￥" + this.currentUserIncome.toString(), accent: UI_COLOR_DANGER)
                    }
                    .width(92.percent)
                    .margin(bottom: 16)

                    Column() {
                        ProfileMenuItem(title: "收益统计", subtitle: "累计获得、本月获得和明细", badge: "", onClick: { => this.showIncome = true })
                        ProfileMenuItem(title: "设置", subtitle: "账号、安全与偏好", badge: "", onClick: { => () })
                    }
                    .width(92.percent)

                    Button("退出登录")
                        .width(92.percent)
                        .height(44)
                        .borderRadius(UI_RADIUS_BUTTON)
                        .backgroundColor(UI_COLOR_DANGER_SOFT)
                        .fontColor(UI_COLOR_DANGER)
                        .margin(top: 6, bottom: 110)
                        .onClick({ _: ClickEvent =>
                            this.service.logout()
                            this.onLogout()
                        })
                }
                .width(100.percent)
                .alignItems(HorizontalAlign.Center)
            }
            .width(100.percent)
            .height(100.percent)
            .backgroundColor(UI_COLOR_PAGE_BG)
        }
    }
}

@Component
class ProfileMenuItem {
    var title: String
    var subtitle: String
    var badge: String
    var onClick: () -> Unit

    func build() {
        Row() {
            Column() {
                Text(this.title)
                    .fontSize(UI_FONT_SIZE_BODY)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(UI_COLOR_TEXT_MAIN)
                Text(this.subtitle)
                    .fontSize(UI_FONT_SIZE_CAPTION)
                    .fontColor(UI_COLOR_TEXT_WEAK)
                    .margin(top: 4)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            if (this.badge.size > 0) {
                Column() {
                    StatusTag(status: TaskStatus.reviewing, text: this.badge)
                }
                    .margin(right: 10)
            }
            Text(">")
                .fontSize(18)
                .fontColor(UI_COLOR_TEXT_WEAK)
        }
        .width(100.percent)
        .padding(top: 15, bottom: 15, left: 16, right: 16)
        .backgroundColor(UI_COLOR_CARD_BG)
        .borderRadius(UI_RADIUS_CARD_SMALL)
        .margin(bottom: 10)
        .onClick({ _: ClickEvent => this.onClick() })
    }
}
