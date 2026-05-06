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
import ohos_app_cangjie_entry.service.JobService

@Component
public class MyDemandsView {
    var service: JobService
    @Watch[onGlobalRefreshChanged]
    @Prop var globalRefreshCounter: Int64
    var onGlobalRefresh: () -> Unit
    var onBack: () -> Unit

    @State var myJobs: ArrayList<Job> = ArrayList<Job>()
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
            let userName = this.service.getUserInfo().name
            for (job in list) {
                if (job.publisherName == userName) {
                    filteredJobs.append(job)
                }
            }
            this.myJobs = filteredJobs
            this.uiRefreshTrigger++
        })
    }

    func build() {
        Column() {
            if (this.selectedJob.isSome()) {
                JobDetailView(
                    job: this.selectedJob.getOrThrow(),
                    currentUserName: this.service.getUserInfo().name,
                    onBack: { => this.selectedJob = None },
                    onApply: { id => this.selectedJob = None },
                    onDelete: { id => 
                        this.handleDelete(id)
                        this.selectedJob = None 
                    }
                )
            } else {
                Row() {
                    Button("←")
                        .backgroundColor(Color(0xAAAAAA))
                        .margin(right: 10)
                        .onClick({ _ => this.onBack() })

                    Text("我发布的需求")
                        .fontSize(24)
                        .fontWeight(FontWeight.Bold)
                    
                    Blank()

                    Button("↻")
                        .fontSize(20)
                        .fontWeight(FontWeight.Bold)
                        .backgroundColor(Color.TRANSPARENT)
                        .fontColor(Color(0x32CD32))
                        .onClick({ _ => this.fetchData() })
                }.width(90.percent).margin(top: 20, bottom: 20)

                // 强制刷新渲染
                if (this.uiRefreshTrigger % 2 == 0) {
                    if (this.myJobs.size == 0) {
                        Column() {
                            Text("暂无发布的需求")
                                .fontSize(16)
                                .fontColor(Color(0x999999))
                                .margin(top: 50)
                        }.width(100.percent)
                    } else {
                        List(space: 15) {
                            ForEach(this.myJobs, itemGenerator: { job: Job, index: Int64 =>
                                ListItem() {
                                    JobCard(
                                        job: job,
                                        currentUserName: this.service.getUserInfo().name,
                                        refreshCounter: this.uiRefreshTrigger,
                                        onApply: { id => }, // 已屏蔽
                                        onDelete: { id => this.handleDelete(id) },
                                        onClick: { => this.selectedJob = Some(job) }
                                    )
                                }
                            })
                        }
                        .width(90.percent)
                        .layoutWeight(1)
                        .padding(bottom: 10)
                    }
                } else {
                    if (this.myJobs.size == 0) {
                        Column() {
                            Text("暂无发布的需求")
                                .fontSize(16)
                                .fontColor(Color(0x999999))
                                .margin(top: 50)
                        }.width(100.percent)
                    } else {
                        List(space: 15) {
                            ForEach(this.myJobs, itemGenerator: { job: Job, index: Int64 =>
                                ListItem() {
                                    JobCard(
                                        job: job,
                                        currentUserName: this.service.getUserInfo().name,
                                        refreshCounter: this.uiRefreshTrigger,
                                        onApply: { id => }, // 已屏蔽
                                        onDelete: { id => this.handleDelete(id) },
                                        onClick: { => this.selectedJob = Some(job) }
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
        }
        .width(100.percent)
        .height(100.percent)
        .backgroundColor(Color(0xF5F5F5))
    }

    private func handleDelete(jobId: Int64) {
        let newJobs = ArrayList<Job>()
        for (i in 0..this.myJobs.size) {
            if (this.myJobs[i].id != jobId) {
                newJobs.append(this.myJobs[i])
            }
        }
        this.myJobs = newJobs
        this.uiRefreshTrigger++

        this.service.removeJob(jobId, { =>
            this.onGlobalRefresh() 
        })
    }
}



