/**
 * Created on 2026/5/1
 */
package ohos_app_cangjie_entry.ui

import ohos.base.*
import ohos.component.*
import ohos.state_manage.*
import ohos.state_macro_manage.*
import ohos.prompt_action.* // 导入用于 AlertDialog 的相关声明
import std.collection.*
import ohos_app_cangjie_entry.models.Job
import ohos_app_cangjie_entry.service.JobService

@Component
public class MarketView {
    // 注入后端服务
    var service: JobService
    @Watch[onGlobalRefreshChanged]
    @Prop var globalRefreshCounter: Int64
    var onGlobalRefresh: () -> Unit

    @State var jobs: ArrayList<Job> = ArrayList<Job>()
    @State var isPublishing: Bool = false

    protected override func aboutToAppear() {
        // 从后端获取数据
        this.jobs = service.getAllJobs()
    }

    // 观察全局刷新信号
    func onGlobalRefreshChanged(): Unit {
        this.jobs = this.service.getAllJobs()
    }

    func build() {
        Column() {
            if (this.isPublishing) {
                PublishView(
                    onPublish: { title, salary, desc, quota =>
                        this.service.publishJob(title, salary, desc, quota)
                        this.onGlobalRefresh()
                        this.isPublishing = false
                    },
                    onCancel: { =>
                        this.isPublishing = false
                    }
                )
            } else {
                Row() {
                    Text("校园兼职集市")
                        .fontSize(24)
                        .fontWeight(FontWeight.Bold)
                        .margin(top: 20, bottom: 20)
                    
                    Blank()

                    Button("刷新")
                        .backgroundColor(Color(0x32CD32))
                        .margin(right: 10)
                        .onClick({ _ =>
                            this.onGlobalRefresh()
                        })
                    
                    Button("发布需求")
                        .onClick({ _ => this.isPublishing = true })
                        .margin(top: 20, bottom: 20)
                }.width(90.percent)

                if (this.globalRefreshCounter % 2 == 0) {
                    List(space: 15) {
                        ForEach(this.jobs, itemGenerator: { job: Job, index: Int64 =>
                            ListItem() {
                                JobCard(
                                    job: job,
                                    currentUserName: this.service.getUserInfo().name,
                                    refreshCounter: this.globalRefreshCounter,
                                    onApply: { id => this.handleApply(id) },
                                    onDelete: { id => this.handleDelete(id) }
                                )
                            }
                        })
                    }
                    .width(90.percent)
                    .height(100.percent)
                } else {
                    List(space: 15) {
                        ForEach(this.jobs, itemGenerator: { job: Job, index: Int64 =>
                            ListItem() {
                                JobCard(
                                    job: job,
                                    currentUserName: this.service.getUserInfo().name,
                                    refreshCounter: this.globalRefreshCounter,
                                    onApply: { id => this.handleApply(id) },
                                    onDelete: { id => this.handleDelete(id) }
                                )
                            }
                        })
                    }
                    .width(90.percent)
                    .height(100.percent)
                }
            }
        }
        .width(100.percent)
        .backgroundColor(Color(0xF5F5F5))
    }

    // 处理报名事件，调用后端接口
    private func handleApply(jobId: Int64) {
        let success = this.service.applyForJob(jobId)
        if (success) {
            this.onGlobalRefresh()
        }
    }

    // 处理删除岗位
    private func handleDelete(jobId: Int64) {
        this.service.removeJob(jobId)
        this.onGlobalRefresh()
    }

    // 模拟发布功能
    private func handlePublish() {
        // 这里只是为了演示，直接硬编码添加一个测试岗位
        this.service.publishJob("代拿快递", 10, "三食堂菜鸟驿站代取", 1)
        this.onGlobalRefresh()
    }
}

// 独立的商品(职位)卡片组件
@Component
class JobCard {
    let job: Job
    let currentUserName: String
    let refreshCounter: Int64
    let onApply: (Int64) -> Unit
    let onDelete: (Int64) -> Unit

    func build() {
        Row() {
            Column() {
                Text(job.title)
                    .fontSize(18)
                    .fontWeight(FontWeight.Medium)
                Text("发布人: " + job.publisherName)
                    .fontSize(12)
                    .fontColor(Color(0x999999))
                    .margin(top: 2)
                Text(job.desc)
                    .fontSize(14)
                    .fontColor(Color(0x666666))
                    .margin(top: 5)
            }
            .alignItems(HorizontalAlign.Start)
            .width(60.percent)

            Column() {
                Text("￥${job.salary}")
                    .fontSize(18)
                    .fontColor(Color(0xFF4500))
                    .fontWeight(FontWeight.Bold)

                Text("(${job.recruited}/${job.totalQuota})")
                    .fontSize(12)
                    .fontColor(if (job.recruited >= job.totalQuota) { Color(0xFF0000) } else { Color(0x666666) })
                    .margin(top: 5)

                Row() {
                    if (this.job.publisherName == this.currentUserName) {
                        Button("删除")
                            .width(50)
                            .height(30)
                            .margin(top: 10, right: 5)
                            .backgroundColor(Color(0xFF6347))
                            .onClick({ _ => onDelete(job.id) })
                    }

                    Button(if (job.recruited >= job.totalQuota) { "已满" } else if (this.job.appliedUsers.contains(this.currentUserName)) { "已报" } else { "报名" })
                        .width(60)
                        .height(30)
                        .margin(top: 10)
                        .enabled(!this.job.appliedUsers.contains(this.currentUserName) && !(job.recruited >= job.totalQuota) && !(this.job.publisherName == this.currentUserName))
                        .onClick({ _ => onApply(job.id) })
                }
            }
            .alignItems(HorizontalAlign.End)
            .width(40.percent)
        }
        .padding(15)
        .backgroundColor(Color(0xFFFFFF))
        .borderRadius(10)
        .width(100.percent)
    }
}