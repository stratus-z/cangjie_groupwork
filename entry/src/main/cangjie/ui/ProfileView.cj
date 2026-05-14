/**
 * Created on 2026/5/1
 */
package ohos_app_cangjie_entry.ui

import ohos.base.*
import ohos.arkui.component.*
import ohos.arkui.state_management.*
import ohos.arkui.state_macro_manage.*
import std.sync.*
import std.time.*
import ohos_app_cangjie_entry.service.JobService
import std.collection.ArrayList
import ohos_app_cangjie_entry.models.Job

@Component
public class ProfileView {
    var service: JobService
    @Prop var globalRefreshCounter: Int64
    var onLogout: () -> Unit
    var onGlobalRefresh: () -> Unit

    @State var currentUserName: String = ""
    @State var currentUserIncome: Int64 = 0
    @State var showMyDemands: Bool = false
    @State var showAppliedDemands: Bool = false
    @State var publishedJobCount: Int64 = 0
    @State var pendingReviewCount: Int64 = 0
    @State var incomeCardOpacity: Float64 = 1.0
    @State var publishCardOpacity: Float64 = 1.0

    protected override func aboutToAppear() {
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
            this.pendingReviewCount = 0
            return
        }

        let user = currentUser.getOrThrow()
        this.currentUserName = user.name
        this.currentUserIncome = user.totalIncome

        this.service.getAllJobs({ list: ArrayList<Job> =>
            var count = 0
            var pendingCount = 0
            for (job in list) {
                if (job.publisherName == this.currentUserName) {
                    count++
                    for (app in job.applications) {
                        if (app.status == "pending") {
                            pendingCount++
                        }
                    }
                }
            }
            this.publishedJobCount = count
            this.pendingReviewCount = pendingCount
        })
    }

    private func openAppliedDemands() {
        this.showAppliedDemands = true
        this.getUIContext().animateTo(AnimateParam(duration: 90, curve: Curve.EaseIn), { =>
            this.incomeCardOpacity = 0.74
        })
        Timer.once(Duration.millisecond * 95, { =>
            this.getUIContext().animateTo(AnimateParam(duration: 180, curve: Curve.EaseOut), { =>
                this.incomeCardOpacity = 1.0
            })
        })
    }

    private func openMyDemands() {
        this.showMyDemands = true
        this.getUIContext().animateTo(AnimateParam(duration: 90, curve: Curve.EaseIn), { =>
            this.publishCardOpacity = 0.74
        })
        Timer.once(Duration.millisecond * 95, { =>
            this.getUIContext().animateTo(AnimateParam(duration: 180, curve: Curve.EaseOut), { =>
                this.publishCardOpacity = 1.0
            })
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
        } else {
            Scroll() {
                Column() {
                    Stack() {
                        Circle(width: Float64(86), height: Float64(86))
                            .fill(UI_COLOR_PRIMARY)
                        Text("ME")
                            .fontSize(24)
                            .fontWeight(FontWeight.Bold)
                            .fontColor(Color(0xFFFFFFFF))
                    }
                    .shadow(radius: Float64(14), color: Color(0x222F6BFF))
                    .margin(top: 0, bottom: 10)

                    Text(this.currentUserName)
                        .fontSize(24)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(UI_COLOR_TEXT_MAIN)

                    Text("管理你的发布与报名记录")
                        .fontSize(13)
                        .fontColor(UI_COLOR_TEXT_WEAK)
                        .margin(top: 4)

                    Button("切换账号 / 退出登录")
                        .backgroundColor(UI_COLOR_DANGER)
                        .fontColor(Color(0xFFFFFFFF))
                        .borderRadius(UI_RADIUS_PILL)
                        .margin(top: 10)
                        .width(85.percent)
                        .height(42)
                        .onClick({ _: ClickEvent =>
                            this.service.logout()
                            this.onLogout()
                        })

                    Column() {
                        Row() {
                            Text("赚取兼职总收入")
                                .fontSize(15)
                                .fontColor(UI_COLOR_TEXT_SECONDARY)
                            Blank()
                            Text("累计")
                                .fontSize(12)
                                .fontColor(UI_COLOR_TEXT_WEAK)
                        }
                        .width(100.percent)

                        Text("￥${this.currentUserIncome}")
                            .fontSize(34)
                            .fontColor(UI_COLOR_WARNING)
                            .fontWeight(FontWeight.Bold)
                            .margin(top: 14)

                        Row() {
                            Blank()
                            Text("查看已报名的需求 >")
                                .fontSize(14)
                                .fontColor(UI_COLOR_PRIMARY)
                        }
                        .width(100.percent)
                        .margin(top: 5)
                    }
                    .padding(22)
                    .margin(top: 16)
                    .width(85.percent)
                    .backgroundColor(UI_COLOR_CARD_BG)
                    .borderRadius(UI_RADIUS_CARD)
                    .shadow(radius: Float64(12), color: Color(0x14000000))
                    .opacity(this.incomeCardOpacity)
                    .onClick({ _: ClickEvent => this.openAppliedDemands() })

                    Column() {
                        Row() {
                            Text("我发布的需求")
                                .fontSize(15)
                                .fontColor(UI_COLOR_TEXT_SECONDARY)
                            Blank()
                            Text("管理 >")
                                .fontSize(14)
                                .fontColor(UI_COLOR_PRIMARY)
                        }
                        .width(100.percent)

                        Text("${this.publishedJobCount} 个")
                            .fontSize(30)
                            .fontColor(Color(0xFF8C00))
                            .fontWeight(FontWeight.Bold)
                            .margin(top: 10)

                        Row() {
                            Text(if (this.pendingReviewCount > 0) { "待审核 " + this.pendingReviewCount.toString() + " 个" } else { "暂无待审核" })
                                .fontSize(13)
                                .fontColor(if (this.pendingReviewCount > 0) { UI_COLOR_WARNING } else { UI_COLOR_TEXT_WEAK })
                        }
                        .padding(top: 6, bottom: 6, left: 10, right: 10)
                        .backgroundColor(if (this.pendingReviewCount > 0) { Color(0xFFFFF6E8) } else { UI_COLOR_SURFACE_SOFT })
                        .borderRadius(UI_RADIUS_PILL)
                        .margin(top: 10)
                    }
                    .padding(22)
                    .margin(top: 20)
                    .width(85.percent)
                    .backgroundColor(UI_COLOR_CARD_BG)
                    .borderRadius(UI_RADIUS_CARD)
                    .shadow(radius: Float64(12), color: Color(0x14000000))
                    .opacity(this.publishCardOpacity)
                    .onClick({ _: ClickEvent => this.openMyDemands() })

                    Blank()
                }
                .width(100.percent)
                .padding(top: 0)
                .padding(bottom: 14)
            }
            .width(100.percent)
            .height(100.percent)
            .backgroundColor(UI_COLOR_PAGE_BG)
        }
    }
}
