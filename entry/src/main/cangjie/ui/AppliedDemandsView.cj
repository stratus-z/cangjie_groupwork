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
                this.finishRefresh("刷新完成，已同步报名状态", false)
            } else {
                this.isRefreshing = false
            }
        })
    }
    func build() {
        Column() {
            if (this.selectedJob.isSome()) {
                JobDetailView(
                    job: this.selectedJob.getOrThrow(),
                    currentUserName: this.service.getCurrentUserName(),
                    onBack: { => this.selectedJob = None },
                    onApply: { id: Int64, contact: String => () }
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
                StatusMessageView(message: this.message, isError: this.isError)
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
                                            onOpen: { => this.selectedJob = Some(job) },
                                            onCancel: { =>
                                                this.isError = true
                                                this.message = "当前后端未提供取消报名接口，已审核或已提交记录暂不可撤销。"
                                            }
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
    }
}
@Component
class AppliedTaskRecord {
    var job: Job
    var currentUserName: String
    var onOpen: () -> Unit
    var onCancel: () -> Unit
    @State var opacityValue: Float64 = 1.0
    private func applyStatus(): String {
        return applicationStatusOf(this.job, this.currentUserName)
    }
    private func appliedAtText(): String {
        match (findApplication(this.job, this.currentUserName)) {
            case Some(app) => return app.appliedAt
            case None => return "刚刚"
        }
    }
    private func pressOpen(): Unit {
        this.getUIContext().animateTo(AnimateParam(duration: 90, curve: Curve.EaseIn), { =>
            this.opacityValue = 0.76
        })
        Timer.once(Duration.millisecond * 100, { =>
            this.getUIContext().animateTo(AnimateParam(duration: 170, curve: Curve.EaseOut), { =>
                this.opacityValue = 1.0
            })
        })
        this.onOpen()
    }
    func build() {
        Column() {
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
                AppButton(text: "详情", bg: UI_COLOR_PRIMARY_SOFT, fg: UI_COLOR_PRIMARY, marginRight: 8, onClick: { => this.pressOpen() })
                AppButton(text: "取消", bg: if (canCancelApplication(this.applyStatus())) { UI_COLOR_DANGER_SOFT } else { Color(0xFFF0F2F6) }, fg: if (canCancelApplication(this.applyStatus())) { UI_COLOR_DANGER } else { UI_COLOR_TEXT_WEAK }, enabled: canCancelApplication(this.applyStatus()), onClick: this.onCancel)
            }.width(100.percent).margin(top: 14)
        }.padding(18).backgroundColor(UI_COLOR_CARD_BG).borderRadius(UI_RADIUS_CARD).shadow(radius: Float64(10), color: Color(0x0E000000)).opacity(this.opacityValue).width(100.percent)
    }
}
