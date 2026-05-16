package ohos_app_cangjie_entry.ui
import ohos.base.*
import ohos.arkui.component.*
import ohos.arkui.state_management.*
import ohos.arkui.state_macro_manage.*
import std.collection.ArrayList
import ohos_app_cangjie_entry.models.*
import ohos_app_cangjie_entry.service.JobService
@Component
public class JobManageView {
	var job: Job
	var service: JobService
	var onBack: () -> Unit
	var onRefresh: () -> Unit
	@State var message: String = ""
	@State var isError: Bool = false
	@State var reviewKeys: ArrayList<String> = ArrayList<String>()
	@State var reviewNames: ArrayList<String> = ArrayList<String>()
	@State var reviewContacts: ArrayList<String> = ArrayList<String>()
	@State var reviewStatuses: ArrayList<String> = ArrayList<String>()
	@State var reviewMessages: ArrayList<String> = ArrayList<String>()
	@State var reviewAppliedTimes: ArrayList<String> = ArrayList<String>()
	@State var pendingReviewText: String = "0"
	@State var approvedReviewText: String = "0"
	@State var statRenderKey: String = "stat-0"
	@State var isRefreshing: Bool = false
	@State var actingApplicantName: String = ""
	@State var refreshTick: Int64 = 0
	@State var messageOpacity: Float64 = Float64(1)
	private var messageController: TimedMessageController = TimedMessageController()
	protected override func aboutToAppear(): Unit {
		this.applySnapshot(buildReviewSnapshot(this.job, this.refreshTick + 1)); this.refreshCurrentJob()
	}
	private func showMessage(text: String, error: Bool): Unit {
		this.messageController.show(text, error, { t: String, e: Bool, o: Float64 =>
			this.message = t; this.isError = e; this.messageOpacity = o
		})
	}
	private func applySnapshot(snapshot: ReviewSnapshot): Unit {
		this.refreshTick++
		this.reviewKeys = snapshot.keys; this.reviewNames = snapshot.names; this.reviewContacts = snapshot.contacts
		this.reviewStatuses = snapshot.statuses; this.reviewMessages = snapshot.messages
		this.reviewAppliedTimes = snapshot.appliedTimes
		this.pendingReviewText = snapshot.pendingCount.toString()
		this.approvedReviewText = snapshot.approvedCount.toString()
		this.statRenderKey = "stat-" + this.refreshTick.toString()
	}
	private func currentSnapshot(): ReviewSnapshot {
		return ReviewSnapshot(this.reviewKeys, this.reviewNames, this.reviewContacts, this.reviewStatuses,
			this.reviewMessages, this.reviewAppliedTimes, 0, 0)
	}
	private func valueAt(values: ArrayList<String>, index: Int64): String {
		if (index >= 0 && index < values.size) { return values[index] }
		return ""
	}
	private func startManualRefresh(): Unit { this.isRefreshing = true; this.refreshCurrentJob() }
	private func refreshCurrentJob() {
		this.service.getAllJobs({ list =>
			for (item in list) {
				if (item.id == this.job.id) {
					this.job = item
					this.applySnapshot(buildReviewSnapshot(item, this.refreshTick + 1))
					this.isRefreshing = false
					return
				}
			}
			this.isRefreshing = false
			if (this.service.getLastError().size > 0) { this.showMessage(this.service.getLastError(), true) }
		})
	}
	private func syncLocalApplication(appName: String, nextStatus: String): Unit {
		applyDecisionToJob(this.job, appName, nextStatus)
		this.applySnapshot(updateReviewSnapshot(this.currentSnapshot(), appName, nextStatus, this.refreshTick + 1))
	}
	private func dispatchDecision(appName: String, appStatus: String, decision: String, nextStatus: String) {
		if (this.actingApplicantName.size > 0 || appStatus != ApplicationStatus.pending) { return }
		this.actingApplicantName = appName
		this.service.decideApplication(this.job.id, appName, decision, { ok =>
			this.actingApplicantName = ""
			if (ok) {
				this.syncLocalApplication(appName, nextStatus)
				this.onRefresh()
			} else {
				this.showMessage(this.service.getLastError(), true)
			}
			this.refreshCurrentJob()
		})
	}
	private func handleReject(appName: String, appStatus: String) {
		this.dispatchDecision(appName, appStatus, "reject", ApplicationStatus.rejected)
	}
	private func handleApprove(appName: String, appStatus: String) {
		this.dispatchDecision(appName, appStatus, "approve", ApplicationStatus.approved)
	}
	func build() {
		Stack(alignContent: Alignment.Center) {
			Column() {
				HiddenRefreshKey(token: this.refreshTick.toString())
				PageHeaderView(title: "报名审核", subtitle: this.job.title, onBack: this.onBack,
					onRefresh: { => this.startManualRefresh() })
				StatusMessageView(message: this.message, isError: this.isError, opacityValue: this.messageOpacity)
				Refresh(RefreshOptions(refreshing: this.isRefreshing)) {
					Column() {
						Row() {
							ReviewStatCard(renderKey: this.statRenderKey + "-pending", label: "待审核",
								value: this.pendingReviewText, accent: UI_COLOR_WARNING)
							ReviewStatCard(renderKey: this.statRenderKey + "-approved", label: "已通过",
								value: this.approvedReviewText, accent: UI_COLOR_SUCCESS)
						}.width(92.percent).margin(bottom: 14)
						List(space: 12) {
							ForEach(this.reviewKeys, itemGenerator: { rowKey: String, idx: Int64 =>
								ListItem() {
									ApplicationReviewCard(
										renderKey: rowKey,
										name: this.valueAt(this.reviewNames, idx),
										contactInfo: this.valueAt(this.reviewContacts, idx),
										status: this.valueAt(this.reviewStatuses, idx),
										applyMessage: this.valueAt(this.reviewMessages, idx),
										appliedAt: this.valueAt(this.reviewAppliedTimes, idx),
										busy: this.actingApplicantName == this.valueAt(this.reviewNames, idx),
										onApprove: { name: String, status: String => this.handleApprove(name, status) },
										onReject: { name: String, status: String => this.handleReject(name, status) }
									)
								}
							})
							ListItem() { ListSpacer(heightValue: 88) }
						}.width(92.percent).layoutWeight(1)
					}.width(100.percent).layoutWeight(1)
				}.onRefreshing({ => this.startManualRefresh() }).width(100.percent).layoutWeight(1)
			}.width(100.percent).height(100.percent).backgroundColor(UI_COLOR_PAGE_BG)
		}.width(100.percent).height(100.percent)
	}
}
@Component
class ReviewStatCard {
	@Prop var renderKey: String
	@Prop var label: String
	@Prop var value: String
	var accent: Color = UI_COLOR_PRIMARY
	func build() {
		Column() {
			HiddenRefreshKey(token: this.renderKey)
			UiText(text: this.label, size: UI_FONT_SIZE_HINT, color: UI_COLOR_TEXT_WEAK)
			UiText(text: this.value, size: 24, bold: true, color: this.accent, top: 8)
		}.alignItems(HorizontalAlign.Start).padding(16).backgroundColor(UI_COLOR_CARD_BG)
		.borderRadius(UI_RADIUS_CARD_SMALL).shadow(radius: UI_SHADOW_SOFT_RADIUS, color: UI_COLOR_SHADOW_LIGHT).layoutWeight(1)
	}
}
@Component
class ApplicationReviewCard {
	@Prop var renderKey: String
	@Prop var name: String
	@Prop var contactInfo: String
	@Prop var status: String
	@Prop var applyMessage: String
	@Prop var appliedAt: String
	@Prop var busy: Bool
	var onApprove: (String, String) -> Unit
	var onReject: (String, String) -> Unit
	func build() {
		Column() {
			HiddenRefreshKey(token: this.renderKey)
			Row() {
				UserBriefCard(name: this.name, subtitle: "报名时间 " + this.appliedAt)
			}.width(100.percent)
			if (this.contactInfo.size > 0) {
				UiText(text: "联系方式 " + this.contactInfo, size: UI_FONT_SIZE_HINT, color: UI_COLOR_TEXT_SECONDARY, top: 10)
			}
			if (this.applyMessage.size > 0) {
				UiText(text: this.applyMessage, size: UI_FONT_SIZE_HINT, color: UI_COLOR_TEXT_SECONDARY, top: 10)
			}
			Row() {
				StatusTag(status: this.status)
				Blank()
				if (this.status == ApplicationStatus.pending) {
					AppButton(text: "拒绝", bg: UI_COLOR_DANGER_SOFT, fg: UI_COLOR_DANGER, enabled: !this.busy,
						marginRight: 8, onClick: { => this.onReject(this.name, this.status) })
					AppButton(text: if (this.busy) { "处理中" } else { "通过" }, bg: UI_COLOR_ACCENT,
						enabled: !this.busy, onClick: { => this.onApprove(this.name, this.status) })
				}
			}.width(100.percent).margin(top: 14)
		}.alignItems(HorizontalAlign.Start).width(100.percent).padding(16).backgroundColor(
			if (this.status == ApplicationStatus.approved) { UI_COLOR_SUCCESS_SOFT }
			else { UI_COLOR_CARD_BG }
		).borderRadius(UI_RADIUS_CARD_SMALL).shadow(radius: UI_SHADOW_SOFT_RADIUS, color: UI_COLOR_SHADOW_SOFT)
	}
}
