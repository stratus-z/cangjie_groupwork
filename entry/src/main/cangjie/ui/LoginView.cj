/**
 * Created on 2026/5/2
 */
package ohos_app_cangjie_entry.ui

import ohos.base.*
import ohos.arkui.component.*
import ohos.arkui.state_management.*
import ohos.arkui.state_macro_manage.*
import ohos_app_cangjie_entry.service.JobService

@Component
public class LoginView {
    @State var username: String = ""
    @State var password: String = ""
    @State var isRegisterMode: Bool = false
    @State var message: String = ""
    @State var isError: Bool = false
    
    // 接受传入的服务和用来通知父组件重新渲染的回调
    var service: JobService
    var onLoginSuccess: () -> Unit

    func build() {
        Column() {
            Blank().height(6.percent)

            Stack() {
                Circle(width: Float64(72), height: Float64(72))
                    .fill(UI_COLOR_PRIMARY)
                Text("CJ")
                    .fontSize(24)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Color(0xFFFFFFFF))
            }
            .shadow(radius: Float64(16), color: Color(0x22306BFF))
            .margin(bottom: 16)

            Text(if (isRegisterMode) { "创建你的账号" } else { "欢迎回来" })
                .fontSize(30)
                .fontWeight(FontWeight.Bold)
                .fontColor(UI_COLOR_TEXT_MAIN)

            Text(if (isRegisterMode) { "注册后即可发布和报名兼职需求" } else { "登录后查看校园集市和个人中心" })
                .fontSize(13)
                .fontColor(UI_COLOR_TEXT_WEAK)
                .margin(top: 6, bottom: 20)

            Column() {
                CommonTextInput(
                    label: "用户名",
                    textValue: this.username,
                    placeholderText: "请输入用户名",
                    onTextChange: { val => this.username = val }
                )

                CommonTextInput(
                    label: "密码",
                    textValue: this.password,
                    placeholderText: "请输入密码",
                    isPassword: true,
                    onTextChange: { val => this.password = val }
                )

                StatusMessageView(message: this.message, isError: this.isError)

                Button(if (isRegisterMode) { "注册并继续" } else { "登录" })
                    .width(100.percent)
                    .height(46)
                    .backgroundColor(UI_COLOR_PRIMARY)
                    .fontColor(Color(0xFFFFFFFF))
                    .borderRadius(UI_RADIUS_PILL)
                    .fontWeight(FontWeight.Medium)
                    .onClick({ _: ClickEvent =>
                        if (username.size == 0 || password.size == 0) {
                            this.message = "用户名和密码不能为空"
                            this.isError = true
                            return
                        }
                        this.message = ""
                        if (isRegisterMode) {
                            service.registerUser(username, password, { success: Bool =>
                                if (success) {
                                    this.isRegisterMode = false
                                    this.isError = false
                                    this.message = "注册成功，请登录"
                                } else {
                                    this.isError = true
                                    this.message = service.getLastError()
                                }
                            })
                        } else {
                            service.login(username, password, { success: Bool =>
                                if (success) {
                                    this.isError = false
                                    this.message = ""
                                    this.onLoginSuccess()
                                } else {
                                    this.isError = true
                                    this.message = service.getLastError()
                                }
                            })
                        }
                    })

                Row() {
                    Text(if (isRegisterMode) { "已有账号？" } else { "没有账号？" })
                        .fontColor(UI_COLOR_TEXT_WEAK)
                        .fontSize(13)

                    Text(if (isRegisterMode) { "去登录" } else { "去注册" })
                        .fontColor(UI_COLOR_PRIMARY)
                        .fontSize(13)
                        .fontWeight(FontWeight.Medium)
                        .margin(left: 4)
                        .onClick({ _: ClickEvent =>
                            this.isRegisterMode = !this.isRegisterMode
                            this.message = ""
                        })
                }
                .width(100.percent)
                .justifyContent(FlexAlign.Center)
                .margin(top: 16)
            }
            .width(86.percent)
            .padding(top: 20, bottom: 20, left: 18, right: 18)
            .backgroundColor(UI_COLOR_CARD_BG)
            .borderRadius(UI_RADIUS_CARD)
            .shadow(radius: Float64(16), color: Color(0x12000000))

            Blank()
        }
        .width(100.percent)
        .height(100.percent)
        .backgroundColor(UI_COLOR_PAGE_BG)
    }
}
