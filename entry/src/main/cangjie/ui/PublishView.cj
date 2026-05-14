package ohos_app_cangjie_entry.ui

import ohos.base.*
import ohos.arkui.component.*
import ohos.arkui.state_management.*
import ohos.arkui.state_macro_manage.*
import std.convert.*
import std.sync.*
import std.time.*
import ohos_app_cangjie_entry.models.*

@Component
public class PublishView {
    let onPublish: (String, String, Int64, String, String, String, String, String, Int64, String) -> Unit
    let onCancel: () -> Unit

    @State var title: String = ""
    @State var taskType: String = TaskType.partTime
    @State var salaryStr: String = ""
    @State var desc: String = ""
    @State var contactInfo: String = ""
    @State var location: String = ""
    @State var deadline: String = ""
    @State var workingTime: String = ""
    @State var quotaStr: String = ""
    @State var remark: String = ""
    @State var errorMsg: String = ""
    @State var successMsg: String = ""
    @State var submitting: Bool = false
    @State var enterOffset: Int64 = 0
    @State var enterOpacity: Float64 = 1.0

    protected override func aboutToAppear(): Unit {
        ()
    }

    private func isBlank(value: String): Bool {
        return value.trimAscii().size == 0
    }

    private func containsReservedDelimiter(value: String): Bool {
        return value.indexOf("@@").isSome() || value.indexOf("||").isSome() || value.indexOf(";;").isSome()
    }

    private func selectType(value: String): Unit {
        this.taskType = value
    }

    private func validateAndSubmit(): Unit {
        if (this.submitting) {
            return
        }
        this.successMsg = ""
        if (this.isBlank(this.title) || this.isBlank(this.salaryStr) || this.isBlank(this.contactInfo) ||
            this.isBlank(this.location) || this.isBlank(this.deadline) || this.isBlank(this.quotaStr)) {
            this.errorMsg = "请完善标题、酬金、地点、截止时间、人数和联系方式。"
            return
        }
        if (this.title.size > 40 || this.location.size > 60 || this.contactInfo.size > 40) {
            this.errorMsg = "标题、地点或联系方式过长，请精简后发布。"
            return
        }
        if (this.desc.size > 500 || this.remark.size > 160) {
            this.errorMsg = "描述或备注过长，请保留关键信息。"
            return
        }
        if (this.contactInfo.indexOf(" ").isSome()) {
            this.errorMsg = "联系方式不能包含空格。"
            return
        }
        if (this.containsReservedDelimiter(this.title) || this.containsReservedDelimiter(this.desc) ||
            this.containsReservedDelimiter(this.contactInfo) || this.containsReservedDelimiter(this.location)) {
            this.errorMsg = "输入不能包含 @@、||、;; 等保留分隔符。"
            return
        }

        var salary: Int64 = 0
        var quota: Int64 = 0
        try {
            salary = Int64.parse(this.salaryStr.trimAscii())
        } catch (e: Exception) {
            this.errorMsg = "酬金必须是正整数。"
            return
        }
        try {
            quota = Int64.parse(this.quotaStr.trimAscii())
        } catch (e: Exception) {
            this.errorMsg = "人数需求必须是正整数。"
            return
        }
        if (salary <= 0 || salary > 100000) {
            this.errorMsg = "酬金范围建议为 1~100000 元。"
            return
        }
        if (quota <= 0 || quota > 9999) {
            this.errorMsg = "人数需求范围应为 1~9999。"
            return
        }

        this.errorMsg = ""
        this.submitting = true
        let timeText = if (this.workingTime.trimAscii().size > 0) { this.workingTime.trimAscii() } else { this.deadline.trimAscii() }
        this.onPublish(
            this.title.trimAscii(),
            this.taskType,
            salary,
            this.desc.trimAscii(),
            this.contactInfo.trimAscii(),
            this.location.trimAscii(),
            timeText,
            this.deadline.trimAscii(),
            quota,
            this.remark.trimAscii()
        )
    }

