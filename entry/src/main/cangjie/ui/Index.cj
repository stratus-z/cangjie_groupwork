package ohos_app_cangjie_entry.ui

import ohos.base.*
import ohos.arkui.component.*
import ohos.arkui.state_management.*
import ohos.arkui.state_macro_manage.*
import std.collection.ArrayList
import std.sync.*
import std.time.*
import ohos_app_cangjie_entry.models.*
import ohos_app_cangjie_entry.service.JobService

@Entry
@Component
class MainIndex {
    @State var backendService: JobService = JobService()
    @State var currentIndex: Int64 = 0
    @State var isLogged: Bool = false
    @State var globalRefreshCounter: Int64 = 0
    @State var pendingApplicationCount: Int64 = 0
    @State var applicationUpdateBadgeCount: Int64 = 0
    @State var realtimeNotice: String = ""
    @State var noticeSeq: Int64 = 0
    @State var noticeTicks: Int64 = 0
    @State var applicationPollSeq: Int64 = 0
    @State var jobsSnapshot: String = ""
    @State var myApplicationSnapshot: String = ""
    @State var showPublishComposer: Bool = false

    private func pushRealtimeNotice(message: String): Unit {
        if (message.size == 0) {
            return
        }
        this.noticeSeq++
        let localSeq = this.noticeSeq
        this.noticeTicks = 2
        this.realtimeNotice = message
        Timer.once(Duration.millisecond * 2200, { =>
            if (localSeq == this.noticeSeq) {
                this.realtimeNotice = ""
                this.noticeTicks = 0
            }
        })
    }

    private func switchTab(index: Int64): Unit {
        this.showPublishComposer = false
        this.realtimeNotice = ""
        this.noticeTicks = 0
        if (index == 2) {
            this.applicationUpdateBadgeCount = 0
        }
        this.currentIndex = index
        this.globalRefreshCounter++
    }

    private func openPublishComposer(): Unit {
        this.realtimeNotice = ""
        this.noticeTicks = 0
        this.showPublishComposer = true
    }

    private func finishPublishSuccess(): Unit {
        this.realtimeNotice = ""
        this.noticeTicks = 0
        this.showPublishComposer = false
        this.currentIndex = 1
        this.notifyGlobalRefresh()
    }

    private func tickNotice(): Unit {
        if (this.realtimeNotice.size == 0) {
            this.noticeTicks = 0
            return
        }
        if (this.noticeTicks <= 0) {
            this.realtimeNotice = ""
            return
        }
        this.noticeTicks--
    }

    private func notifyGlobalRefresh(): Unit {
        this.globalRefreshCounter++
        this.refreshRemoteState()
    }

