package ohos_app_cangjie_entry.ui

import ohos.base.*
import ohos.component.*
import ohos.state_manage.*
import ohos.state_macro_manage.*
import std.convert.*

@Component
public class PublishView {
    let onPublish: (String, Int64, String, Int64) -> Unit
    let onCancel: () -> Unit

    @State var title: String = ""
    @State var salaryStr: String = ""
    @State var desc: String = ""
    @State var quotaStr: String = ""

    func build() {
        Column() {
            Text("发布新兼职/需求")
                .fontSize(22)
                .fontWeight(FontWeight.Bold)
                .margin(top: 20, bottom: 20)

            TextInput(placeholder: "岗位名称 (如：代拿快递)", text: this.title)
                .onChange({ val: String => this.title = val })
                .margin(bottom: 15)

            TextInput(placeholder: "薪酬 (元)", text: this.salaryStr)
                .onChange({ val: String => this.salaryStr = val })
                .margin(bottom: 15)

            TextInput(placeholder: "招募人数", text: this.quotaStr)
                .onChange({ val: String => this.quotaStr = val })
                .margin(bottom: 15)

            TextArea(placeholder: "具体描述要求...", text: this.desc)
                .height(100)
                .onChange({ val: String => this.desc = val })
                .margin(bottom: 20)

            Row() {
                Button("取消")
                    .backgroundColor(Color(0xAAAAAA))
                    .margin(right: 15)
                    .onClick({ => this.onCancel() })

                Button("确定发布")
                    .backgroundColor(Color(0x1E90FF))
                    .onClick({ => 
                        // 简单转换，如果为空则默认为0或1
                        var salary = 0
                        var quota = 1
                        try {
                            salary = Int64.parse(this.salaryStr)
                        } catch (e: Exception) {
                            salary = 0
                        }
                        try {
                            quota = Int64.parse(this.quotaStr)
                        } catch (e: Exception) {
                            quota = 1
                        }
                        
                        this.onPublish(this.title, salary, this.desc, quota)
                    })
            }
        }
        .padding(20)
        .width(100.percent)
        .height(100.percent)
        .backgroundColor(Color(0xFFFFFF))
    }
}