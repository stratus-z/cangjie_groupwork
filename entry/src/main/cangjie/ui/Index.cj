/**
 * Created on 2026/5/1
 */
package ohos_app_cangjie_entry.ui

import ohos.base.*
import ohos.arkui.component.*
import ohos.arkui.state_management.*
import ohos.arkui.state_macro_manage.*
import std.collection.ArrayList
import std.sync.*
import std.time.*
import ohos_app_cangjie_entry.service.JobService
import ohos_app_cangjie_entry.models.Job

@Entry
@Component
class MainIndex {
    @State var backendService: JobService = JobService()
    @State var currentIndex: Int64 = 0
    @State var isLogged: Bool = false // 记录登录态，默认第一次启动时为 false
    @State var globalRefreshCounter: Int64 = 0 // 全局刷新触发器
    @State var navBubbleOffsetX: Int64 = -84
    @State var publishBtnOpacity: Float64 = 1.0
    @State var isGlobalPublishing: Bool = false
    @State var publishReturnIndex: Int64 = 0
    @State var publishSheetTranslateY: Int64 = 1200
    @State var pendingApplicationCount: Int64 = 0
    @State var applicationPollSeq: Int64 = 0
    @State var jobsSnapshot: String = ""
    @State var myApplicationSnapshot: String = ""
    @State var realtimeNotice: String = ""
    @State var noticeSeq: Int64 = 0

    private func pushRealtimeNotice(message: String): Unit {
        if (message.size == 0) {
            return
        }
        this.noticeSeq++
        let localSeq = this.noticeSeq
        this.realtimeNotice = message
        Timer.once(Duration.millisecond * 2200, { =>
            if (localSeq == this.noticeSeq) {
                this.realtimeNotice = ""
            }
        })
    }

    private func switchTab(index: Int64): Unit {
        this.currentIndex = index
        this.globalRefreshCounter++
        let targetX = if (index == 0) { -84 } else { 84 }
        this.getUIContext().animateTo(AnimateParam(duration: 300, curve: Curve.FastOutSlowIn), { =>
            this.navBubbleOffsetX = targetX
        })
    }

    private func pulsePublishButton(): Unit {
        this.getUIContext().animateTo(AnimateParam(duration: 90, curve: Curve.EaseIn), { =>
            this.publishBtnOpacity = 0.72
        })
        Timer.once(Duration.millisecond * 95, { =>
            this.getUIContext().animateTo(AnimateParam(duration: 180, curve: Curve.EaseOut), { =>
                this.publishBtnOpacity = 1.0
            })
        })
    }

    private func openPublishFromFab(): Unit {
        this.publishReturnIndex = this.currentIndex
        this.publishSheetTranslateY = 1200
        this.isGlobalPublishing = true
    }

    private func notifyGlobalRefresh(): Unit {
        this.globalRefreshCounter++
        this.refreshRemoteState()
    }

    private func closeGlobalPublish(): Unit {
        this.getUIContext().animateTo(AnimateParam(duration: 240, curve: Curve.EaseIn, onFinish: { =>
            this.isGlobalPublishing = false
            this.publishSheetTranslateY = 1200
            this.currentIndex = this.publishReturnIndex
            if (this.currentIndex == 0) {
                this.navBubbleOffsetX = -84
            } else {
                this.navBubbleOffsetX = 84
            }
        }), { =>
            this.publishSheetTranslateY = 1200
        })
    }

    private func finishGlobalPublishSuccess(): Unit {
        this.getUIContext().animateTo(AnimateParam(duration: 240, curve: Curve.EaseIn, onFinish: { =>
            this.isGlobalPublishing = false
            this.publishSheetTranslateY = 1200
            this.currentIndex = 0
            this.navBubbleOffsetX = -84
            this.notifyGlobalRefresh()
        }), { =>
            this.publishSheetTranslateY = 1200
        })
    }

    private func refreshRemoteState(): Unit {
        if (!this.isLogged) {
            this.pendingApplicationCount = 0
            this.jobsSnapshot = ""
            this.myApplicationSnapshot = ""
            this.realtimeNotice = ""
            return
        }

        let userName = this.backendService.getCurrentUserName()
        if (userName.size == 0) {
            this.pendingApplicationCount = 0
            this.jobsSnapshot = ""
            this.myApplicationSnapshot = ""
            this.realtimeNotice = ""
            return
        }

        this.backendService.getAllJobs({ list: ArrayList<Job> =>
            var count = 0
            var snapshot = ""
            var mySnapshot = ""
            for (job in list) {
                snapshot += job.id.toString() + ":" + job.recruited.toString() + "/" + job.totalQuota.toString() + ":"
                if (job.publisherName == userName) {
                    for (app in job.applications) {
                        if (app.status == "pending") {
                            count++
                        }
                    }
                }
                for (app in job.applications) {
                    snapshot += app.name + "-" + app.status + ";"
                    if (app.name == userName) {
                        mySnapshot += job.id.toString() + ":" + app.status + ":" + job.recruited.toString() + "/" + job.totalQuota.toString() + "|"
                    }
                }
                snapshot += "|"
            }

            if (snapshot != this.jobsSnapshot) {
                this.globalRefreshCounter++
            }
            if (count > this.pendingApplicationCount) {
                this.pushRealtimeNotice("有新的报名待你审核")
            }
            if (this.myApplicationSnapshot.size > 0 && mySnapshot != this.myApplicationSnapshot) {
                this.pushRealtimeNotice("你的报名状态有更新")
            }

            this.jobsSnapshot = snapshot
            this.myApplicationSnapshot = mySnapshot
            this.pendingApplicationCount = count
        })
    }

