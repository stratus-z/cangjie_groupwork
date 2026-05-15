package ohos_app_cangjie_entry.ui
import ohos.base.*
import ohos.arkui.component.*
import ohos.arkui.state_management.*
import ohos.arkui.state_macro_manage.*
import std.collection.ArrayList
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
	protected override func aboutToAppear(): Unit { this.fetchData() }
	func onGlobalRefreshChanged(): Unit { this.fetchData() }
	private func startManualRefresh(): Unit { this.isRefreshing = true; this.isError = false; this.message = "正在刷新..."; this.fetchData() }
	private func finishRefresh(text: String, error: Bool): Unit { if (this.isRefreshing) { this.isRefreshing = false; this.isError = error; this.message = text } else if (error) { this.isError = true; this.message = text } }
	private func applyFilter(): Unit {
		let filtered = ArrayList<Job>()
		for (job in this.myJobs) {
			if (this.selectedStatus == TaskType.all || statusForJob(job) == this.selectedStatus) {
				filtered.add(job)
			}
		}
		this.visibleJobs = filtered
	}
	private func fetchData() {
		this.service.getAllJobs({ list =>
			let filteredJobs = ArrayList<Job>()
			let userName = this.service.getCurrentUserName()
			for (job in list) {
				if (job.publisherName == userName) {
					filteredJobs.add(job)
				}
			}
			this.myJobs = filteredJobs
			this.applyFilter()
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
				this.finishRefresh("刷新完成，已同步我的发布", false)
			} else {
				this.isRefreshing = false
			}
		})
	}
	private func requestDelete(jobId: Int64): Unit {
		this.deletingJobId = jobId
		this.showDeleteDialog = true
	}
	private func confirmDelete(): Unit {
		let jobId = this.deletingJobId
		this.showDeleteDialog = false
		this.service.removeJob(jobId, { success =>
			if (success) {
				this.isError = false
				this.message = "已关闭并删除该任务"
				this.fetchData()
				this.onGlobalRefresh()
			} else {
				this.isError = true
				this.message = this.service.getLastError()
			}
		})
	}
	func build() {
		Stack() {
			Column() {
				if (this.selectedJob.isSome()) {
					JobManageView(
						job: this.selectedJob.getOrThrow(),
						service: this.service,
						onBack: { => this.selectedJob = None },
						onRefresh: { => this.onGlobalRefresh() }
					)
				} else {
					PageHero(title: "我的发布", subtitle: "管理任务与报名审核", tagStatus: TaskStatus.reviewing, tagText: "发布者")
					Column() {
						StatusFilterBar(
							selectedStatus: this.selectedStatus,
							onStatusChange: { value =>
								this.selectedStatus = value
								this.applyFilter()
							}
						)
					}.width(92.percent)
					StatusMessageView(message: this.message, isError: this.isError)
					JobRefreshList(jobs: this.visibleJobs, currentUserName: this.service.getCurrentUserName(), isRefreshing: this.isRefreshing,
						emptyText: "这里会展示你发布过的任务，以及待审核报名。", manageMode: true,
						onRefresh: { => this.startManualRefresh() }, onOpen: { job: Job => this.selectedJob = Some(job) }, onClose: { job: Job => this.requestDelete(job.id) })
				}
			}.width(100.percent).height(100.percent).backgroundColor(UI_COLOR_PAGE_BG)
			ConfirmDialog(
				visible: this.showDeleteDialog,
				title: "确认关闭任务？",
				message: "关闭后将从列表中移除，已报名同学会失去该任务入口。",
				confirmText: "关闭",
				onConfirm: { => this.confirmDelete() },
				onCancel: { => this.showDeleteDialog = false }
			)
		}.width(100.percent).height(100.percent)
	}
}
