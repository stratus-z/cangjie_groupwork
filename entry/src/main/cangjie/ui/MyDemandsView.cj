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
    private var livePollSeq: Int64 = 0
    protected override func aboutToAppear(): Unit {
        this.fetchData()
        this.startLivePolling()
    }
    protected override func aboutToDisappear(): Unit {
        this.livePollSeq++
    }
    private func startLivePolling() {
        this.livePollSeq++
        this.pollLive(this.livePollSeq)
    }
    private func pollLive(seq: Int64): Unit {
        if (seq != this.livePollSeq) {
            return
        }
        this.fetchData()
        Timer.once(Duration.millisecond * 2200, { => this.pollLive(seq) })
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
                    Refresh(RefreshOptions(refreshing: this.isRefreshing)) {
                        Column() {
                            if (this.visibleJobs.size == 0) {
                                EmptyStateView(text: "这里会展示你发布过的任务，以及待审核报名。")
                            } else {
                                List(space: 14) {
                                    ForEach(this.visibleJobs, itemGenerator: { job: Job, index: Int64 =>
                                        ListItem() {
                                            Column() {
                                                TaskCard(
                                                    job: job,
                                                    currentUserName: this.service.getCurrentUserName(),
                                                    onCardClick: { => this.selectedJob = Some(job) }
                                                )
                                                Row() {
                                                    AppButton(text: "审核报名", bg: UI_COLOR_PRIMARY, heightValue: 38, radius: UI_RADIUS_BUTTON, weight: 1, marginRight: 10, onClick: { => this.selectedJob = Some(job) })
                                                    AppButton(text: "关闭", bg: UI_COLOR_DANGER_SOFT, fg: UI_COLOR_DANGER, heightValue: 38, radius: UI_RADIUS_BUTTON, widthValue: 88, onClick: { => this.requestDelete(job.id) })
                                                }.width(100.percent).margin(top: 8)
                                            }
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
