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
public class MarketView {
	var service: JobService
	@Prop var globalRefreshCounter: Int64
	var onGlobalRefresh: () -> Unit
	@State var allJobs: ArrayList<Job>=ArrayList<Job>()
	@State var jobs: ArrayList<Job>=ArrayList<Job>()
	@State var selectedJob: Option<Job>=Option<Job>.None
	@State var selectedType: String=TaskType.all
	@State var isRefreshing: Bool=false
	@State var message: String=""
	@State var isError: Bool=false
	@State var refreshTick: Int64=0
	@State var messageSeq: Int64=0
	@State var messageOpacity: Float64=Float64(1)
	private var messageTimer: Option<Timer>=Option<Timer>.None
	private var messageFadeTimer: Option<Timer>=Option<Timer>.None
	protected override func aboutToAppear(): Unit {
		this.fetchData()
	}
	func onGlobalRefreshChanged(): Unit {
		this.fetchData()
	}
	private func fadeMessage(seq: Int64): Unit {
		if (seq==this.messageSeq) { this.messageOpacity=Float64(0.35) }
	}
	private func clearMessage(seq: Int64): Unit {
		if (seq==this.messageSeq) {
			this.message=""; this.messageOpacity=Float64(1); this.messageTimer=Option<Timer>.None
			this.messageFadeTimer=Option<Timer>.None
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
			this.messageSeq++; this.message=""; this.isError=false; this.messageOpacity=Float64(1)
			this.messageTimer=Option<Timer>.None; this.messageFadeTimer=Option<Timer>.None
			return
		}
		this.messageSeq++; this.message=text; this.isError=error; this.messageOpacity=Float64(1)
		if (text.size > 0) {
			let localSeq=this.messageSeq
			this.messageFadeTimer=Some(Timer.once(Duration.millisecond * 7500, { => this.fadeMessage(localSeq) }))
			this.messageTimer=Some(Timer.once(Duration.millisecond * 10000, { => this.clearMessage(localSeq) }))
		}
	}
	private func startManualRefresh(): Unit {
		this.isRefreshing=true; this.fetchData()
	}
	private func finishRefresh(text: String, error: Bool): Unit {
		if (this.isRefreshing) { this.isRefreshing=false }
		if (error) { this.showMessage(text, true) }
	}
	private func syncLocalApplication(jobId: Int64, contact: String, applyMessage: String): Unit {
		let userName=this.service.getCurrentUserName()
		if (userName.size==0) { return }
		for (job in this.allJobs) {
			if (job.id==jobId && findApplication(job, userName).isNone()) {
				job.applications.add(Application(userName, contactInfo: contact, status: ApplicationStatus.pending, applyMessage: applyMessage))
				this.applyFilter(); this.refreshTick++
				return
			}
		}
	}
	private func applyFilter(): Unit {
		let visible=ArrayList<Job>()
		for (job in this.allJobs) {
			if (job.status!=TaskStatus.expired && (this.selectedType==TaskType.all || job.taskType==this.selectedType)) { visible.add(job) }
		}
		this.jobs=visible
	}
	private func fetchData() {
		this.service.getAllJobs({ list: ArrayList<Job> =>
			this.allJobs=list; this.applyFilter(); this.refreshTick++
			this.selectedJob=refreshSelectedJob(this.selectedJob, list)
			if (list.size==0 && this.service.getLastError().size > 0) { this.finishRefresh(this.service.getLastError(), true) }
			else if (this.isRefreshing) { this.finishRefresh("", false) }
			else { this.isRefreshing=false }
		})
	}
	func build() {
		Stack(alignContent: Alignment.Center) {
			Column() {
			if (this.selectedJob.isSome()) {
				if (isPublisher(this.selectedJob.getOrThrow(), this.service.getCurrentUserName())) {
					JobManageView(job: this.selectedJob.getOrThrow(), service: this.service, onBack: { => this.selectedJob=None }, onRefresh: { => this.onGlobalRefresh() }
					)
				} else {
					JobDetailView(job: this.selectedJob.getOrThrow(), currentUserName: this.service.getCurrentUserName(), onBack: { => this.selectedJob=None }, onApply: { id: Int64, contact: String, applyMessage: String => this.handleApply(id, contact, applyMessage) }
					)
				}
			} else {
				Column() {
					PageHero(title: "校园集市", subtitle: "找兼职、接任务、赚生活费")
					Column() {
						TaskTypeChips(selectedType: this.selectedType, onTypeChange: { value => this.selectedType=value; this.applyFilter() }, includeAll: true)
					}.width(92.percent)
					StatusMessageView(message: this.message, isError: this.isError, opacityValue: this.messageOpacity)
					Refresh(RefreshOptions(refreshing: this.isRefreshing)) {
						Column() {
							Text(this.refreshTick.toString()).height(0).opacity(Float64(0))
							if (this.jobs.size==0) {
								EmptyStateView(text: "新的校园任务会显示在这里。")
							} else {
								List(space: 14) {
									ForEach(this.jobs, itemGenerator: { job: Job, index: Int64 =>
										ListItem() { TaskCard(job: job, currentUserName: this.service.getCurrentUserName(), refreshTick: this.refreshTick, onCardClick: { => this.selectedJob=Some(job) })
										}
									}, keyGenerator: { job: Job, index: Int64 => return job.id.toString() })
									ListItem() { ListSpacer() }
								}.width(92.percent).layoutWeight(1).padding(bottom: 16)
							}
						}.width(100.percent).layoutWeight(1)
					}.onRefreshing({ => this.startManualRefresh() }).width(100.percent).layoutWeight(1)
				}.width(100.percent).height(100.percent)
			}
			}.width(100.percent).height(100.percent).backgroundColor(UI_COLOR_PAGE_BG)
		}.width(100.percent).height(100.percent)
	}
	private func handleApply(jobId: Int64, contact: String, applyMessage: String) {
		if (contact.trimAscii().size==0) {
			this.showMessage("请填写联系方式后再报名", true)
			return
		}
		this.service.applyForJob(jobId, contact, applyMessage, { success: Bool =>
			if (success) {
				this.syncLocalApplication(jobId, contact, applyMessage); this.selectedJob=None
				this.onGlobalRefresh(); this.fetchData()
			} else {
				this.showMessage(this.service.getLastError(), true); this.fetchData()
			}
		})
	}
}
