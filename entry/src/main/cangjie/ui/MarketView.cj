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
    @State var jobs: ArrayList<Job> = ArrayList<Job>()
    @State var visibleJobs: ArrayList<Job> = ArrayList<Job>()
    @State var selectedJob: Option<Job> = Option<Job>.None
    @State var keyword: String = ""
    @State var selectedType: String = TaskType.all
    @State var isRefreshing: Bool = false
    @State var message: String = ""
    @State var isError: Bool = false
    private var livePollSeq: Int64 = 0
    protected override func aboutToAppear(): Unit {
        this.fetchData()
        this.startLivePolling()
    }
    protected override func aboutToDisappear(): Unit {
        this.livePollSeq++
    }
    private func startLivePolling(): Unit {
        this.livePollSeq++
        this.pollLive(this.livePollSeq)
    }
    private func pollLive(seq: Int64): Unit {
        if (seq != this.livePollSeq) {
            return
        }
        this.fetchData()
        Timer.once(Duration.millisecond * 2200, { =>
            this.pollLive(seq)
        })
    }
    func onGlobalRefreshChanged(): Unit {
        this.fetchData()
    }
    private func startManualRefresh(): Unit {
        this.isRefreshing = true
        this.isError = false
        this.message = "正在刷新..."
        this.fetchData()
    }
    private func finishRefresh(text: String, error: Bool): Unit {
        if (this.isRefreshing) {
            this.isRefreshing = false
            this.isError = error
            this.message = text
        } else if (error) {
            this.isError = true
            this.message = text
        }
    }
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
                        onApply: { id: Int64, contact: String => this.handleApply(id, contact) }
                    )
                }
            } else {
                Column() {
                    PageHero(title: "校园集市", subtitle: "找兼职、接任务、赚生活费", tagStatus: TaskStatus.recruiting, tagText: "校内认证")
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
                    Refresh(RefreshOptions(refreshing: this.isRefreshing)) {
                        Column() {
                            if (this.visibleJobs.size == 0) {
                                EmptyStateView(text: "换个关键词或分类试试，新的校园任务会显示在这里。")
                            } else {
                                List(space: 14) {
                                    ForEach(this.visibleJobs, itemGenerator: { job: Job, index: Int64 =>
                                        ListItem() {
                                            TaskCard(
                                                job: job,
                                                currentUserName: this.service.getCurrentUserName(),
                                                onCardClick: { => this.selectedJob = Some(job) }
                                            )
                                        }
                                    })
                                    ListItem() { ListSpacer() }
                                }.width(92.percent).layoutWeight(1).padding(bottom: 16)
                            }
                        }.width(100.percent).layoutWeight(1)
                    }.onRefreshing({ =>
                        this.startManualRefresh()
                    }).width(100.percent).layoutWeight(1)
                }.width(100.percent).height(100.percent)
            }
        }.width(100.percent).height(100.percent).backgroundColor(UI_COLOR_PAGE_BG)
    }
    private func handleApply(jobId: Int64, contact: String) {
        if (contact.trimAscii().size == 0) {
            this.isError = true
            this.message = "请填写联系方式后再报名"
            return
        }
        this.service.applyForJob(jobId, contact, { success: Bool =>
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
