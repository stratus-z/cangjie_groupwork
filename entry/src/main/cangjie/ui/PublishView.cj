package ohos_app_cangjie_entry.ui

import ohos.base.*
import ohos.component.*
import ohos.state_manage.*
import ohos.state_macro_manage.*
import std.convert.*

@Component
public class PublishView {
    let onPublish: (String, Int64, String, String, String, String, Int64) -> Unit
    let onCancel: () -> Unit
    let onAppearSheet: () -> Unit

    @State var title: String = ""
    @State var salaryStr: String = ""
    @State var desc: String = ""
    @State var contactInfo: String = ""
    @State var location: String = ""
    @State var yearStr: String = ""
    @State var monthStr: String = ""
    @State var dayStr: String = ""
    @State var startHourStr: String = ""
    @State var startMinuteStr: String = ""
    @State var endHourStr: String = ""
    @State var endMinuteStr: String = ""
    @State var quotaStr: String = ""
    @State var errorMsg: String = ""

    private func containsReservedDelimiter(value: String): Bool {
        return value.indexOf("@@").isSome() || value.indexOf("||").isSome() || value.indexOf(";;").isSome()
    }

    private func isBlank(value: String): Bool {
        return value.trimAscii().size == 0
    }

    private func parseIntField(value: String): Option<Int64> {
        try {
            return Some(Int64.parse(value.trimAscii()))
        } catch (e: Exception) {
            return None
        }
    }

    private func twoDigits(value: Int64): String {
        if (value < 10) {
            return "0" + value.toString()
        }
        return value.toString()
    }

    protected override func aboutToAppear() {
        this.onAppearSheet()
    }

    private func submitPublish() {
        if (this.isBlank(this.title) || this.isBlank(this.contactInfo) || this.isBlank(this.location) ||
            this.isBlank(this.yearStr) || this.isBlank(this.monthStr) || this.isBlank(this.dayStr) ||
            this.isBlank(this.startHourStr) || this.isBlank(this.startMinuteStr) || this.isBlank(this.endHourStr) || this.isBlank(this.endMinuteStr)) {
            this.errorMsg = "请将名称、联系方式、工作地点及工作时间等必填项填写完整。"
            return
        }

        if (this.title.size > 40) {
            this.errorMsg = "岗位名称最多 40 个字符。"
            return
        }
        if (this.desc.size > 500) {
            this.errorMsg = "描述最多 500 个字符。"
            return
        }
        if (this.contactInfo.size > 40 || this.location.size > 60) {
            this.errorMsg = "联系方式/地点输入过长，请精简后重试。"
            return
        }
        if (this.contactInfo.indexOf(" ").isSome()) {
            this.errorMsg = "联系方式不能包含空格。"
            return
        }
        if (this.containsReservedDelimiter(this.title) || this.containsReservedDelimiter(this.desc) || this.containsReservedDelimiter(this.contactInfo) || this.containsReservedDelimiter(this.location)) {
            this.errorMsg = "输入不能包含 @@、||、;;，请修改后再发布。"
            return
        }

        var salary = 0
        var quota = 0
        try {
            salary = Int64.parse(this.salaryStr.trimAscii())
        } catch (e: Exception) {
            this.errorMsg = "薪酬必须是正整数。"
            return
        }
        if (salary <= 0) {
            this.errorMsg = "薪酬必须大于 0。"
            return
        }

        try {
            quota = Int64.parse(this.quotaStr.trimAscii())
        } catch (e: Exception) {
            this.errorMsg = "招募人数必须是正整数。"
            return
        }
        if (quota <= 0 || quota > 9999) {
            this.errorMsg = "招募人数范围应为 1~9999。"
            return
        }

        let yearOpt = this.parseIntField(this.yearStr)
        let monthOpt = this.parseIntField(this.monthStr)
        let dayOpt = this.parseIntField(this.dayStr)
        let startHourOpt = this.parseIntField(this.startHourStr)
        let startMinuteOpt = this.parseIntField(this.startMinuteStr)
        let endHourOpt = this.parseIntField(this.endHourStr)
        let endMinuteOpt = this.parseIntField(this.endMinuteStr)

        if (yearOpt.isNone() || monthOpt.isNone() || dayOpt.isNone() || startHourOpt.isNone() || startMinuteOpt.isNone() || endHourOpt.isNone() || endMinuteOpt.isNone()) {
            this.errorMsg = "工作时间请输入有效数字。"
            return
        }

        let year = yearOpt.getOrThrow()
        let month = monthOpt.getOrThrow()
        let day = dayOpt.getOrThrow()
        let startHour = startHourOpt.getOrThrow()
        let startMinute = startMinuteOpt.getOrThrow()
        let endHour = endHourOpt.getOrThrow()
        let endMinute = endMinuteOpt.getOrThrow()

        if (year < 2020 || year > 2100) {
            this.errorMsg = "年份范围建议为 2020~2100。"
            return
        }
        if (month < 1 || month > 12) {
            this.errorMsg = "月份应为 1~12。"
            return
        }
        if (day < 1 || day > 31) {
            this.errorMsg = "日期应为 1~31。"
            return
        }
        if (startHour < 0 || startHour > 23 || endHour < 0 || endHour > 23) {
            this.errorMsg = "小时应为 0~23。"
            return
        }
        if (startMinute < 0 || startMinute > 59 || endMinute < 0 || endMinute > 59) {
            this.errorMsg = "分钟应为 0~59。"
            return
        }

        let startTotalMinutes = startHour * 60 + startMinute
        let endTotalMinutes = endHour * 60 + endMinute
        if (endTotalMinutes <= startTotalMinutes) {
            this.errorMsg = "结束时间必须晚于开始时间。"
            return
        }

        let workingTimeText = year.toString() + "年" + this.twoDigits(month) + "月" + this.twoDigits(day) + "日 " +
            this.twoDigits(startHour) + ":" + this.twoDigits(startMinute) + "-" +
            this.twoDigits(endHour) + ":" + this.twoDigits(endMinute)

        this.errorMsg = ""
        this.onPublish(this.title.trimAscii(), salary, this.desc.trimAscii(), this.contactInfo.trimAscii(), this.location.trimAscii(), workingTimeText, quota)
    }

