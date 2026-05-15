package ohos_app_cangjie_entry.ui
import ohos.base.*
import ohos.arkui.component.*
import ohos.arkui.state_management.*
import ohos.arkui.state_macro_manage.*
import std.collection.ArrayList
import ohos_app_cangjie_entry.models.*
import ohos_app_cangjie_entry.service.JobService
@Component
public class MarketView {
	var service: JobService
	@Prop var globalRefreshCounter: Int64
	var onGlobalRefresh: () -> Unit
	@State var jobs: ArrayList<Job> = ArrayList<Job>()
	@State var visibleJobs: ArrayList<Job> = ArrayList<Job>()
	@State var selectedJob: Option<Job> = Option<Job>.None
	@State var keyword: String = ""
	@State var selectedType: String = TaskType.all
	@State var isRefreshing: Bool = false
	@State var message: String = ""
	@State var isError: Bool = false
	protected override func aboutToAppear(): Unit { this.fetchData() }
	func onGlobalRefreshChanged(): Unit { this.fetchData() }
	private func startManualRefresh(): Unit { this.isRefreshing = true; this.isError = false; this.message = "正在刷新..."; this.fetchData() }
	private func finishRefresh(text: String, error: Bool): Unit { if (this.isRefreshing) { this.isRefreshing = false; this.isError = error; this.message = text } else if (error) { this.isError = true; this.message = text } }
	private func applyFilter(): Unit {
		let filtered = ArrayList<Job>()
		for (job in this.jobs) {
			if (hasKeyword(job, this.keyword) && matchesTaskType(job, this.selectedType)) {
				filtered.add(job)
			}
		}
		this.visibleJobs = filtered
	}
	private func fetchData() {
		this.service.getAllJobs({ list: ArrayList<Job> =>
			this.jobs = list
			this.applyFilter()
			if (this.selectedJob.isSome()) {
				let selectedId = this.selectedJob.getOrThrow().id
				for (job in list) {
					if (job.id == selectedId) {
						this.selectedJob = Some(job)
						break
					}
				}
			}
			if (list.size == 0 && this.service.getLastError().size > 0) {
				this.finishRefresh(this.service.getLastError(), true)
			} else if (this.isRefreshing) {
				this.finishRefresh("刷新完成，已同步最新任务", false)
			} else {
				this.isRefreshing = false
			}
		})
	}
	func build() {
		Column() {
			if (this.selectedJob.isSome()) {
				if (isPublisher(this.selectedJob.getOrThrow(), this.service.getCurrentUserName())) {
					JobManageView(
						job: this.selectedJob.getOrThrow(),
						service: this.service,
						onBack: { => this.selectedJob = None },
						onRefresh: { => this.onGlobalRefresh() }
					)
				} else {
					JobDetailView(
						job: this.selectedJob.getOrThrow(),
						currentUserName: this.service.getCurrentUserName(),
						onBack: { => this.selectedJob = None },
						onApply: { id: Int64, contact: String, applyMessage: String => this.handleApply(id, contact, applyMessage) }
					)
				}
			} else {
				Column() {
					PageHero(title: "校园集市", subtitle: "找兼职、接任务、赚生活费")
					Column() {
						SearchFilterBar(
							keyword: this.keyword,
							selectedType: this.selectedType,
							onKeywordChange: { value: String =>
								this.keyword = value
								this.applyFilter()
							},
							onTypeChange: { value: String =>
								this.selectedType = value
								this.applyFilter()
							}
						)
					}.width(92.percent).margin(bottom: 12)
					StatusMessageView(message: this.message, isError: this.isError)
					JobRefreshList(jobs: this.visibleJobs, currentUserName: this.service.getCurrentUserName(), isRefreshing: this.isRefreshing,
						emptyText: "换个关键词或分类试试，新的校园任务会显示在这里。", bottomPadding: 16,
						onRefresh: { => this.startManualRefresh() }, onOpen: { job: Job => this.selectedJob = Some(job) }, onClose: { job: Job => () })
				}.width(100.percent).height(100.percent)
			}
		}.width(100.percent).height(100.percent).backgroundColor(UI_COLOR_PAGE_BG)
	}
	private func handleApply(jobId: Int64, contact: String, applyMessage: String) {
		if (contact.trimAscii().size == 0) {
			this.isError = true
			this.message = "请填写联系方式后再报名"
			return
		}
		this.service.applyForJob(jobId, contact, applyMessage, { success: Bool =>
			if (success) {
				this.isError = false
				this.message = "报名成功，等待发布者审核"
				this.selectedJob = None
				this.fetchData()
				this.onGlobalRefresh()
			} else {
				this.isError = true
				this.message = this.service.getLastError()
				this.fetchData()
			}
		})
	}
}