    private func startApplicationPolling(): Unit {
        this.applicationPollSeq++
        this.pollApplications(this.applicationPollSeq)
    }

    private func pollApplications(seq: Int64): Unit {
        if (seq != this.applicationPollSeq || !this.isLogged) {
            return
        }
        this.refreshRemoteState()
        Timer.once(Duration.millisecond * 1500, { =>
            this.pollApplications(seq)
        })
    }

    func build() {
        if (!isLogged) {
            // 未登录展示登录界面
            LoginView(service: backendService, onLoginSuccess: { =>
                this.isLogged = true
                this.refreshRemoteState()
                this.startApplicationPolling()
            })
        } else {
            // 已登录展示应用主功能
            Stack(alignContent: Alignment.Bottom) {
                if (this.currentIndex == 0) {
                    Column() {
                        MarketView(
                            service: backendService,
                            globalRefreshCounter: this.globalRefreshCounter,
                            onGlobalRefresh: { => this.notifyGlobalRefresh() }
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
                                this.isGlobalPublishing = false
                                this.pendingApplicationCount = 0
                                this.jobsSnapshot = ""
                                this.myApplicationSnapshot = ""
                                this.realtimeNotice = ""
                                this.applicationPollSeq++
                            },
                            onGlobalRefresh: { => this.notifyGlobalRefresh() }
                        )
                    }
                    .width(100.percent)
                    .height(100.percent)
                }

                if (!this.isGlobalPublishing) {
                    // 液泡式底部导航栏
                    Column() {
                        Stack(alignContent: Alignment.Center) {
                            Row() {}
                                .width(292)
                                .height(52)
                                .borderRadius(26)
                                .backgroundColor(Color(0xFCFFFFFF))
                                .shadow(radius: Float64(6), color: Color(0x08000000))

                            Row() {}
                                .width(108)
                                .height(40)
                                .borderRadius(20)
                                .backgroundColor(UI_COLOR_PRIMARY_SOFT)
                                .translate(x: Float64(this.navBubbleOffsetX))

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
                                .onClick({ _: ClickEvent =>
                                    this.switchTab(0)
                                })

                                Row() {}
                                    .width(76)
                                    .height(40)

                                Stack(alignContent: Alignment.TopEnd) {
                                    Row() {
                                        Text("个人中心")
                                            .fontSize(14)
                                            .fontWeight(if (this.currentIndex == 1) { FontWeight.Bold } else { FontWeight.Normal })
                                            .fontColor(if (this.currentIndex == 1) { UI_COLOR_PRIMARY } else { UI_COLOR_TEXT_SECONDARY })
                                    }
                                    .width(108)
                                    .height(40)
                                    .justifyContent(FlexAlign.Center)

                                    if (this.pendingApplicationCount > 0) {
                                        Row() {
                                            Text(if (this.pendingApplicationCount > 99) { "99+" } else { this.pendingApplicationCount.toString() })
                                                .fontSize(10)
                                                .fontColor(Color(0xFFFFFFFF))
                                                .fontWeight(FontWeight.Bold)
                                        }
                                        .height(18)
                                        .padding(left: 6, right: 6)
                                        .backgroundColor(UI_COLOR_DANGER)
                                        .borderRadius(UI_RADIUS_PILL)
                                    }
                                }
                                .width(108)
                                .height(40)
                                .onClick({ _: ClickEvent =>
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
                                .shadow(radius: Float64(14), color: Color(0x332F6BFF))
                                .opacity(this.publishBtnOpacity)
                                .onClick({ _: ClickEvent =>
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

                if (this.isGlobalPublishing) {
                    Stack() {
                        Column() {}
                            .width(100.percent)
                            .height(100.percent)
                            .backgroundColor(UI_COLOR_PAGE_BG)

                        Column() {
                            PublishView(
                                onAppearSheet: { =>
                                    this.getUIContext().animateTo(AnimateParam(duration: 300, curve: Curve.FastOutSlowIn), { =>
                                        this.publishSheetTranslateY = 0
                                    })
                                },
                                onPublish: { title: String, salary: Int64, desc: String, contactInfo: String, location: String, workingTime: String, quota: Int64 =>
                                    this.backendService.publishJob(title, salary, desc, contactInfo, location, workingTime, quota, { success: Bool =>
                                        if (success) {
                                            this.finishGlobalPublishSuccess()
                                        }
                                    })
                                },
                                onCancel: { =>
                                    this.closeGlobalPublish()
                                }
                            )
                        }
                        .width(100.percent)
                        .height(100.percent)
                        .translate(y: Float64(this.publishSheetTranslateY))
                    }
                    .width(100.percent)
                    .height(100.percent)
                }

                if (this.realtimeNotice.size > 0) {
                    Column() {
                        StatusMessageView(message: this.realtimeNotice, isError: false)
                    }
                    .width(100.percent)
                    .alignItems(HorizontalAlign.Center)
                    .margin(bottom: 92)
                }
            }
        }
    }
}
