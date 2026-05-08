/**
 * Created on 2026/5/6
 */
package ohos_app_cangjie_entry.ui

import ohos.base.*
import ohos.component.*
import ohos.state_manage.*
import ohos.state_macro_manage.*
import std.collection.*
import std.sync.*
import std.time.*
import ohos_app_cangjie_entry.models.Job
import ohos_app_cangjie_entry.models.Application
import ohos_app_cangjie_entry.service.JobService

@Component
public class AppliedDemandsView {
    var service: JobService
    @Watch[onGlobalRefreshChanged]
    @Prop var globalRefreshCounter: Int64
    var onGlobalRefresh: () -> Unit
    var onBack: () -> Unit

    @State var appliedJobs: ArrayList<Job> = ArrayList<Job>()
    @State var selectedJob: Option<Job> = Option<Job>.None
    @State var uiRefreshTrigger: Int64 = 0
    @State var isRefreshing: Bool = false

    protected override func aboutToAppear() {
        this.fetchData()
    }

    func onGlobalRefreshChanged(): Unit {
        this.fetchData()
    }

    private func fetchData() {
        this.service.getAllJobs({ list =>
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
                    filteredJobs.append(job)
                }
            }
            this.appliedJobs = filteredJobs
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
                    onApply: { id, contact => this.selectedJob = None },
                    onDelete: { id => this.selectedJob = None }
                )
            } else {
                Row() {
                    Button("←")
                        .backgroundColor(UI_COLOR_PRIMARY_SOFT)
                        .fontColor(UI_COLOR_TEXT_SECONDARY)
                        .borderRadius(UI_RADIUS_PILL)
                        .height(36)
                        .margin(right: 12)
                        .onClick({ _ => this.onBack() })

                    Column() {
                        Text("已报名需求")
                            .fontSize(24)
                            .fontWeight(FontWeight.Bold)
                            .fontColor(UI_COLOR_TEXT_MAIN)
                        Text("查看你的报名记录和进度")
                            .fontSize(12)
                            .fontColor(UI_COLOR_TEXT_WEAK)
                            .margin(top: 2)
                    }
                    
                    Blank()

                    Button("刷新")
                        .height(34)
                        .fontSize(13)
                        .borderRadius(UI_RADIUS_PILL)
                        .backgroundColor(UI_COLOR_PRIMARY_SOFT)
                        .fontColor(UI_COLOR_PRIMARY)
                        .onClick({ => this.fetchData() })
                }.width(92.percent).margin(top: 22, bottom: 18)

                Refresh(RefreshParams(refreshing: this.isRefreshing)) {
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
                                            onApply: { id, contact => },
                                            onDelete: { id => },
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
