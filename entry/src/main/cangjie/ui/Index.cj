/**
 * Created on 2026/5/1
 */
package ohos_app_cangjie_entry.ui

import ohos.base.*
import ohos.component.*
import ohos.state_manage.*
import ohos.state_macro_manage.*
import ohos_app_cangjie_entry.service.JobService

@Entry
@Component
class MainIndex {
    @State var backendService: JobService = JobService()
    @State var currentIndex: Int64 = 0
    @State var isLogged: Bool = false // 记录登录态，默认第一次启动时为 false
    @State var globalRefreshCounter: Int64 = 0 // 全局刷新触发器
    @State var marketPublishTrigger: Int64 = 0
    @State var navBubbleOffsetX: Int64 = -88
    @State var hideBottomNav: Bool = false

    private func switchTab(index: Int64) {
        this.currentIndex = index
        this.globalRefreshCounter++
        let targetX = if (index == 0) { -88 } else { 88 }
        animateTo(AnimateParam(duration: 280), { =>
            this.navBubbleOffsetX = targetX
        })
    }

    func build() {
        if (!isLogged) {
            // 未登录展示登录界面
            LoginView(service: backendService, onLoginSuccess: { =>
                this.isLogged = true
            })
        } else {
            // 已登录展示应用主功能
            Stack(Alignment.Bottom) {
                if (this.currentIndex == 0) {
                    Column() {
                        MarketView(
                            service: backendService,
                            globalRefreshCounter: this.globalRefreshCounter,
                            publishTrigger: this.marketPublishTrigger,
                            onGlobalRefresh: { => this.globalRefreshCounter++ },
                            onPublishVisibilityChange: { visible =>
                                this.hideBottomNav = visible
                            }
                        )
                    }
                    .width(100.percent)
                    .height(100.percent)
                } else {
                    Column() {
                        ProfileView(
                            service: backendService,
                            globalRefreshCounter: this.globalRefreshCounter,
                            onLogout: { =>
                                this.isLogged = false
                                this.currentIndex = 0
                                this.navBubbleOffsetX = -88
                                this.hideBottomNav = false
                            },
                            onGlobalRefresh: { => this.globalRefreshCounter++ }
                        )
                    }
                    .width(100.percent)
                    .height(100.percent)
                }

                if (!this.hideBottomNav) {
                    // 液泡式底部导航栏
                    Column() {
                        Stack(Alignment.Center) {
                            Row() {}
                                .width(300)
                                .height(58)
                                .borderRadius(29)
                                .backgroundColor(Color(0xF2F5FA))

                            Row() {}
                                .width(112)
                                .height(42)
                                .borderRadius(21)
                                .backgroundColor(Color(0xDDEBFF))
                                .translateX(this.navBubbleOffsetX)

                            Row() {
                                Row() {
                                    Text("校园集市")
                                        .fontSize(14)
                                        .fontWeight(if (this.currentIndex == 0) { FontWeight.Bold } else { FontWeight.Normal })
                                        .fontColor(if (this.currentIndex == 0) { UI_COLOR_PRIMARY } else { UI_COLOR_TEXT_SECONDARY })
                                }
                                .width(112)
                                .height(42)
                                .justifyContent(FlexAlign.Center)
                                .onClick({ _ =>
                                    this.switchTab(0)
                                })

                                Row() {}
                                    .width(76)
                                    .height(42)

                                Row() {
                                    Text("个人中心")
                                        .fontSize(14)
                                        .fontWeight(if (this.currentIndex == 1) { FontWeight.Bold } else { FontWeight.Normal })
                                        .fontColor(if (this.currentIndex == 1) { UI_COLOR_PRIMARY } else { UI_COLOR_TEXT_SECONDARY })
                                }
                                .width(112)
                                .height(42)
                                .justifyContent(FlexAlign.Center)
                                .onClick({ _ =>
                                    this.switchTab(1)
                                })
                            }
                            .width(300)
                        }
                        .width(320)
                        .height(64)

                        Column() {
                            Button("+")
                                .width(56)
                                .height(56)
                                .borderRadius(28)
                                .fontSize(30)
                                .fontWeight(FontWeight.Bold)
                                .backgroundColor(UI_COLOR_PRIMARY)
                                .fontColor(Color(0xFFFFFF))
                                .onClick({ =>
                                    this.switchTab(0)
                                    this.marketPublishTrigger++
                                })
                            Text("发布需求")
                                .fontSize(11)
                                .fontColor(UI_COLOR_TEXT_SECONDARY)
                                .margin(top: 4)
                        }
                        .margin(top: -74)
                    }
                    .margin(bottom: 8)
                }
            }
        }
    }
}
