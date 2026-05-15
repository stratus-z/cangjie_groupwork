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
public class AppliedDemandsView {
	var service: JobService
	@Prop var globalRefreshCounter: Int64
	@State var appliedJobs: ArrayList<Job> = ArrayList<Job>()
	@State var visibleJobs: ArrayList<Job> = ArrayList<Job>()
	@State var selectedJob: Option<Job> = Option<Job>.None
	@State var selectedStatus: String = TaskType.all
	@State var isRefreshing: Bool = false
	@State var message: String = ""
	@State var isError: Bool = false
	@State var refreshTick: Int64 = 0
	@State var messageSeq: Int64 = 0
	@State var messageOpacity: Float64 = Float64(1)
	private var messageTimer: Option<Timer> = Option<Timer>.None
	private var messageFadeTimer: Option<Timer> = Option<Timer>.None
	protected override func aboutToAppear(): Unit { this.fetchData() }
	func onGlobalRefreshChanged(): Unit { this.fetchData() }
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
	private func startManualRefresh(): Unit { this.isRefreshing = true; this.fetchData() }
	private func finishRefresh(text: String, error: Bool): Unit { if (this.isRefreshing) { this.isRefreshing = false; if (error) { this.showMessage(text, true) } } else if (error) { this.showMessage(text, true) } }
	private func applyFilter(): Unit {
		let filtered = ArrayList<Job>()
		let userName = this.service.getCurrentUserName()
		for (job in this.appliedJobs) {
			let status = applicationStatusOf(job, userName)
			if (this.selectedStatus == TaskType.all || status == this.selectedStatus) {
				filtered.add(job)
			}
		}
		this.visibleJobs = filtered
	}
	private func fetchData() {
		this.service.getAllJobs({ list: ArrayList<Job> =>
			let filteredJobs = ArrayList<Job>()
			let userName = this.service.getCurrentUserName()
			for (job in list) {
				if (findApplication(job, userName).isSome()) {
					filteredJobs.add(job)
				}
			}
			this.appliedJobs = filteredJobs
			this.applyFilter()
			this.refreshTick++
			if (this.selectedJob.isSome()) {
				let selectedId = this.selectedJob.getOrThrow().id
				for (job in filteredJobs) {
					if (job.id == selectedId) {
						this.selectedJob = Some(job)
						break
					}
				}
			}
			if (list.size == 0 && this.service.getLastError().size > 0) {
				this.finishRefresh(this.service.getLastError(), true)
			} else if (this.isRefreshing) {
				this.finishRefresh("", false)
			} else {
				this.isRefreshing = false
			}
		})
	}
	func build() {
		Stack(alignContent: Alignment.Center) {
			Column() {
			if (this.selectedJob.isSome()) {
				JobDetailView(
					job: this.selectedJob.getOrThrow(),
					currentUserName: this.service.getCurrentUserName(),
					onBack: { => this.selectedJob = None },
					onApply: { id: Int64, contact: String, applyMessage: String => () }
				)
			} else {
				PageHero(title: "我的报名", subtitle: "查看报名记录和审核进度", tagStatus: ApplicationStatus.pending, tagText: "报名记录")
				Column() {
					ApplicationStatusFilterBar(
						selectedStatus: this.selectedStatus,
						onStatusChange: { value =>
							this.selectedStatus = value
							this.applyFilter()
						}
					)
				}.width(92.percent).margin(bottom: 10)
				StatusMessageView(message: this.message, isError: this.isError, opacityValue: this.messageOpacity)
				Refresh(RefreshOptions(refreshing: this.isRefreshing)) {
					Column() {
						if (this.visibleJobs.size == 0) {
							EmptyStateView(text: "你报名过的任务会按审核状态显示在这里。")
						} else {
							List(space: 14) {
								ForEach(this.visibleJobs, itemGenerator: { job: Job, index: Int64 =>
									ListItem() {
										AppliedTaskRecord(
											job: job,
											currentUserName: this.service.getCurrentUserName(),
											refreshTick: this.refreshTick,
											onOpen: { => this.selectedJob = Some(job) }
										)
									}
								})
								ListItem() { ListSpacer() }
							}.width(92.percent).layoutWeight(1)
						}
					}.width(100.percent).layoutWeight(1)
				}.onRefreshing({ =>
					this.startManualRefresh()
				}).width(100.percent).layoutWeight(1)
			}
			}.width(100.percent).height(100.percent).backgroundColor(UI_COLOR_PAGE_BG)
		}.width(100.percent).height(100.percent)
	}
}
@Component
class AppliedTaskRecord {
	@Prop var job: Job
	var currentUserName: String
	@Prop var refreshTick: Int64
	var onOpen: () -> Unit
	private func applyStatus(): String {
		return applicationStatusOf(this.job, this.currentUserName)
	}
	private func appliedAtText(): String {
		match (findApplication(this.job, this.currentUserName)) {
			case Some(app) => return app.appliedAt
			case None => return "刚刚"
		}
	}
	func build() {
		Column() {
			Text(this.refreshTick.toString()).height(0).opacity(Float64(0))
			Row() {
				Column() {
					UiText(text: this.job.title, size: 18, bold: true, lines: 2)
					UiText(text: "报名时间 " + this.appliedAtText(), size: UI_FONT_SIZE_CAPTION, color: UI_COLOR_TEXT_WEAK, top: 5)
				}.alignItems(HorizontalAlign.Start).layoutWeight(1)
				MoneyText(amount: this.job.salary, size: 24)
			}.width(100.percent)
			Row() {
				StatusTag(status: this.applyStatus())
				Blank()
				AppButton(text: "详情", bg: UI_COLOR_PRIMARY_SOFT, fg: UI_COLOR_PRIMARY, onClick: this.onOpen)
			}.width(100.percent).margin(top: 14)
		}.padding(18).backgroundColor(UI_COLOR_CARD_BG).borderRadius(UI_RADIUS_CARD).shadow(radius: Float64(10), color: Color(0x0E000000)).width(100.percent)
	}
}
