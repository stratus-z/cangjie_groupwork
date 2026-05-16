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
	@State var messageSeq: Int64 = 0
	@State var messageOpacity: Float64 = Float64(1)
	private var messageTimer: Option<Timer> = Option<Timer>.None
	private var messageFadeTimer: Option<Timer> = Option<Timer>.None
	protected override func aboutToAppear(): Unit {
        this.syncStateFromJob(this.job); this.refreshCurrentJob()
    }
	private func fadeMessage(seq: Int64): Unit {
        if (seq == this.messageSeq) { this.messageOpacity = Float64(0.35) }
    }
	private func clearMessage(seq: Int64): Unit {
        if (seq == this.messageSeq) {
            this.message = ""; this.messageOpacity = Float64(1); this.messageTimer = Option<Timer>.None
            this.messageFadeTimer = Option<Timer>.None
        }
    }
	private func showMessage(text: String, error: Bool): Unit {
		match (this.messageTimer) {
			case Some(timer) => timer.cancel()
			case None => ()
		}
		match (this.messageFadeTimer) {
			case Some(timer) => timer.cancel()
			case None => ()
		}
		if (!error) {
			this.messageSeq++; this.message = ""; this.isError = false
			this.messageOpacity = Float64(1); this.messageTimer = Option<Timer>.None
            this.messageFadeTimer = Option<Timer>.None
			return
		}
		this.messageSeq++
		this.message = text
		this.isError = error
		this.messageOpacity = Float64(1)
		if (text.size > 0) {
			let localSeq = this.messageSeq
			this.messageFadeTimer = Some(Timer.once(Duration.millisecond * 7500, { => this.fadeMessage(localSeq) }))
			this.messageTimer = Some(Timer.once(Duration.millisecond * 10000, { => this.clearMessage(localSeq) }))
		}
	}
	private func reviewKey(index: Int64, name: String, status: String): String {
		return index.toString() + ":" + name + ":" + status + ":" + this.refreshTick.toString()
	}
	private func applyReviewSnapshot(keys: ArrayList<String>, names: ArrayList<String>, contacts: ArrayList<String>,
		statuses: ArrayList<String>, messages: ArrayList<String>, appliedTimes: ArrayList<String>,
		pendingCount: Int64, approvedCount: Int64
	): Unit {
		this.reviewKeys = keys; this.reviewNames = names; this.reviewContacts = contacts; this.reviewStatuses = statuses
		this.reviewMessages = messages; this.reviewAppliedTimes = appliedTimes; this.pendingReviewText = pendingCount.toString()
		this.approvedReviewText = approvedCount.toString(); this.statRenderKey = "stat-" + this.refreshTick.toString()
	}
	private func syncStateFromJob(job: Job): Unit {
		this.refreshTick++
		let keys = ArrayList<String>()
		let names = ArrayList<String>()
		let contacts = ArrayList<String>()
		let statuses = ArrayList<String>()
		let messages = ArrayList<String>()
		let appliedTimes = ArrayList<String>()
		var pendingCount: Int64 = 0
		var approvedCount: Int64 = 0
		var index: Int64 = 0
		for (app in job.applications) {
			keys.add(this.reviewKey(index, app.name, app.status)); names.add(app.name); contacts.add(app.contactInfo)
			statuses.add(app.status); messages.add(app.applyMessage); appliedTimes.add(app.appliedAt)
			if (app.status == ApplicationStatus.pending) { pendingCount++ }
			if (app.status == ApplicationStatus.approved) { approvedCount++ }
			index++
		}
		this.applyReviewSnapshot(keys, names, contacts, statuses, messages, appliedTimes, pendingCount, approvedCount)
	}
	private func valueAt(values: ArrayList<String>, index: Int64): String {
		if (index >= 0 && index < values.size) { return values[index] }
		return ""
	}
	private func reviewNameAt(index: Int64): String {
        return this.valueAt(this.reviewNames, index)
    }
	private func reviewContactAt(index: Int64): String {
        return this.valueAt(this.reviewContacts, index)
    }
	private func reviewStatusAt(index: Int64): String {
        return this.valueAt(this.reviewStatuses, index)
    }
	private func reviewMessageAt(index: Int64): String {
        return this.valueAt(this.reviewMessages, index)
    }
	private func reviewAppliedAt(index: Int64): String {
        return this.valueAt(this.reviewAppliedTimes, index)
    }
	private func syncRenderedApplication(appName: String, nextStatus: String): Unit {
		this.refreshTick++
		let keys = ArrayList<String>()
		let names = ArrayList<String>()
		let contacts = ArrayList<String>()
		let statuses = ArrayList<String>()
		let messages = ArrayList<String>()
		let appliedTimes = ArrayList<String>()
		var pendingCount: Int64 = 0
		var approvedCount: Int64 = 0
		var index: Int64 = 0
		while (index < this.reviewNames.size) {
			let name = this.reviewNameAt(index)
			let status = if (name == appName) { nextStatus } else { this.reviewStatusAt(index) }
			keys.add(this.reviewKey(index, name, status))
			names.add(name)
			contacts.add(this.reviewContactAt(index))
			statuses.add(status)
			messages.add(this.reviewMessageAt(index))
			appliedTimes.add(this.reviewAppliedAt(index))
			if (status == ApplicationStatus.pending) { pendingCount++ }
			if (status == ApplicationStatus.approved) { approvedCount++ }
			index++
		}
		this.applyReviewSnapshot(keys, names, contacts, statuses, messages, appliedTimes, pendingCount, approvedCount)
	}
	private func startManualRefresh(): Unit {
		this.isRefreshing = true
		this.refreshCurrentJob()
	}
	private func refreshCurrentJob() {
		this.service.getAllJobs({ list =>
			for (item in list) {
				if (item.id == this.job.id) {
					this.job = item
					this.syncStateFromJob(item)
					this.isRefreshing = false
					return
				}
			}
			this.isRefreshing = false
			if (this.service.getLastError().size > 0) { this.showMessage(this.service.getLastError(), true) }
		})
	}
	private func syncLocalApplication(appName: String, nextStatus: String): Unit {
		for (app in this.job.applications) {
			if (app.name == appName) {
				if (app.status != ApplicationStatus.approved && nextStatus == ApplicationStatus.approved) {
                    this.job.recruited++
                }
				if (app.status == ApplicationStatus.approved && nextStatus != ApplicationStatus.approved
                    && this.job.recruited > 0) {
                    this.job.recruited--
                }
				app.status = nextStatus
				this.syncRenderedApplication(appName, nextStatus)
				return
			}
		}
		this.syncRenderedApplication(appName, nextStatus)
	}
	private func handleReject(appName: String, appStatus: String) {
		if (this.actingApplicantName.size > 0 || appStatus != ApplicationStatus.pending) { return }
		this.actingApplicantName = appName
		this.service.decideApplication(this.job.id, appName, "reject", { ok =>
			this.actingApplicantName = ""
			if (ok) {
				this.syncLocalApplication(appName, ApplicationStatus.rejected)
				this.onRefresh()
				this.refreshCurrentJob()
			} else {
				this.showMessage(this.service.getLastError(), true)
				this.refreshCurrentJob()
			}
		})
	}
	private func handleApprove(appName: String, appStatus: String) {
		if (this.actingApplicantName.size > 0 || appStatus != ApplicationStatus.pending) { return }
		this.actingApplicantName = appName
		this.service.decideApplication(this.job.id, appName, "approve", { ok =>
			this.actingApplicantName = ""
			if (ok) {
				this.syncLocalApplication(appName, ApplicationStatus.approved)
				this.onRefresh()
				this.refreshCurrentJob()
			} else {
				this.showMessage(this.service.getLastError(), true)
				this.refreshCurrentJob()
			}
		})
	}
	func build() {
		Stack(alignContent: Alignment.Center) {
			Column() {
				Text(this.refreshTick.toString()).height(0).opacity(Float64(0))
				PageHeaderView(title: "报名审核", subtitle: this.job.title, onBack: this.onBack, onRefresh: { =>
                    this.startManualRefresh()
                })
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
										name: this.reviewNameAt(idx),
										contactInfo: this.reviewContactAt(idx),
										status: this.reviewStatusAt(idx),
										applyMessage: this.reviewMessageAt(idx),
										appliedAt: this.reviewAppliedAt(idx),
										busy: this.actingApplicantName == this.reviewNameAt(idx),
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
			Text(this.renderKey).height(0).opacity(Float64(0))
			UiText(text: this.label, size: UI_FONT_SIZE_HINT, color: UI_COLOR_TEXT_WEAK)
			UiText(text: this.value, size: 24, bold: true, color: this.accent, top: 8)
		}.alignItems(HorizontalAlign.Start).padding(16).backgroundColor(UI_COLOR_CARD_BG)
        .borderRadius(UI_RADIUS_CARD_SMALL).shadow(radius: Float64(8), color: Color(0x0B000000)).layoutWeight(1)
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
			Text(this.renderKey).height(0).opacity(Float64(0))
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
        ).borderRadius(UI_RADIUS_CARD_SMALL).shadow(radius: Float64(8), color: Color(0x0D000000))
	}
}
