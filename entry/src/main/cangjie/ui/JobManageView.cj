package ohos_app_cangjie_entry.ui
import ohos.base.*
import ohos.arkui.component.*
import ohos.arkui.state_management.*
import ohos.arkui.state_macro_manage.*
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
	@State var refreshTick: Int64 = 0
	@State var messageSeq: Int64 = 0
	@State var messageOpacity: Float64 = Float64(1)
	private var messageTimer: Option<Timer> = Option<Timer>.None
	private var messageFadeTimer: Option<Timer> = Option<Timer>.None
	protected override func aboutToAppear(): Unit { this.refreshCurrentJob() }
	private func fadeMessage(seq: Int64): Unit { if (seq == this.messageSeq) { this.messageOpacity = Float64(0.35) } }
	private func clearMessage(seq: Int64): Unit { if (seq == this.messageSeq) { this.message = ""; this.messageOpacity = Float64(1); this.messageTimer = Option<Timer>.None; this.messageFadeTimer = Option<Timer>.None } }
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
			this.messageSeq++
			this.message = ""
			this.isError = false
			this.messageOpacity = Float64(1)
			this.messageTimer = Option<Timer>.None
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
	private func refreshCurrentJob() {
		this.service.getAllJobs({ list =>
			for (item in list) {
				if (item.id == this.job.id) {
					this.job = item
					this.refreshTick++
					return
				}
			}
		})
	}
	private func syncLocalApplication(appName: String, nextStatus: String): Unit {
		for (app in this.job.applications) {
			if (app.name == appName) {
				if (app.status != ApplicationStatus.approved && nextStatus == ApplicationStatus.approved) { this.job.recruited++ }
				if (app.status == ApplicationStatus.approved && nextStatus != ApplicationStatus.approved && this.job.recruited > 0) { this.job.recruited-- }
				app.status = nextStatus
				this.refreshTick++
				return
			}
		}
	}
	private func handleReject(app: Application) {
		this.service.decideApplication(this.job.id, app.name, "reject", { ok =>
			if (ok) {
				this.syncLocalApplication(app.name, ApplicationStatus.rejected)
				this.onRefresh()
				this.refreshCurrentJob()
			} else {
				this.showMessage(this.service.getLastError(), true)
			}
		})
	}
	private func handleApprove(app: Application) {
		this.service.decideApplication(this.job.id, app.name, "approve", { ok =>
			if (ok) {
				this.syncLocalApplication(app.name, ApplicationStatus.approved)
				this.onRefresh()
				this.refreshCurrentJob()
			} else {
				this.showMessage(this.service.getLastError(), true)
			}
		})
	}
	func build() {
		Stack(alignContent: Alignment.Center) {
			Column() {
				Text(this.refreshTick.toString()).height(0).opacity(Float64(0))
				PageHeaderView(title: "报名审核", subtitle: this.job.title, onBack: this.onBack, onRefresh: { => this.refreshCurrentJob() })
				StatusMessageView(message: this.message, isError: this.isError, opacityValue: this.messageOpacity)
				Row() {
					StatCard(label: "待审核", value: countApplications(this.job, ApplicationStatus.pending).toString(), accent: UI_COLOR_WARNING)
					StatCard(label: "已通过", value: countApplications(this.job, ApplicationStatus.approved).toString(), accent: UI_COLOR_SUCCESS)
				}.width(92.percent).margin(bottom: 14)
				List(space: 12) {
					ForEach(this.job.applications, itemGenerator: { app: Application, idx: Int64 =>
						ListItem() {
							ApplicationReviewCard(
								app: app,
								onApprove: { => this.handleApprove(app) },
								onReject: { => this.handleReject(app) }
							)
						}
					})
					ListItem() { ListSpacer(heightValue: 88) }
				}.width(92.percent).layoutWeight(1)
			}.width(100.percent).height(100.percent).backgroundColor(UI_COLOR_PAGE_BG)
		}.width(100.percent).height(100.percent)
	}
}
@Component
class ApplicationReviewCard {
	@Prop var app: Application
	var onApprove: () -> Unit
	var onReject: () -> Unit
	func build() {
		Column() {
			Row() {
				UserBriefCard(name: this.app.name, subtitle: "报名时间 " + this.app.appliedAt)
			}.width(100.percent)
			if (this.app.contactInfo.size > 0) {
				UiText(text: "联系方式 " + this.app.contactInfo, size: UI_FONT_SIZE_HINT, color: UI_COLOR_TEXT_SECONDARY, top: 10)
			}
			if (this.app.applyMessage.size > 0) {
				UiText(text: this.app.applyMessage, size: UI_FONT_SIZE_HINT, color: UI_COLOR_TEXT_SECONDARY, top: 10)
			}
			Row() {
				StatusTag(status: this.app.status)
				Blank()
				if (this.app.status == ApplicationStatus.pending) {
					AppButton(text: "拒绝", bg: UI_COLOR_DANGER_SOFT, fg: UI_COLOR_DANGER, marginRight: 8, onClick: this.onReject)
					AppButton(text: "通过", bg: UI_COLOR_ACCENT, onClick: this.onApprove)
				}
			}.width(100.percent).margin(top: 14)
		}.alignItems(HorizontalAlign.Start).width(100.percent).padding(16).backgroundColor(if (this.app.status == ApplicationStatus.approved) { UI_COLOR_SUCCESS_SOFT } else { UI_COLOR_CARD_BG }).borderRadius(UI_RADIUS_CARD_SMALL).shadow(radius: Float64(8), color: Color(0x0D000000))
	}
}
