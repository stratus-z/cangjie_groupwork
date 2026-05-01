/**
 * Created on 2026/5/1
 */
package ohos_app_cangjie_entry.ui

import ohos.base.*
import ohos.component.*
import ohos.state_manage.*
import ohos.state_macro_manage.*
import ohos_app_cangjie_entry.service.JobService

@Component
public class ProfileView {
    var service: JobService

    // 新增状态以触发UI刷新
    @State var currentUserName: String = ""
    @State var currentUserIncome: Int64 = 0
    @State var inputName: String = ""

    // 每次显示时刷新数据
    protected override func aboutToAppear() {
        this.refreshUser()
    }

    private func refreshUser() {
        let user = service.getUserInfo()
        this.currentUserName = user.name
        this.currentUserIncome = user.totalIncome
    }

    func build() {
        Column() {
            // 头像区域
            Circle(width: 80, height: 80)
                .fill(Color(0x1E90FF))
                .margin(top: 40, bottom: 20)

            Text(this.currentUserName)
                .fontSize(22)
                .fontWeight(FontWeight.Bold)

            // 注册和切换账号区域
            Row() {
                TextInput(text: this.inputName, placeholder: "输入用户名快速切换/注册")
                    .onChange({ value => this.inputName = value })
                    .width(60.percent)
                    .height(40)
                    .margin(right: 10)
                
                Button("切换")
                    .onClick({ _ => 
                        if (this.inputName != "") {
                            this.service.switchUser(this.inputName)
                            this.refreshUser()
                            // 重置输入框
                            this.inputName = ""
                        }
                    })
                    .width(25.percent)
                    .height(40)
            }
            .margin(top: 20)
            .width(85.percent)

            // 统计数据卡片
            Column() {
                Text("赚取兼职总收入")
                    .fontSize(16)
                    .fontColor(Color(0x666666))

                Text("￥${this.currentUserIncome}")
                    .fontSize(36)
                    .fontColor(Color(0xFF4500))
                    .fontWeight(FontWeight.Bold)
                    .margin(top: 10)
            }
            .padding(30)
            .margin(top: 40)
            .width(85.percent)
            .backgroundColor(Color(0xFFFFFF))
            .borderRadius(15)
            // 添加卡片阴影增强美观度
            .shadow(radius: 10, color: Color(0xDDDDDD))

            Blank()
        }
        .width(100.percent)
        .height(100.percent)
        .backgroundColor(Color(0xF5F5F5))
    }
}