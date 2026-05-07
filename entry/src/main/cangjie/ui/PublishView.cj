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
    @State var workingTime: String = ""
    @State var quotaStr: String = ""
    @State var errorMsg: String = ""

    private func containsReservedDelimiter(value: String): Bool {
        return value.indexOf("@@").isSome() || value.indexOf("||").isSome() || value.indexOf(";;").isSome()
    }

    private func isBlank(value: String): Bool {
        return value.trimAscii().size == 0
    }

    protected override func aboutToAppear() {
        this.onAppearSheet()
    }

    private func submitPublish() {
        if (this.isBlank(this.title) || this.isBlank(this.contactInfo) || this.isBlank(this.location) || this.isBlank(this.workingTime)) {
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
        if (this.contactInfo.size > 40 || this.location.size > 60 || this.workingTime.size > 60) {
            this.errorMsg = "联系方式/地点/时间输入过长，请精简后重试。"
            return
        }
        if (this.contactInfo.indexOf(" ").isSome()) {
            this.errorMsg = "联系方式不能包含空格。"
            return
        }
        if (this.containsReservedDelimiter(this.title) || this.containsReservedDelimiter(this.desc) || this.containsReservedDelimiter(this.contactInfo) || this.containsReservedDelimiter(this.location) || this.containsReservedDelimiter(this.workingTime)) {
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

        this.errorMsg = ""
        this.onPublish(this.title.trimAscii(), salary, this.desc.trimAscii(), this.contactInfo.trimAscii(), this.location.trimAscii(), this.workingTime.trimAscii(), quota)
    }

    func build() {
        Column() {
            Row() {
                Button("取消")
                    .backgroundColor(Color.TRANSPARENT)
                    .fontColor(UI_COLOR_TEXT_SECONDARY)
                    .onClick({ => this.onCancel() })

                Blank()

                Button("发布")
                    .backgroundColor(UI_COLOR_PRIMARY)
                    .fontColor(Color(0xFFFFFF))
                    .onClick({ => this.submitPublish() })
            }
            .width(100.percent)
            .margin(top: 8, bottom: 18)

            Text("发布新兼职/需求")
                .fontSize(UI_FONT_SIZE_SUBTITLE)
                .fontWeight(FontWeight.Bold)
                .width(100.percent)
                .margin(bottom: 20)

            Text("岗位名称")
                .fontSize(14)
                .fontColor(UI_COLOR_TEXT_SECONDARY)
                .width(100.percent)
                .margin(bottom: 6)
            TextInput(placeholder: "", text: this.title)
                .onChange({ val: String => this.title = val })
                .margin(bottom: 15)

            Text("薪酬（元）")
                .fontSize(14)
                .fontColor(UI_COLOR_TEXT_SECONDARY)
                .width(100.percent)
                .margin(bottom: 6)
            TextInput(placeholder: "", text: this.salaryStr)
                .onChange({ val: String => this.salaryStr = val })
                .margin(bottom: 15)

            Text("招募人数")
                .fontSize(14)
                .fontColor(UI_COLOR_TEXT_SECONDARY)
                .width(100.percent)
                .margin(bottom: 6)
            TextInput(placeholder: "", text: this.quotaStr)
                .onChange({ val: String => this.quotaStr = val })
                .margin(bottom: 15)

            Text("联系方式（必填）")
                .fontSize(14)
                .fontColor(UI_COLOR_TEXT_SECONDARY)
                .width(100.percent)
                .margin(bottom: 6)
            TextInput(placeholder: "", text: this.contactInfo)
                .onChange({ val: String => this.contactInfo = val })
                .margin(bottom: 15)

            Text("工作地点（必填）")
                .fontSize(14)
                .fontColor(UI_COLOR_TEXT_SECONDARY)
                .width(100.percent)
                .margin(bottom: 6)
            TextInput(placeholder: "", text: this.location)
                .onChange({ val: String => this.location = val })
                .margin(bottom: 15)

            Text("工作时间（必填）")
                .fontSize(14)
                .fontColor(UI_COLOR_TEXT_SECONDARY)
                .width(100.percent)
                .margin(bottom: 6)
            TextInput(placeholder: "", text: this.workingTime)
                .onChange({ val: String => this.workingTime = val })
                .margin(bottom: 15)

            Text("具体描述")
                .fontSize(14)
                .fontColor(UI_COLOR_TEXT_SECONDARY)
                .width(100.percent)
                .margin(bottom: 6)
            TextArea(placeholder: "", text: this.desc)
                .height(100)
                .onChange({ val: String => this.desc = val })
                .margin(bottom: 20)

            if (this.errorMsg.size > 0) {
                Text(this.errorMsg)
                    .fontColor(UI_COLOR_ERROR)
                    .fontSize(14)
                    .margin(bottom: 15)
            }
        }
        .padding(20)
        .width(100.percent)
        .height(100.percent)
        .backgroundColor(UI_COLOR_PAGE_BG)
    }
}
