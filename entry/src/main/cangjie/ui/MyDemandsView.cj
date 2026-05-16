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
public class MyDemandsView {
	var service: JobService
	@Prop var globalRefreshCounter: Int64
	var onGlobalRefresh: () -> Unit
	@State var myJobs: ArrayList<Job> = ArrayList<Job>()
	@State var visibleJobs: ArrayList<Job> = ArrayList<Job>()
	@State var selectedJob: Option<Job> = Option<Job>.None
	@State var selectedStatus: String = TaskType.all
	@State var deletingJobId: Int64 = -1
	@State var showDeleteDialog: Bool = false
	@State var isRefreshing: Bool = false
	@State var message: String = ""
	@State var isError: Bool = false
	@State var refreshTick: Int64 = 0
	@State var messageSeq: Int64 = 0
	@State var messageOpacity: Float64 = Float64(1)
	private var messageTimer: Option<Timer> = Option<Timer>.None
	private var messageFadeTimer: Option<Timer> = Option<Timer>.None
	protected override func aboutToAppear(): Unit {
        this.fetchData()
    }
	func onGlobalRefreshChanged(): Unit {
        this.fetchData()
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
			this.messageOpacity = Float64(1); this.messageTimer = Option<Timer>.None; this.messageFadeTimer = Option<Timer>.None
			return
		}
		this.messageSeq++; this.message = text
		this.isError = error; this.messageOpacity = Float64(1)
		if (text.size > 0) {
			let localSeq = this.messageSeq
			this.messageFadeTimer = Some(Timer.once(Duration.millisecond * 7500, { => this.fadeMessage(localSeq) }))
			this.messageTimer = Some(Timer.once(Duration.millisecond * 10000, { => this.clearMessage(localSeq) }))
		}
	}
	private func startManualRefresh(): Unit {
        this.isRefreshing = true; this.fetchData()
    }
	private func finishRefresh(text: String, error: Bool): Unit {
        if (this.isRefreshing) { this.isRefreshing = false }
        if (error) { this.showMessage(text, true) }
    }
	private func applyFilter(): Unit {
		let filtered = ArrayList<Job>()
		for (job in this.myJobs) {
			if (this.selectedStatus == TaskType.all || statusForJob(job) == this.selectedStatus) { filtered.add(job) }
		}
		this.visibleJobs = filtered
	}
	private func fetchData() {
		this.service.getAllJobs({ list =>
			let filteredJobs = jobsPublishedByUser(list, this.service.getCurrentUserName())
			this.myJobs = filteredJobs; this.applyFilter(); this.refreshTick++
			this.selectedJob = refreshSelectedJob(this.selectedJob, filteredJobs)
			if (list.size == 0 && this.service.getLastError().size > 0) {
				this.finishRefresh(this.service.getLastError(), true)
			} else if (this.isRefreshing) { this.finishRefresh("", false)
			} else { this.isRefreshing = false }
		})
	}
	private func requestDelete(jobId: Int64): Unit {
		this.deletingJobId = jobId; this.showDeleteDialog = true
	}
	private func confirmDelete(): Unit {
		let jobId = this.deletingJobId
		this.showDeleteDialog = false
		this.service.removeJob(jobId, { success =>
			if (success) {
				this.fetchData()
				this.onGlobalRefresh()
			} else {
				this.showMessage(this.service.getLastError(), true)
			}
		})
	}
	func build() {
		Stack(alignContent: Alignment.Center) {
			Column() {
				if (this.selectedJob.isSome()) {
					JobManageView(
						job: this.selectedJob.getOrThrow(), service: this.service,
						onBack: { => this.selectedJob = None },
						onRefresh: { => this.onGlobalRefresh() }
					)
				} else {
					PageHero(title: "我的发布", subtitle: "管理任务与报名审核", tagStatus: TaskStatus.reviewing, tagText: "发布者")
					Column() {
						StatusFilterBar(
							selectedStatus: this.selectedStatus,
							onStatusChange: { value => this.selectedStatus = value; this.applyFilter() }
						)
					}.width(92.percent)
					StatusMessageView(message: this.message, isError: this.isError, opacityValue: this.messageOpacity)
					Refresh(RefreshOptions(refreshing: this.isRefreshing)) {
						Column() {
							Text(this.refreshTick.toString()).height(0).opacity(Float64(0))
							if (this.visibleJobs.size == 0) {
								EmptyStateView(text: "这里会展示你发布过的任务，以及待审核报名。")
							} else {
								List(space: 14) {
									ForEach(this.visibleJobs, itemGenerator: { job: Job, index: Int64 =>
										ListItem() { Column() {
                                            TaskCard(job: job, currentUserName: this.service.getCurrentUserName(),
                                                refreshTick: this.refreshTick, onCardClick: { => this.selectedJob = Some(job) }
                                            )
                                            Row() {
                                                AppButton(text: "审核报名", bg: UI_COLOR_PRIMARY, heightValue: 38,
                                                    radius: UI_RADIUS_BUTTON, weight: 1, marginRight: 10,
                                                    onClick: { => this.selectedJob = Some(job) }
                                                )
                                                AppButton(text: "关闭", bg: UI_COLOR_DANGER_SOFT, fg: UI_COLOR_DANGER,
                                                    heightValue: 38, radius: UI_RADIUS_BUTTON, widthValue: 88,
                                                    onClick: { => this.requestDelete(job.id) }
                                                )
                                            }.width(100.percent).margin(top: 8)
										}}
									})
									ListItem() { ListSpacer() }
								}.width(92.percent).layoutWeight(1)
							}
						}.width(100.percent).layoutWeight(1)
					}.onRefreshing({ => this.startManualRefresh() }).width(100.percent).layoutWeight(1)
				}
			}.width(100.percent).height(100.percent).backgroundColor(UI_COLOR_PAGE_BG)
			ConfirmDialog(
				visible: this.showDeleteDialog, title: "确认关闭任务？", message: "关闭后将从列表中移除，已报名同学会失去该任务入口。",
				confirmText: "关闭", onConfirm: { => this.confirmDelete() }, onCancel: { => this.showDeleteDialog = false }
			)
		}.width(100.percent).height(100.percent)
	}
}
