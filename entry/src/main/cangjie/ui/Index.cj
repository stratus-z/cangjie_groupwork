package ohos_app_cangjie_entry.ui
import ohos.base.*
import ohos.arkui.component.*
import ohos.arkui.component.common.ClickEvent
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
	@State var noticeIsError: Bool = false
	@State var noticeOpacityValue: Float64 = Float64(1)
	@State var jobsSnapshot: String = ""
	@State var myApplicationSnapshot: String = ""
	@State var showPublishComposer: Bool = false
	private var noticeController: TimedMessageController = TimedMessageController()
	private var applicationPollSeq: Int64 = 0
	private var applicationPollTimer: Option<Timer> = Option<Timer>.None
	private func applyNoticeState(text: String, err: Bool, opacityValue: Float64): Unit {
		this.realtimeNotice = text; this.noticeIsError = err; this.noticeOpacityValue = opacityValue
	}
	private func clearNotice(): Unit {
		this.noticeController.reset({ t: String, e: Bool, o: Float64 => this.applyNoticeState(t, e, o) })
	}
	private func pushRealtimeNotice(message: String): Unit {
		if (message.size == 0) { return }
		this.noticeController.showError(message, { t: String, e: Bool, o: Float64 => this.applyNoticeState(t, e, o) })
	}
	private func switchTab(index: Int64): Unit {
		this.showPublishComposer = false
		this.clearNotice()
		if (index == 2) { this.applicationUpdateBadgeCount = 0 }
		this.currentIndex = index
		this.globalRefreshCounter++
		if (index == 3) {
			this.backendService.refreshCurrentUser({ ok => this.globalRefreshCounter++ })
		}
	}
	private func openPublishComposer(): Unit { this.clearNotice(); this.showPublishComposer = true }
	private func finishPublishSuccess(): Unit {
		this.clearNotice(); this.showPublishComposer = false; this.currentIndex = 1; this.notifyGlobalRefresh()
	}
	private func notifyGlobalRefresh(): Unit {
		this.globalRefreshCounter++; this.refreshRemoteState()
	}
	private func refreshRemoteState(): Unit {
		if (!this.isLogged) {
			this.pendingApplicationCount = 0; this.applicationUpdateBadgeCount = 0
			this.jobsSnapshot = ""; this.myApplicationSnapshot = ""; this.clearNotice()
			return
		}
		let userName = this.backendService.getCurrentUserName()
		if (userName.size == 0) {
			this.pendingApplicationCount = 0; this.jobsSnapshot = ""; this.myApplicationSnapshot = ""
			return
		}
		this.backendService.getAllJobs({ list: ArrayList<Job> =>
			let (snapshot, mySnapshot, count) = buildJobsOverviewSnapshot(list, userName)
			if (snapshot != this.jobsSnapshot) { this.globalRefreshCounter++ }
			if (this.myApplicationSnapshot.size > 0 && mySnapshot != this.myApplicationSnapshot && this.currentIndex != 2) {
				this.applicationUpdateBadgeCount = 1
			}
			this.jobsSnapshot = snapshot; this.myApplicationSnapshot = mySnapshot; this.pendingApplicationCount = count
		})
	}
	private func startApplicationPolling(): Unit {
		this.applicationPollSeq++; this.pollApplications(this.applicationPollSeq)
	}
	private func stopApplicationPolling(): Unit {
		this.applicationPollSeq++
		match (this.applicationPollTimer) {
			case Some(timer) => timer.cancel()
			case None => ()
		}
		this.applicationPollTimer = Option<Timer>.None
	}
	private func pollApplications(seq: Int64): Unit {
		if (seq != this.applicationPollSeq || !this.isLogged) { return }
		this.refreshRemoteState()
		this.applicationPollTimer = Some(Timer.once(Duration.millisecond * 1800, { => this.pollApplications(seq) }))
	}
	private func handleLogout(): Unit {
		this.isLogged = false; this.currentIndex = 0; this.showPublishComposer = false
		this.pendingApplicationCount = 0; this.applicationUpdateBadgeCount = 0
		this.jobsSnapshot = ""; this.myApplicationSnapshot = ""; this.clearNotice()
		this.stopApplicationPolling()
	}
	func build() {
		if (!this.isLogged) {
			LoginView(service: this.backendService, onLoginSuccess: { =>
				this.isLogged = true; this.currentIndex = 0; this.showPublishComposer = false
				this.refreshRemoteState(); this.startApplicationPolling()
			})
		} else {
			Stack(alignContent: Alignment.Bottom) {
				Column() {
					Column() {
						if (this.showPublishComposer) {
							PublishView(
								onPublish: {
									title: String, taskType: String, salary: Int64, desc: String, contactInfo: String,
									location: String, workingTime: String, deadline: String, quota: Int64, remark: String =>
									this.backendService.publishTask(title, taskType, salary, desc, contactInfo,
										location, workingTime, deadline, quota, remark, { success: Bool =>
										if (success) { this.finishPublishSuccess() }
										else { this.pushRealtimeNotice(this.backendService.getLastError()) }
									})
								},
								onCancel: { => this.showPublishComposer = false }
							)
						} else if (this.currentIndex == 0) {
							MarketView(service: this.backendService, globalRefreshCounter: this.globalRefreshCounter,
								onGlobalRefresh: { => this.notifyGlobalRefresh() })
						} else if (this.currentIndex == 1) {
							MyDemandsView(service: this.backendService, globalRefreshCounter: this.globalRefreshCounter,
								onGlobalRefresh: { => this.notifyGlobalRefresh() })
						} else if (this.currentIndex == 2) {
							AppliedDemandsView(service: this.backendService, globalRefreshCounter: this.globalRefreshCounter)
						} else {
							ProfileView(service: this.backendService, globalRefreshCounter: this.globalRefreshCounter,
								onLogout: { => this.handleLogout() })
						}
					}.width(100.percent).layoutWeight(1)
					if (!this.showPublishComposer) {
						Row() {
							BottomTabItem(index: 0, title: "首页", currentIndex: this.currentIndex, badgeCount: 0,
								onSelect: { index => this.switchTab(index) })
							BottomTabItem(index: 1, title: "发布", currentIndex: this.currentIndex,
								badgeCount: this.pendingApplicationCount, onSelect: { index => this.switchTab(index) })
							Column() {
								Button("+").width(54).height(54).borderRadius(27).fontSize(28).fontWeight(FontWeight.Bold)
								.backgroundColor(UI_COLOR_PRIMARY).fontColor(UI_COLOR_WHITE)
									.shadow(radius: Float64(10), color: UI_COLOR_PRIMARY_GLOW_SOFT).onClick({
										_: ClickEvent => this.openPublishComposer()
									})
							}.width(70).height(68).alignItems(HorizontalAlign.Center).justifyContent(FlexAlign.Center)
							BottomTabItem(index: 2, title: "报名", currentIndex: this.currentIndex,
								badgeCount: this.applicationUpdateBadgeCount, onSelect: { index => this.switchTab(index) })
							BottomTabItem(index: 3, title: "我的", currentIndex: this.currentIndex,
								badgeCount: 0, onSelect: { index => this.switchTab(index) })
						}.width(100.percent).height(72).padding(left: 8, right: 8).backgroundColor(UI_COLOR_CARD_BG)
						.shadow(radius: UI_SHADOW_SOFT_RADIUS, color: UI_COLOR_SHADOW_CARD)
					}
				}.width(100.percent).height(100.percent)
				if (this.realtimeNotice.size > 0) {
					Column() {
						StatusMessageView(message: this.realtimeNotice, isError: this.noticeIsError, opacityValue: this.noticeOpacityValue)
					}.width(100.percent).alignItems(HorizontalAlign.Center).margin(
						bottom: if (this.showPublishComposer) { 12 } else { 78 }
						).onClick({ _: ClickEvent => this.clearNotice() })
				}
			}.width(100.percent).height(100.percent)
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
				Text(this.title).fontSize(UI_FONT_SIZE_CAPTION)
					.fontWeight(if (this.currentIndex == this.index) { FontWeight.Bold } else { FontWeight.Normal })
					.fontColor(if (this.currentIndex == this.index) { UI_COLOR_PRIMARY } else { UI_COLOR_TEXT_SECONDARY })
			}.width(100.percent).height(68).justifyContent(FlexAlign.Center)
			if (this.badgeCount > 0) {
				Row() {
					Text(if (this.badgeCount > 99) { "99+" } else { this.badgeCount.toString() }).fontSize(10)
					.fontColor(UI_COLOR_WHITE).fontWeight(FontWeight.Bold)
				}.height(18).padding(left: 6, right: 6).backgroundColor(UI_COLOR_DANGER).borderRadius(UI_RADIUS_PILL)
				.margin(top: 8, right: 8)
			}
		}.layoutWeight(1).height(68).onClick({ _: ClickEvent => this.onSelect(this.index) })
	}
}
