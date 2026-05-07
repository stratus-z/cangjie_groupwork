/**
 * Created on 2026/5/1
 */
package ohos_app_cangjie_entry.ui

import ohos.base.*
import ohos.component.*
import ohos.state_manage.*
import ohos.state_macro_manage.*
import ohos_app_cangjie_entry.service.JobService

@Component
public class ProfileView {
    var service: JobService
    @Watch[onGlobalRefreshChanged]
    @Prop var globalRefreshCounter: Int64
    var onLogout: () -> Unit
    var onGlobalRefresh: () -> Unit

    @State var currentUserName: String = ""
    @State var currentUserIncome: Int64 = 0
    @State var showMyDemands: Bool = false
    @State var showAppliedDemands: Bool = false
    @State var publishedJobCount: Int64 = 0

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
            return
        }

        let user = currentUser.getOrThrow()
        this.currentUserName = user.name
        this.currentUserIncome = user.totalIncome

        this.service.getAllJobs({ list =>
            var count = 0
            for (job in list) {
                if (job.publisherName == this.currentUserName) {
                    count++
                }
            }
            this.publishedJobCount = count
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
                        Circle(width: 80, height: 80)
                            .fill(UI_COLOR_PRIMARY)
                        Text("U")
                            .fontSize(30)
                            .fontWeight(FontWeight.Bold)
                            .fontColor(Color(0xFFFFFFFF))
                    }
                    .margin(top: 40, bottom: 20)

                    Text(this.currentUserName)
                        .fontSize(22)
                        .fontWeight(FontWeight.Bold)

                    Button("切换账号 / 退出登录")
                        .backgroundColor(UI_COLOR_WARNING)
                        .margin(top: 15)
                        .width(85.percent)
                        .height(40)
                        .onClick({ _ =>
                            this.service.logout()
                            this.onLogout()
                        })

                    Column() {
                        Row() {
                            Text("赚取兼职总收入")
                                .fontSize(16)
                                .fontColor(UI_COLOR_TEXT_SECONDARY)
                            Blank()
                            RefreshIconButton(onRefresh: { =>
                                this.refreshUser()
                            })
                        }
                        .width(100.percent)

                        Text("￥${this.currentUserIncome}")
                            .fontSize(36)
                            .fontColor(UI_COLOR_WARNING)
                            .fontWeight(FontWeight.Bold)
                            .margin(top: 10)

                        Row() {
                            Blank()
                            Text("查看已报名的需求 >")
                                .fontSize(14)
                                .fontColor(UI_COLOR_PRIMARY)
                        }
                        .width(100.percent)
                        .margin(top: 5)
                    }
                    .padding(30)
                    .margin(top: 30)
                    .width(85.percent)
                    .backgroundColor(UI_COLOR_CARD_BG)
                    .borderRadius(15)
                    .shadow(radius: 10, color: Color(0xDDDDDD))
                    .onClick({ _ => this.showAppliedDemands = true })

                    Column() {
                        Row() {
                            Text("我发布的需求")
                                .fontSize(16)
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
                    }
                    .padding(30)
                    .margin(top: 20)
                    .width(85.percent)
                    .backgroundColor(UI_COLOR_CARD_BG)
                    .borderRadius(15)
                    .shadow(radius: 10, color: Color(0xDDDDDD))
                    .onClick({ _ => this.showMyDemands = true })

                    Blank()
                }
                .width(100.percent)
                .padding(bottom: 10)
            }
            .width(100.percent)
            .height(100.percent)
            .backgroundColor(UI_COLOR_PAGE_BG)
        }
    }
}
