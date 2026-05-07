/**
 * Created on 2026/5/6
 */
package ohos_app_cangjie_entry.ui

import ohos.base.*
import ohos.component.*
import ohos.state_manage.*
import ohos.state_macro_manage.*
import std.collection.*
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
                        .backgroundColor(UI_COLOR_MUTED_BUTTON)
                        .margin(right: 10)
                        .onClick({ _ => this.onBack() })

                    Text("已报名需求")
                        .fontSize(24)
                        .fontWeight(FontWeight.Bold)
                    
                    Blank()

                    RefreshIconButton(onRefresh: { => this.fetchData() })
                }.width(90.percent).margin(top: 20, bottom: 20)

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
                    }
                    .width(90.percent)
                    .layoutWeight(1)
                    .padding(bottom: 10)
                }
            }
        }
        .width(100.percent)
        .height(100.percent)
        .backgroundColor(UI_COLOR_PAGE_BG)
    }
}

