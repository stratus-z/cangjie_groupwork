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
    @Watch[onGlobalRefreshChanged]
    @Prop var globalRefreshCounter: Int64
    var onLogout: () -> Unit // Logout callback

    // 新增状态以触发UI刷新
    @State var currentUserName: String = ""
    @State var currentUserIncome: Int64 = 0

    // 每次显示时刷新数据
    protected override func aboutToAppear() {
        this.refreshUser()
    }

    // 监听全局刷新信号，响应来自其他Tab页面的收入增长
    func onGlobalRefreshChanged(): Unit {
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

            // 退出登录按钮
            Button("切换账号 / 退出登录")
                .backgroundColor(Color(0xFF4500))
                .margin(top: 20)
                .width(85.percent)
                .height(40)
                .onClick({ event: ClickEvent =>
                    this.service.logout()
                    this.onLogout()
                })

            // 统计数据卡片
            Column() {
                Row() {
                    Text("赚取兼职总收入")
                        .fontSize(16)
                        .fontColor(Color(0x666666))
                    Blank()
                    Button("刷新")
                        .height(30)
                        .backgroundColor(Color(0x32CD32))
                        .onClick({ _ => this.refreshUser() })
                }
                .width(100.percent)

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