    private func refreshRemoteState(): Unit {
        if (!this.isLogged) {
            this.pendingApplicationCount = 0
            this.applicationUpdateBadgeCount = 0
            this.jobsSnapshot = ""
            this.myApplicationSnapshot = ""
            this.realtimeNotice = ""
            this.noticeTicks = 0
            return
        }

        let userName = this.backendService.getCurrentUserName()
        if (userName.size == 0) {
            this.pendingApplicationCount = 0
            this.jobsSnapshot = ""
            this.myApplicationSnapshot = ""
            return
        }

        this.backendService.getAllJobs({ list: ArrayList<Job> =>
            var didPushNotice = false
            var count = 0
            var snapshot = ""
            var mySnapshot = ""
            for (job in list) {
                snapshot += job.id.toString() + ":" + job.recruited.toString() + "/" + job.totalQuota.toString() + ":"
                if (isPublisher(job, userName)) {
                    count += countApplications(job, ApplicationStatus.pending)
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
                this.pushRealtimeNotice("有新的报名等待审核")
                didPushNotice = true
            }
            if (this.myApplicationSnapshot.size > 0 && mySnapshot != this.myApplicationSnapshot) {
                this.pushRealtimeNotice("你的报名状态有更新")
                didPushNotice = true
                if (this.currentIndex != 2) {
                    this.applicationUpdateBadgeCount = 1
                }
            }

            this.jobsSnapshot = snapshot
            this.myApplicationSnapshot = mySnapshot
            this.pendingApplicationCount = count
            if (!didPushNotice) {
                this.tickNotice()
            }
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
        Timer.once(Duration.millisecond * 1800, { =>
            this.pollApplications(seq)
        })
    }

    func build() {
        if (!this.isLogged) {
            LoginView(service: this.backendService, onLoginSuccess: { =>
                this.isLogged = true
                this.currentIndex = 0
                this.showPublishComposer = false
                this.refreshRemoteState()
                this.startApplicationPolling()
            })
        } else {
            Stack(alignContent: Alignment.Bottom) {
                Column() {
                    Column() {
                        if (this.showPublishComposer) {
                            PublishView(
                                onPublish: { title: String, taskType: String, salary: Int64, desc: String, contactInfo: String, location: String, workingTime: String, deadline: String, quota: Int64, remark: String =>
                                    this.backendService.publishTask(title, taskType, salary, desc, contactInfo, location, workingTime, deadline, quota, remark, { success: Bool =>
                                        if (success) {
                                            this.finishPublishSuccess()
                                        } else {
                                            this.pushRealtimeNotice(this.backendService.getLastError())
                                        }
                                    })
                                },
                                onCancel: { => this.showPublishComposer = false }
                            )
                        } else if (this.currentIndex == 0) {
                            MarketView(
                                service: this.backendService,
                                globalRefreshCounter: this.globalRefreshCounter,
                                onGlobalRefresh: { => this.notifyGlobalRefresh() }
                            )
                        } else if (this.currentIndex == 1) {
                            MyDemandsView(
                                service: this.backendService,
                                globalRefreshCounter: this.globalRefreshCounter,
                                onGlobalRefresh: { => this.notifyGlobalRefresh() },
                                onBack: { => this.currentIndex = 0 }
                            )
                        } else if (this.currentIndex == 2) {
                            AppliedDemandsView(
                                service: this.backendService,
                                globalRefreshCounter: this.globalRefreshCounter,
                                onGlobalRefresh: { => this.notifyGlobalRefresh() },
                                onBack: { => this.currentIndex = 0 }
                            )
                        } else {
                            ProfileView(
                                service: this.backendService,
                                globalRefreshCounter: this.globalRefreshCounter,
                                onLogout: { =>
                                    this.isLogged = false
                                    this.currentIndex = 0
                                    this.showPublishComposer = false
                                    this.pendingApplicationCount = 0
                                    this.applicationUpdateBadgeCount = 0
                                    this.jobsSnapshot = ""
                                    this.myApplicationSnapshot = ""
                                    this.realtimeNotice = ""
                                    this.noticeTicks = 0
                                    this.applicationPollSeq++
                                },
                                onGlobalRefresh: { => this.notifyGlobalRefresh() }
                            )
                        }
                    }
                    .width(100.percent)
                    .layoutWeight(1)

                    if (!this.showPublishComposer) {
                        Row() {
                            BottomTabItem(index: 0, title: "首页", currentIndex: this.currentIndex, badgeCount: 0, onSelect: { index => this.switchTab(index) })
                            BottomTabItem(index: 1, title: "发布", currentIndex: this.currentIndex, badgeCount: this.pendingApplicationCount, onSelect: { index => this.switchTab(index) })

                            Column() {
                                Button("+")
                                    .width(54)
                                    .height(54)
                                    .borderRadius(27)
                                    .fontSize(28)
                                    .fontWeight(FontWeight.Bold)
                                    .backgroundColor(UI_COLOR_PRIMARY)
                                    .fontColor(Color(0xFFFFFFFF))
                                    .shadow(radius: Float64(10), color: Color(0x2A2F6BFF))
                                    .onClick({ _: ClickEvent => this.openPublishComposer() })
                            }
                            .width(70)
                            .height(68)
                            .alignItems(HorizontalAlign.Center)
                            .justifyContent(FlexAlign.Center)

                            BottomTabItem(index: 2, title: "报名", currentIndex: this.currentIndex, badgeCount: this.applicationUpdateBadgeCount, onSelect: { index => this.switchTab(index) })
                            BottomTabItem(index: 3, title: "我的", currentIndex: this.currentIndex, badgeCount: 0, onSelect: { index => this.switchTab(index) })
                        }
                        .width(100.percent)
                        .height(72)
                        .padding(left: 8, right: 8)
                        .backgroundColor(Color(0xFFFFFFFF))
                        .shadow(radius: Float64(8), color: Color(0x10000000))
                    }
                }
                .width(100.percent)
                .height(100.percent)

                if (this.realtimeNotice.size > 0) {
                    Column() {
                        StatusMessageView(message: this.realtimeNotice, isError: false)
                    }
                    .width(100.percent)
                    .alignItems(HorizontalAlign.Center)
                    .margin(bottom: if (this.showPublishComposer) { 12 } else { 78 })
                    .onClick({ _: ClickEvent =>
                        this.realtimeNotice = ""
                        this.noticeTicks = 0
                    })
                }
            }
            .width(100.percent)
            .height(100.percent)
        }
    }
}

@Component
class BottomTabItem {
    var index: Int64
    var title: String
    @Prop var currentIndex: Int64
    @Prop var badgeCount: Int64
    var onSelect: (Int64) -> Unit

    func build() {
        Stack(alignContent: Alignment.TopEnd) {
            Column() {
                Text(this.title)
                    .fontSize(UI_FONT_SIZE_CAPTION)
                    .fontWeight(if (this.currentIndex == this.index) { FontWeight.Bold } else { FontWeight.Normal })
                    .fontColor(if (this.currentIndex == this.index) { UI_COLOR_PRIMARY } else { UI_COLOR_TEXT_SECONDARY })
            }
            .width(100.percent)
            .height(68)
            .justifyContent(FlexAlign.Center)

            if (this.badgeCount > 0) {
                Row() {
                    Text(if (this.badgeCount > 99) { "99+" } else { this.badgeCount.toString() })
                        .fontSize(10)
                        .fontColor(Color(0xFFFFFFFF))
                        .fontWeight(FontWeight.Bold)
                }
                .height(18)
                .padding(left: 6, right: 6)
                .backgroundColor(UI_COLOR_DANGER)
                .borderRadius(UI_RADIUS_PILL)
                .margin(top: 8, right: 8)
            }
        }
        .layoutWeight(1)
        .height(68)
        .onClick({ _: ClickEvent => this.onSelect(this.index) })
    }
}
