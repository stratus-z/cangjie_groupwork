/**
 * Created on 2026/5/6
 */
package ohos_app_cangjie_entry.ui

import ohos.base.*
import ohos.arkui.component.*
import ohos.arkui.state_management.*
import ohos.arkui.state_macro_manage.*
import std.collection.ArrayList
import std.sync.*
import std.time.*
import ohos_app_cangjie_entry.models.Job
import ohos_app_cangjie_entry.models.Application
import ohos_app_cangjie_entry.service.JobService

@Component
public class AppliedDemandsView {
    var service: JobService
    @Prop var globalRefreshCounter: Int64
    var onGlobalRefresh: () -> Unit
    var onBack: () -> Unit

    @State var appliedJobs: ArrayList<Job> = ArrayList<Job>()
    @State var selectedJob: Option<Job> = Option<Job>.None
    @State var uiRefreshTrigger: Int64 = 0
    @State var isRefreshing: Bool = false
    private var livePollSeq: Int64 = 0

    protected override func aboutToAppear() {
        this.fetchData()
        this.startLivePolling()
    }

    protected override func aboutToDisappear() {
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
        Timer.once(Duration.millisecond * 1800, { =>
            this.pollLive(seq)
        })
    }

    func onGlobalRefreshChanged(): Unit {
        this.fetchData()
    }

    private func fetchData() {
        this.service.getAllJobs({ list: ArrayList<Job> =>
            let filteredJobs = ArrayList<Job>()
            let userName = this.service.getCurrentUserName()
            if (userName.size == 0) {
                this.appliedJobs = filteredJobs
                this.uiRefreshTrigger++
                if (this.isRefreshing) {
                    Timer.once(Duration.millisecond * 320, { =>
                        this.isRefreshing = false
                    })
                }
                return
            }
            for (job in list) {
                var applied = false
                for (a in job.applications) {
                    if (a.name == userName) { applied = true; break }
                }
                if (applied) {
                    filteredJobs.add(job)
                }
            }
            this.appliedJobs = filteredJobs
            if (this.selectedJob.isSome()) {
                let selectedId = this.selectedJob.getOrThrow().id
                for (job in filteredJobs) {
                    if (job.id == selectedId) {
                        this.selectedJob = Some(job)
                        break
                    }
                }
            }
            this.uiRefreshTrigger++
            if (this.isRefreshing) {
                Timer.once(Duration.millisecond * 320, { =>
                    this.isRefreshing = false
                })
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
                    onApply: { id: Int64, contact: String => this.selectedJob = None },
                    onDelete: { id: Int64 => this.selectedJob = None }
                )
            } else {
                PageHeaderView(title: "已报名需求", subtitle: "查看你的报名记录和进度", onBack: this.onBack, onRefresh: { => this.fetchData() })

                Refresh(RefreshOptions(refreshing: this.isRefreshing)) {
                    Column() {
                        if (this.appliedJobs.size == 0) {
                            EmptyStateView(text: "暂无已报名的需求")
                        } else {
                            List(space: 15) {
                                ForEach(this.appliedJobs, itemGenerator: { job: Job, index: Int64 =>
                                    ListItem() {
                                        JobCard(
                                            job: job,
                                            currentUserName: this.service.getCurrentUserName(),
                                            refreshCounter: this.uiRefreshTrigger,
                                            onApply: { id: Int64, contact: String => },
                                            onDelete: { id: Int64 => },
                                            onCardClick: { => this.selectedJob = Some(job) }
                                        )
                                    }
                                })
                                ListItem() {
                                    Row() {}
                                        .height(118)
                                }
                            }
                            .width(92.percent)
                            .layoutWeight(1)
                            .padding(bottom: 16)
                        }
                    }
                    .width(100.percent)
                    .layoutWeight(1)
                }
                .onRefreshing({ =>
                    if (!this.isRefreshing) {
                        this.isRefreshing = true
                        this.fetchData()
                    }
                })
                .width(100.percent)
                .layoutWeight(1)
            }
        }
        .width(100.percent)
        .height(100.percent)
        .backgroundColor(UI_COLOR_PAGE_BG)
    }
}