    func build() {
        Column() {
            Row() {
                Button("取消")
                    .height(36)
                    .backgroundColor(UI_COLOR_PRIMARY_SOFT)
                    .fontColor(UI_COLOR_TEXT_SECONDARY)
                    .borderRadius(UI_RADIUS_PILL)
                    .onClick({ _: ClickEvent => this.onCancel() })
                Blank()
                Button(if (this.submitting) { "发布中" } else { "发布" })
                    .height(36)
                    .backgroundColor(if (this.submitting) { UI_COLOR_MUTED_BUTTON } else { UI_COLOR_PRIMARY })
                    .fontColor(Color(0xFFFFFFFF))
                    .borderRadius(UI_RADIUS_PILL)
                    .enabled(!this.submitting)
                    .onClick({ _: ClickEvent => this.validateAndSubmit() })
            }
            .width(100.percent)
            .margin(top: 10, bottom: 18)

            Scroll() {
                Column() {
                    Text("发布校园任务")
                        .fontSize(UI_FONT_SIZE_HERO)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(UI_COLOR_TEXT_MAIN)
                        .width(100.percent)
                    Text("用清晰的信息提高报名质量，发布后可在我的发布中管理审核。")
                        .fontSize(UI_FONT_SIZE_HINT)
                        .fontColor(UI_COLOR_TEXT_WEAK)
                        .margin(top: 6, bottom: 18)
                        .width(100.percent)

                    Column() {
                        Text("基础信息")
                            .fontSize(UI_FONT_SIZE_SECTION)
                            .fontWeight(FontWeight.Bold)
                            .fontColor(UI_COLOR_TEXT_MAIN)
                            .width(100.percent)
                            .margin(bottom: 14)
                        CommonTextInput(label: "任务标题 *", textValue: this.title, placeholderText: "例如：周五活动签到协助", onTextChange: { value => this.title = value })
                        Text("任务类型 *")
                            .fontSize(UI_FONT_SIZE_HINT)
                            .fontColor(UI_COLOR_TEXT_SECONDARY)
                            .width(100.percent)
                            .margin(bottom: 8)
                        Row() {
                            FilterChip(label: "兼职", value: TaskType.partTime, selectedType: this.taskType, onTypeChange: { value => this.selectType(value) })
                            FilterChip(label: "跑腿", value: TaskType.errand, selectedType: this.taskType, onTypeChange: { value => this.selectType(value) })
                            FilterChip(label: "辅导", value: TaskType.tutor, selectedType: this.taskType, onTypeChange: { value => this.selectType(value) })
                        }
                        .width(100.percent)
                        .margin(bottom: 10)
                        Row() {
                            FilterChip(label: "活动", value: TaskType.activity, selectedType: this.taskType, onTypeChange: { value => this.selectType(value) })
                            FilterChip(label: "二手", value: TaskType.secondHand, selectedType: this.taskType, onTypeChange: { value => this.selectType(value) })
                            FilterChip(label: "其他", value: TaskType.other, selectedType: this.taskType, onTypeChange: { value => this.selectType(value) })
                        }
                        .width(100.percent)
                    }
                    .alignItems(HorizontalAlign.Start)
                    .padding(18)
                    .backgroundColor(UI_COLOR_CARD_BG)
                    .borderRadius(UI_RADIUS_CARD)
                    .width(100.percent)

                    Column() {
                        Text("酬金与安排")
                            .fontSize(UI_FONT_SIZE_SECTION)
                            .fontWeight(FontWeight.Bold)
                            .fontColor(UI_COLOR_TEXT_MAIN)
                            .width(100.percent)
                            .margin(bottom: 14)
                        CommonTextInput(label: "酬金（元）*", textValue: this.salaryStr, placeholderText: "例如：80", onTextChange: { value => this.salaryStr = value })
                        CommonTextInput(label: "人数需求 *", textValue: this.quotaStr, placeholderText: "例如：3", onTextChange: { value => this.quotaStr = value })
                        CommonTextInput(label: "地点 *", textValue: this.location, placeholderText: "例如：图书馆一层", onTextChange: { value => this.location = value })
                        CommonTextInput(label: "截止时间 *", textValue: this.deadline, placeholderText: "例如：5月20日 18:00", onTextChange: { value => this.deadline = value })
                        CommonTextInput(label: "任务时间", textValue: this.workingTime, placeholderText: "例如：5月21日 14:00-17:00", onTextChange: { value => this.workingTime = value })
                    }
                    .alignItems(HorizontalAlign.Start)
                    .padding(18)
                    .backgroundColor(UI_COLOR_CARD_BG)
                    .borderRadius(UI_RADIUS_CARD)
                    .width(100.percent)
                    .margin(top: 14)

                    Column() {
                        Text("详情与联系")
                            .fontSize(UI_FONT_SIZE_SECTION)
                            .fontWeight(FontWeight.Bold)
                            .fontColor(UI_COLOR_TEXT_MAIN)
                            .width(100.percent)
                            .margin(bottom: 14)
                        CommonTextInput(label: "联系方式 *", textValue: this.contactInfo, placeholderText: "微信 / 手机号 / 邮箱", onTextChange: { value => this.contactInfo = value })
                        Text("任务描述")
                            .fontSize(UI_FONT_SIZE_HINT)
                            .fontColor(UI_COLOR_TEXT_SECONDARY)
                            .width(100.percent)
                            .margin(bottom: 6)
                        TextArea(placeholder: "说明具体工作内容、报名条件和注意事项", text: this.desc)
                            .height(122)
                            .backgroundColor(UI_COLOR_SURFACE_SOFT)
                            .borderRadius(UI_RADIUS_INPUT)
                            .onChange({ value: String => this.desc = value })
                            .margin(bottom: 14)
                        Text("备注")
                            .fontSize(UI_FONT_SIZE_HINT)
                            .fontColor(UI_COLOR_TEXT_SECONDARY)
                            .width(100.percent)
                            .margin(bottom: 6)
                        TextArea(placeholder: "可选：如自备物品、集合方式等", text: this.remark)
                            .height(76)
                            .backgroundColor(UI_COLOR_SURFACE_SOFT)
                            .borderRadius(UI_RADIUS_INPUT)
                            .onChange({ value: String => this.remark = value })
                    }
                    .alignItems(HorizontalAlign.Start)
                    .padding(18)
                    .backgroundColor(UI_COLOR_CARD_BG)
                    .borderRadius(UI_RADIUS_CARD)
                    .width(100.percent)
                    .margin(top: 14)

                    Column() {
                        StatusMessageView(message: if (this.errorMsg.size > 0) { this.errorMsg } else { this.successMsg }, isError: this.errorMsg.size > 0)
                    }
                        .margin(top: 14)

                    Row() {}
                        .height(100)
                }
                .width(92.percent)
                .alignItems(HorizontalAlign.Start)
            }
            .layoutWeight(1)
            .width(100.percent)
        }
        .padding(top: 16, bottom: 10, left: 0, right: 0)
        .width(100.percent)
        .height(100.percent)
        .backgroundColor(UI_COLOR_PAGE_BG)
        .opacity(this.enterOpacity)
        .translate(y: Float64(this.enterOffset))
    }
}