    func build() {
        Column() {
            Row() {
                Button("取消")
                    .backgroundColor(UI_COLOR_PRIMARY_SOFT)
                    .fontColor(UI_COLOR_TEXT_SECONDARY)
                    .borderRadius(UI_RADIUS_PILL)
                    .height(36)
                    .onClick({ => this.onCancel() })

                Blank()

                Button("发布")
                    .backgroundColor(UI_COLOR_PRIMARY)
                    .fontColor(Color(0xFFFFFF))
                    .borderRadius(UI_RADIUS_PILL)
                    .height(36)
                    .onClick({ => this.submitPublish() })
            }
            .width(100.percent)
            .margin(top: 10, bottom: 18)

            Scroll() {
                Column() {
                    Text("发布新兼职/需求")
                        .fontSize(26)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(UI_COLOR_TEXT_MAIN)
                        .width(100.percent)
                        .margin(bottom: 6)

                    Text("请完善岗位信息，发布后会展示在校园集市")
                        .fontSize(13)
                        .fontColor(UI_COLOR_TEXT_WEAK)
                        .width(100.percent)
                        .margin(bottom: 20)

                    Text("岗位名称")
                        .fontSize(14)
                        .fontColor(UI_COLOR_TEXT_SECONDARY)
                        .width(100.percent)
                        .margin(bottom: 6)
                    TextInput(placeholder: "", text: this.title)
                        .height(44)
                        .backgroundColor(UI_COLOR_CARD_BG)
                        .borderRadius(UI_RADIUS_INPUT)
                        .onChange({ val: String => this.title = val })
                        .margin(bottom: 14)

                    Text("薪酬（元）")
                        .fontSize(14)
                        .fontColor(UI_COLOR_TEXT_SECONDARY)
                        .width(100.percent)
                        .margin(bottom: 6)
                    TextInput(placeholder: "", text: this.salaryStr)
                        .height(44)
                        .backgroundColor(UI_COLOR_CARD_BG)
                        .borderRadius(UI_RADIUS_INPUT)
                        .onChange({ val: String => this.salaryStr = val })
                        .margin(bottom: 14)

                    Text("招募人数")
                        .fontSize(14)
                        .fontColor(UI_COLOR_TEXT_SECONDARY)
                        .width(100.percent)
                        .margin(bottom: 6)
                    TextInput(placeholder: "", text: this.quotaStr)
                        .height(44)
                        .backgroundColor(UI_COLOR_CARD_BG)
                        .borderRadius(UI_RADIUS_INPUT)
                        .onChange({ val: String => this.quotaStr = val })
                        .margin(bottom: 14)

                    Text("联系方式（必填）")
                        .fontSize(14)
                        .fontColor(UI_COLOR_TEXT_SECONDARY)
                        .width(100.percent)
                        .margin(bottom: 6)
                    TextInput(placeholder: "", text: this.contactInfo)
                        .height(44)
                        .backgroundColor(UI_COLOR_CARD_BG)
                        .borderRadius(UI_RADIUS_INPUT)
                        .onChange({ val: String => this.contactInfo = val })
                        .margin(bottom: 14)

                    Text("工作地点（必填）")
                        .fontSize(14)
                        .fontColor(UI_COLOR_TEXT_SECONDARY)
                        .width(100.percent)
                        .margin(bottom: 6)
                    TextInput(placeholder: "", text: this.location)
                        .height(44)
                        .backgroundColor(UI_COLOR_CARD_BG)
                        .borderRadius(UI_RADIUS_INPUT)
                        .onChange({ val: String => this.location = val })
                        .margin(bottom: 14)

                    Text("工作时间（必填）")
                        .fontSize(14)
                        .fontColor(UI_COLOR_TEXT_SECONDARY)
                        .width(100.percent)
                        .margin(bottom: 6)
                    Row() {
                        TextInput(placeholder: "年", text: this.yearStr)
                            .width(88)
                            .height(44)
                            .backgroundColor(UI_COLOR_CARD_BG)
                            .borderRadius(UI_RADIUS_INPUT)
                            .onChange({ val: String => this.yearStr = val })
                        Text("年")
                            .fontSize(13)
                            .fontColor(UI_COLOR_TEXT_WEAK)
                            .margin(left: 6, right: 10)

                        TextInput(placeholder: "月", text: this.monthStr)
                            .width(64)
                            .height(44)
                            .backgroundColor(UI_COLOR_CARD_BG)
                            .borderRadius(UI_RADIUS_INPUT)
                            .onChange({ val: String => this.monthStr = val })
                        Text("月")
                            .fontSize(13)
                            .fontColor(UI_COLOR_TEXT_WEAK)
                            .margin(left: 6, right: 10)

                        TextInput(placeholder: "日", text: this.dayStr)
                            .width(64)
                            .height(44)
                            .backgroundColor(UI_COLOR_CARD_BG)
                            .borderRadius(UI_RADIUS_INPUT)
                            .onChange({ val: String => this.dayStr = val })
                        Text("日")
                            .fontSize(13)
                            .fontColor(UI_COLOR_TEXT_WEAK)
                            .margin(left: 6)
                    }
                    .width(100.percent)
                    .margin(bottom: 10)

                    Row() {
                        Text("开始")
                            .fontSize(13)
                            .fontColor(UI_COLOR_TEXT_WEAK)
                            .width(38)
                        TextInput(placeholder: "时", text: this.startHourStr)
                            .width(82)
                            .height(44)
                            .backgroundColor(UI_COLOR_CARD_BG)
                            .borderRadius(UI_RADIUS_INPUT)
                            .onChange({ val: String => this.startHourStr = val })
                        Text(":")
                            .fontSize(14)
                            .fontColor(UI_COLOR_TEXT_WEAK)
                            .margin(left: 8, right: 8)
                        TextInput(placeholder: "分", text: this.startMinuteStr)
                            .width(82)
                            .height(44)
                            .backgroundColor(UI_COLOR_CARD_BG)
                            .borderRadius(UI_RADIUS_INPUT)
                            .onChange({ val: String => this.startMinuteStr = val })
                    }
                    .width(100.percent)
                    .margin(bottom: 6)

                    Text("到")
                        .fontSize(12)
                        .fontColor(UI_COLOR_TEXT_WEAK)
                        .width(100.percent)
                        .margin(bottom: 6)

                    Row() {
                        Text("结束")
                            .fontSize(13)
                            .fontColor(UI_COLOR_TEXT_WEAK)
                            .width(38)
                        TextInput(placeholder: "时", text: this.endHourStr)
                            .width(82)
                            .height(44)
                            .backgroundColor(UI_COLOR_CARD_BG)
                            .borderRadius(UI_RADIUS_INPUT)
                            .onChange({ val: String => this.endHourStr = val })
                        Text(":")
                            .fontSize(14)
                            .fontColor(UI_COLOR_TEXT_WEAK)
                            .margin(left: 8, right: 8)
                        TextInput(placeholder: "分", text: this.endMinuteStr)
                            .width(82)
                            .height(44)
                            .backgroundColor(UI_COLOR_CARD_BG)
                            .borderRadius(UI_RADIUS_INPUT)
                            .onChange({ val: String => this.endMinuteStr = val })
                    }
                    .width(100.percent)
                    .margin(bottom: 14)

                    Text("具体描述")
                        .fontSize(14)
                        .fontColor(UI_COLOR_TEXT_SECONDARY)
                        .width(100.percent)
                        .margin(bottom: 6)
                    TextArea(placeholder: "", text: this.desc)
                        .height(128)
                        .backgroundColor(UI_COLOR_CARD_BG)
                        .borderRadius(UI_RADIUS_INPUT)
                        .onChange({ val: String => this.desc = val })
                        .margin(bottom: 20)

                    if (this.errorMsg.size > 0) {
                        Text(this.errorMsg)
                            .fontColor(UI_COLOR_ERROR)
                            .fontSize(14)
                            .margin(bottom: 20)
                    }
                }
                .width(100.percent)
            }
            .width(100.percent)
            .layoutWeight(1)
        }
        .padding(top: 16, bottom: 10, left: 20, right: 20)
        .width(100.percent)
        .height(100.percent)
        .backgroundColor(UI_COLOR_SURFACE_SOFT)
    }
}
