package ohos_app_cangjie_entry.ui

import ohos.base.*
import ohos.arkui.component.*
import ohos.arkui.state_management.*
import ohos.arkui.state_macro_manage.*
import std.collection.ArrayList
import ohos_app_cangjie_entry.models.*
import ohos_app_cangjie_entry.service.JobService

@Component
public class IncomeView {
    var service: JobService
    @Prop var globalRefreshCounter: Int64
    var onBack: () -> Unit

    @State var summary: IncomeSummary = IncomeSummary(0, 0, 0, ArrayList<IncomeRecord>())
    @State var isLoading: Bool = true
    @State var message: String = ""

    protected override func aboutToAppear(): Unit {
        this.fetchData()
    }

    func onGlobalRefreshChanged(): Unit {
        this.fetchData()
    }

    private func fetchData(): Unit {
        this.isLoading = true
        this.service.getAllJobs({ jobs =>
            let user = this.service.getUserInfo()
            this.summary = calculateIncomeSummary(jobs, user.name)
            this.isLoading = false
            if (this.service.getLastError().size > 0) {
                this.message = this.service.getLastError()
            } else {
                this.message = ""
            }
        })
    }

    func build() {
        Column() {
            PageHeaderView(title: "收益统计", subtitle: "你的校园任务数据中心", onBack: this.onBack, onRefresh: { => this.fetchData() })
            if (this.isLoading) {
                LoadingView(text: "正在计算收益...")
            } else if (this.message.size > 0) {
                ErrorView(text: this.message, onRetry: { => this.fetchData() })
            } else {
                Scroll() {
                    Column() {
                        Column() {
                            Text("累计获得")
                                .fontSize(UI_FONT_SIZE_HINT)
                                .fontColor(Color(0xDFFFFFFF))
                                .width(100.percent)
                            Text("￥" + this.summary.totalEarned.toString())
                                .fontSize(40)
                                .fontWeight(FontWeight.Bold)
                                .fontColor(Color(0xFFFFFFFF))
                                .margin(top: 8)
                                .width(100.percent)
                            Text("继续保持稳定交付，信用和收益都会慢慢积累。")
                                .fontSize(UI_FONT_SIZE_HINT)
                                .fontColor(Color(0xDFFFFFFF))
                                .margin(top: 8)
                                .width(100.percent)
                        }
                        .alignItems(HorizontalAlign.Start)
                        .width(100.percent)
                        .padding(22)
                        .backgroundColor(UI_COLOR_PRIMARY)
                        .borderRadius(24)
                        .shadow(radius: Float64(18), color: Color(0x242F6BFF))

                        Row() {
                            StatCard(label: "本月获得", value: "￥" + this.summary.monthEarned.toString(), accent: UI_COLOR_WARNING)
                            StatCard(label: "入账笔数", value: this.summary.earnedCount.toString(), accent: UI_COLOR_SUCCESS)
                        }
                        .width(100.percent)
                        .margin(top: 14)
                        Row() {
                            StatCard(label: "明细", value: this.summary.records.size.toString(), accent: UI_COLOR_ACCENT)
                        }
                        .width(100.percent)
                        .margin(top: 10)

                        Column() {
                            Text("收益趋势")
                                .fontSize(UI_FONT_SIZE_SECTION)
                                .fontWeight(FontWeight.Bold)
                                .fontColor(UI_COLOR_TEXT_MAIN)
                                .width(100.percent)
                            Row() {
                                Column() {}
                                    .height(34)
                                    .layoutWeight(1)
                                    .borderRadius(10)
                                    .backgroundColor(UI_COLOR_PRIMARY_SOFT)
                                Column() {}
                                    .height(56)
                                    .layoutWeight(1)
                                    .borderRadius(10)
                                    .backgroundColor(UI_COLOR_ACCENT_SOFT)
                                    .margin(left: 8)
                                Column() {}
                                    .height(72)
                                    .layoutWeight(1)
                                    .borderRadius(10)
                                    .backgroundColor(UI_COLOR_WARNING_SOFT)
                                    .margin(left: 8)
                                Column() {}
                                    .height(48)
                                    .layoutWeight(1)
                                    .borderRadius(10)
                                    .backgroundColor(UI_COLOR_PRIMARY_SOFT)
                                    .margin(left: 8)
                            }
                            .alignItems(VerticalAlign.Bottom)
                            .height(90)
                            .width(100.percent)
                            .margin(top: 18)
                        }
                        .alignItems(HorizontalAlign.Start)
                        .padding(18)
                        .backgroundColor(UI_COLOR_CARD_BG)
                        .borderRadius(UI_RADIUS_CARD)
                        .margin(top: 14)
                        .width(100.percent)

                        Text("最近收益明细")
                            .fontSize(UI_FONT_SIZE_SECTION)
                            .fontWeight(FontWeight.Bold)
                            .fontColor(UI_COLOR_TEXT_MAIN)
                            .width(100.percent)
                            .margin(top: 20, bottom: 10)

                        if (this.summary.records.size == 0) {
                            EmptyStateView(text: "报名通过后，收入记录会出现在这里。")
                        } else {
                            ForEach(this.summary.records, itemGenerator: { record: IncomeRecord, index: Int64 =>
                                Row() {
                                    Column() {
                                        Text(record.taskTitle)
                                            .fontSize(UI_FONT_SIZE_BODY)
                                            .fontWeight(FontWeight.Bold)
                                            .fontColor(UI_COLOR_TEXT_MAIN)
                                            .maxLines(1)
                                        Text(record.status + " · " + record.settledAt)
                                            .fontSize(UI_FONT_SIZE_CAPTION)
                                            .fontColor(UI_COLOR_TEXT_WEAK)
                                            .margin(top: 4)
                                    }
                                    .alignItems(HorizontalAlign.Start)
                                    .layoutWeight(1)
                                    MoneyText(amount: record.amount, size: 22)
                                }
                                .width(100.percent)
                                .padding(16)
                                .backgroundColor(UI_COLOR_CARD_BG)
                                .borderRadius(UI_RADIUS_CARD_SMALL)
                                .margin(bottom: 10)
                            })
                        }
                        Row() {}
                            .height(80)
                    }
                    .width(92.percent)
                    .alignItems(HorizontalAlign.Center)
                }
                .layoutWeight(1)
                .width(100.percent)
            }
        }
        .width(100.percent)
        .height(100.percent)
        .backgroundColor(UI_COLOR_PAGE_BG)
    }
}
