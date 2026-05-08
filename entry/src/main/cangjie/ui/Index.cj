/**
 * Created on 2026/5/1
 */
package ohos_app_cangjie_entry.ui

import ohos.base.*
import ohos.component.*
import ohos.state_manage.*
import ohos.state_macro_manage.*
import std.sync.*
import std.time.*
import ohos_app_cangjie_entry.service.JobService

@Entry
@Component
class MainIndex {
    @State var backendService: JobService = JobService()
    @State var currentIndex: Int64 = 0
    @State var isLogged: Bool = false // 记录登录态，默认第一次启动时为 false
    @State var globalRefreshCounter: Int64 = 0 // 全局刷新触发器
    @State var marketPublishTrigger: Int64 = 0
    @State var navBubbleOffsetX: Int64 = -84
    @State var hideBottomNav: Bool = false
    @State var publishBtnOpacity: Float64 = 1.0
    @State var isPublishSheetVisible: Bool = false
    @State var publishLaunchSeq: Int64 = 0

    private func switchTab(index: Int64) {
        this.currentIndex = index
        this.globalRefreshCounter++
        let targetX = if (index == 0) { -84 } else { 84 }
        animateTo(AnimateParam(duration: 300, curve: Curve.FastOutSlowIn), { =>
            this.navBubbleOffsetX = targetX
        })
    }

    private func pulsePublishButton() {
        animateTo(AnimateParam(duration: 90, curve: Curve.EaseIn), { =>
            this.publishBtnOpacity = 0.72
        })
        Timer.once(Duration.millisecond * 95, { =>
            animateTo(AnimateParam(duration: 180, curve: Curve.EaseOut), { =>
                this.publishBtnOpacity = 1.0
            })
        })
    }

    private func openPublishFromFab() {
        // 先记录一次发布尝试，等 Market 页确认弹层打开后再持续隐藏底栏
        this.publishLaunchSeq++
        let launchSeq = this.publishLaunchSeq
        this.isPublishSheetVisible = false

        if (this.currentIndex != 0) {
            this.currentIndex = 0
            this.globalRefreshCounter++
        } else {
            this.globalRefreshCounter++
        }

        animateTo(AnimateParam(duration: 220, curve: Curve.FastOutSlowIn), { =>
            this.navBubbleOffsetX = -84
        })

        Timer.once(Duration.millisecond * 140, { =>
            this.marketPublishTrigger++
        })

        // 如果发布弹层未成功打开，自动恢复底栏，避免“点一次后 Tab 永久消失”
        Timer.once(Duration.millisecond * 900, { =>
            if (this.publishLaunchSeq == launchSeq && !this.isPublishSheetVisible) {
                this.hideBottomNav = false
            }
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
                                this.isPublishSheetVisible = visible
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
                                this.navBubbleOffsetX = -84
                                this.hideBottomNav = false
                                this.isPublishSheetVisible = false
                            },
                            onGlobalRefresh: { => this.globalRefreshCounter++ }
                        )
                    }
                    .width(100.percent)
                    .height(100.percent)
                }

                // 仅在“市场页且发布层可见”时隐藏底栏，避免状态残留导致无法切页
                if (!(this.currentIndex == 0 && this.isPublishSheetVisible)) {
                    // 液泡式底部导航栏
                    Column() {
                        Stack(Alignment.Center) {
                            Row() {}
                                .width(292)
                                .height(52)
                                .borderRadius(26)
                                .backgroundColor(Color(0xFCFFFFFF))
                                .shadow(radius: 6, color: Color(0x08000000))

                            Row() {}
                                .width(108)
                                .height(40)
                                .borderRadius(20)
                                .backgroundColor(UI_COLOR_PRIMARY_SOFT)
                                .translateX(this.navBubbleOffsetX)

                            Row() {
                                Row() {
                                    Text("校园集市")
                                        .fontSize(14)
                                        .fontWeight(if (this.currentIndex == 0) { FontWeight.Bold } else { FontWeight.Normal })
                                        .fontColor(if (this.currentIndex == 0) { UI_COLOR_PRIMARY } else { UI_COLOR_TEXT_SECONDARY })
                                }
                                .width(108)
                                .height(40)
                                .justifyContent(FlexAlign.Center)
                                .onClick({ _ =>
                                    this.switchTab(0)
                                })

                                Row() {}
                                    .width(76)
                                    .height(40)

                                Row() {
                                    Text("个人中心")
                                        .fontSize(14)
                                        .fontWeight(if (this.currentIndex == 1) { FontWeight.Bold } else { FontWeight.Normal })
                                        .fontColor(if (this.currentIndex == 1) { UI_COLOR_PRIMARY } else { UI_COLOR_TEXT_SECONDARY })
                                }
                                .width(108)
                                .height(40)
                                .justifyContent(FlexAlign.Center)
                                .onClick({ _ =>
                                    this.hideBottomNav = false
                                    this.switchTab(1)
                                })
                            }
                            .width(292)
                        }
                        .width(302)
                        .height(56)

                        Column() {
                            Button("+")
                                .width(60)
                                .height(60)
                                .borderRadius(30)
                                .fontSize(30)
                                .fontWeight(FontWeight.Bold)
                                .backgroundColor(UI_COLOR_PRIMARY)
                                .fontColor(Color(0xFFFFFF))
                                .shadow(radius: 14, color: Color(0x332F6BFF))
                                .opacity(this.publishBtnOpacity)
                                .onClick({ =>
                                    this.pulsePublishButton()
                                    this.openPublishFromFab()
                                })
                            Text("发布需求")
                                .fontSize(12)
                                .fontColor(UI_COLOR_TEXT_SECONDARY)
                                .fontWeight(FontWeight.Medium)
                                .margin(top: 6)
                        }
                        .margin(top: -74)
                    }
                    .margin(bottom: 8)
                }
            }
        }
    }
}
