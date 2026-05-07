/**
 * Created on 2026/5/1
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
public class MarketView {
    var service: JobService
    @Watch[onGlobalRefreshChanged]
    @Prop var globalRefreshCounter: Int64
    @Watch[onPublishTriggerChanged]
    @Prop var publishTrigger: Int64
    var onGlobalRefresh: () -> Unit
    var onPublishVisibilityChange: (Bool) -> Unit

    @State var jobs: ArrayList<Job> = ArrayList<Job>()
    @State var isPublishing: Bool = false
    @State var publishSheetTranslateY: Int64 = 1200
    @State var selectedJob: Option<Job> = Option<Job>.None
    
    @State var uiRefreshTrigger: Int64 = 0 
    @State var isRefreshing: Bool = false
    @State var message: String = ""
    @State var isError: Bool = false

    protected override func aboutToAppear() {
        this.fetchData()
    }

    func onGlobalRefreshChanged(): Unit {
        this.fetchData()
    }

    func onPublishTriggerChanged(): Unit {
        if (this.isPublishing) {
            // 已经打开时重复点击“发布需求”，保持弹层可见并回到展开位置
            animateTo(AnimateParam(duration: 180, curve: Curve.EaseOut), { =>
                this.publishSheetTranslateY = 0
            })
            return
        }
        this.openPublishSheet()
    }

    private func openPublishSheet() {
        this.selectedJob = None
        this.message = ""
        this.isError = false
        this.publishSheetTranslateY = 1200
        this.isPublishing = true
        this.onPublishVisibilityChange(true)
    }

    private func closePublishSheet() {
        animateTo(AnimateParam(duration: 240, curve: Curve.EaseIn, onFinish: { =>
            this.isPublishing = false
            this.publishSheetTranslateY = 1200
            this.onPublishVisibilityChange(false)
        }), { =>
            this.publishSheetTranslateY = 1200
        })
    }

    private func fetchData() {
        this.service.getAllJobs({ list =>
            this.jobs = list
            this.uiRefreshTrigger++ 
            if (this.isRefreshing) {
                Timer.once(Duration.millisecond * 420, { =>
                    this.isRefreshing = false
                })
            } else {
                this.isRefreshing = false
            }
            if (list.size == 0 && this.service.getLastError().size > 0) {
                this.isError = true
                this.message = this.service.getLastError()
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
                    onApply: { id, contact =>
                        this.handleApply(id, contact)
                        this.selectedJob = None
                    },
                    onDelete: { id =>
                        this.handleDelete(id)
                        this.selectedJob = None
                    }
                )
            } else {
                Stack(Alignment.Bottom) {
                    Column() {
                        Row() {
                            Text("校园兼职集市")
                                .fontSize(24)
                                .fontWeight(FontWeight.Bold)
                                .margin(top: 20, bottom: 20)

                            Blank()
                        }.width(90.percent)

                        StatusMessageView(message: this.message, isError: this.isError)

                        Refresh(RefreshParams(refreshing: this.isRefreshing)) {
                            List(space: 15) {
                                ForEach(this.jobs, itemGenerator: { job: Job, index: Int64 =>
                                    ListItem() {
                                        JobCard(
                                            job: job,
                                            currentUserName: this.service.getCurrentUserName(),
                                            refreshCounter: this.uiRefreshTrigger,
                                            onApply: { id, contact => this.handleApply(id, contact) },
                                            onDelete: { id => this.handleDelete(id) },
                                            onCardClick: { => this.selectedJob = Some(job) }
                                        )
                                    }
                                })
                            }
                            .width(90.percent)
                            .layoutWeight(1)
                            .padding(bottom: 10)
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
                    .width(100.percent)
                    .height(100.percent)

                    if (this.isPublishing) {
                        Column() {
                            PublishView(
                                onAppearSheet: { =>
                                    animateTo(AnimateParam(duration: 300, curve: Curve.FastOutSlowIn), { =>
                                        this.publishSheetTranslateY = 0
                                    })
                                },
                                onPublish: { title, salary, desc, contactInfo, location, workingTime, quota =>
                                    this.service.publishJob(title, salary, desc, contactInfo, location, workingTime, quota, { success =>
                                        if (success) {
                                            this.isError = false
                                            this.message = "发布成功"
                                            this.onGlobalRefresh()
                                            this.closePublishSheet()
                                        } else {
                                            this.isError = true
                                            this.message = this.service.getLastError()
                                        }
                                    })
                                },
                                onCancel: { =>
                                    this.closePublishSheet()
                                    this.message = ""
                                }
                            )
                        }
                        .width(100.percent)
                        .height(100.percent)
                        .translateY(this.publishSheetTranslateY)
                    }
                }
                .width(100.percent)
                .height(100.percent)
            }
        }
        .width(100.percent)
        .height(100.percent)
        .backgroundColor(UI_COLOR_PAGE_BG)
    }

    private func handleApply(jobId: Int64, contact: String) {
        let currentUserName = this.service.getCurrentUserName()
        if (currentUserName.size == 0) {
            this.isError = true
            this.message = "请先登录后再报名"
            return
        }
        for (i in 0..this.jobs.size) {
            if (this.jobs[i].id == jobId) {
                this.jobs[i].applications.append(Application(currentUserName, contact, "pending"))
                break
            }
        }
        this.uiRefreshTrigger++ 
        
        this.service.applyForJob(jobId, contact, { success =>
            if (success) {
                this.isError = false
                this.message = "报名成功，等待审核"
                this.onGlobalRefresh() 
            } else {
                this.isError = true
                this.message = this.service.getLastError()
                this.fetchData() 
            }
        })
    }

    private func handleDelete(jobId: Int64) {
        let newJobs = ArrayList<Job>()
        for (i in 0..this.jobs.size) {
            if (this.jobs[i].id != jobId) {
                newJobs.append(this.jobs[i])
            }
        }
        this.jobs = newJobs
        this.uiRefreshTrigger++ 

        this.service.removeJob(jobId, { success =>
            if (success) {
                this.isError = false
                this.message = "删除成功"
                this.onGlobalRefresh()
            } else {
                this.isError = true
                this.message = this.service.getLastError()
                this.fetchData()
            }
        })
    }
}

// 独立的商品(职位)卡片组件
@Component
class JobCard {
    var job: Job
    var currentUserName: String
    var refreshCounter: Int64
    var onApply: (Int64, String) -> Unit
    var onDelete: (Int64) -> Unit
    var onCardClick: () -> Unit

    // 计算按钮文本 (抽取逻辑，避免在 build 内部出现 let)
    func getBtnText(): String {
        for (a in job.applications) {
            if (a.name == currentUserName) { 
                if (a.status == "approved") { return "已通过" }
                return "待审核" 
            }
        }
        if (job.recruited >= job.totalQuota) { return "已满" }
        return "报名"
    }

    func build() {
        Row() {
            Column() {
                Text(job.title)
                    .fontSize(18)
                    .fontWeight(FontWeight.Medium)
                Text("发布人: " + job.publisherName)
                    .fontSize(12)
                    .fontColor(UI_COLOR_TEXT_WEAK)
                    .margin(top: 2)
            }
            .alignItems(HorizontalAlign.Start)
            .width(60.percent)

            Column() {
                Text("￥${job.salary}")
                    .fontSize(18)
                    .fontColor(UI_COLOR_WARNING)
                    .fontWeight(FontWeight.Bold)

                Text("(${job.recruited}/${job.totalQuota})")
                    .fontSize(12)
                    .fontColor(if (job.recruited >= job.totalQuota) { UI_COLOR_ERROR } else { UI_COLOR_TEXT_SECONDARY })
                    .margin(top: 5)

                Row() {
                    if (this.job.publisherName == this.currentUserName) {
                        Button("删除")
                            .width(50)
                            .height(30)
                            .margin(top: 10, right: 5)
                            .backgroundColor(UI_COLOR_DANGER)
                            .onClick({ _ => onDelete(job.id) })
                    }
                    
                    // 🌟 修复点：直接调用方法，不在 Row() 里面定义 let
                    Button(this.getBtnText())
                        .width(70)
                        .height(30)
                        .margin(top: 10)
                        .enabled(false) 
                }
            }
            .alignItems(HorizontalAlign.End)
            .width(40.percent)
        }
        .padding(15)
        .backgroundColor(UI_COLOR_CARD_BG)
        .borderRadius(10)
        .width(100.percent)
        .onClick({ _ => this.onCardClick() })
    }
}

@Component
class JobDetailView {
    var job: Job
    var currentUserName: String
    var onBack: () -> Unit
    var onApply: (Int64, String) -> Unit
    var onDelete: (Int64) -> Unit

    @State var applyContact: String = ""

    // 🌟 修复点：将计算逻辑抽取成类的私有方法
    private func getApplyStatus(): String {
        for (a in this.job.applications) {
            if (a.name == this.currentUserName) { return a.status }
        }
        return ""
    }

    private func isApplied(): Bool {
        return this.getApplyStatus().size > 0
    }

    private func isFull(): Bool {
        return this.job.recruited >= this.job.totalQuota
    }

    private func getSubmitBtnText(): String {
        if (this.isFull()) { return "已满员" }
        let status = this.getApplyStatus()
        if (status.size > 0) {
            if (status == "approved") { return "已通过" } else { return "待审核" }
        }
        return "提交报名"
    }

    func build() {
        Column() {
            Row() {
                Button("←")
                    .onClick({ _ => this.onBack() })
                    .margin(right: 20)
                    .backgroundColor(UI_COLOR_MUTED_BUTTON)

                Text("需求详情")
                    .fontSize(24)
                    .fontWeight(FontWeight.Bold)
            }
            .width(100.percent)
            .margin(top: 20, bottom: 20)

            Column() {
                Text(job.title)
                    .fontSize(22)
                    .fontWeight(FontWeight.Bold)
                    .margin(bottom: 10)

                Text("发布人: " + job.publisherName)
                    .fontSize(16)
                    .fontColor(UI_COLOR_TEXT_SECONDARY)
                    .margin(bottom: 5)

                Text("薪酬: ￥" + job.salary.toString())
                    .fontSize(18)
                    .fontColor(UI_COLOR_WARNING)
                    .fontWeight(FontWeight.Bold)
                    .margin(bottom: 5)

                Text("招募进度: " + job.recruited.toString() + " / " + job.totalQuota.toString())
                    .fontSize(16)
                    .margin(bottom: 5)

                Text("工作地点: " + if(job.location.size > 0) { job.location } else { "未指定" })
                    .fontSize(16)
                    .margin(bottom: 5)

                Text("工作时间: " + if(job.workingTime.size > 0) { job.workingTime } else { "随时" })
                    .fontSize(16)
                    .margin(bottom: 5)

                Text("发布者联系方式: " + if(job.contactInfo.size > 0) { job.contactInfo } else { "未提供" })
                    .fontSize(16)
                    .margin(bottom: 20)

                Text("需求描述:")
                    .fontSize(18)
                    .fontWeight(FontWeight.Medium)
                    .margin(bottom: 10)

                Text(job.desc)
                    .fontSize(16)
                    .fontColor(UI_COLOR_TEXT_MAIN)
                    .margin(bottom: 30)

                if (this.job.publisherName != this.currentUserName) {
                    // 🌟 修复点：直接调用判断方法
                    if (this.isApplied()) {
                        Text("当前状态: " + if(this.getApplyStatus() == "approved"){ "已通过" } else { "待审核" })
                            .fontSize(16)
                            .fontColor(UI_COLOR_WARNING)
                            .margin(bottom: 20)
                    } else {
                        TextInput(placeholder: "请输入您的联系方式(微信号/手机号)", text: this.applyContact)
                            .onChange({ val => this.applyContact = val })
                            .width(100.percent)
                            .height(50)
                            .margin(bottom: 20)
                    }
                }

                Row() {
                    if (this.job.publisherName == this.currentUserName) {
                        Button("删除发布")
                            .width(120)
                            .height(40)
                            .margin(right: 15)
                            .backgroundColor(UI_COLOR_DANGER)
                            .onClick({ _ => this.onDelete(job.id) })
                    }

                    // 🌟 修复点：移除了原本在这里的 let 语句，直接调用属性
                    Button(this.getSubmitBtnText())
                        .width(120)
                        .height(40)
                        // 逻辑判断直接调用分离好的方法
                        .enabled(!this.isApplied() && !this.isFull() && (this.job.publisherName != this.currentUserName) && this.applyContact.size > 0)
                        .onClick({ _ => this.onApply(job.id, this.applyContact) })
                }
            }
            .alignItems(HorizontalAlign.Start)
            .padding(20)
            .backgroundColor(UI_COLOR_CARD_BG)
            .borderRadius(10)
            .width(90.percent)
        }
        .width(100.percent)
        .height(100.percent)
        .backgroundColor(UI_COLOR_PAGE_BG)
    }
}
