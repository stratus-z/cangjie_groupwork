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

    var service: JobService
    var onLoginSuccess: () -> Unit

    func build() {
        Column() {
            Blank().height(6.percent)

            Column() {
                Stack() {
                    Circle(width: Float64(74), height: Float64(74))
                        .fill(UI_COLOR_PRIMARY)
                    Text("集")
                        .fontSize(26)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(Color(0xFFFFFFFF))
                }
                .shadow(radius: Float64(16), color: Color(0x22306BFF))
                .margin(bottom: 16)

                Text("校园集市")
                    .fontSize(32)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(UI_COLOR_TEXT_MAIN)
                Text(if (isRegisterMode) { "创建账号后即可发布和报名校园任务" } else { "登录后发现靠谱任务，管理你的报名和收益" })
                    .fontSize(UI_FONT_SIZE_HINT)
                    .fontColor(UI_COLOR_TEXT_WEAK)
                    .margin(top: 6, bottom: 22)
            }
            .width(100.percent)

            Column() {
                Text(if (isRegisterMode) { "创建账号" } else { "欢迎回来" })
                    .fontSize(UI_FONT_SIZE_TITLE)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(UI_COLOR_TEXT_MAIN)
                    .width(100.percent)
                    .margin(bottom: 16)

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
                    .borderRadius(UI_RADIUS_BUTTON)
                    .fontWeight(FontWeight.Medium)
                    .onClick({ _: ClickEvent =>
                        if (this.username.trimAscii().size == 0 || this.password.trimAscii().size == 0) {
                            this.message = "用户名和密码不能为空"
                            this.isError = true
                            return
                        }
                        this.message = ""
                        if (this.isRegisterMode) {
                            this.service.registerUser(this.username.trimAscii(), this.password, { success: Bool =>
                                if (success) {
                                    this.isRegisterMode = false
                                    this.isError = false
                                    this.message = "注册成功，请登录"
                                } else {
                                    this.isError = true
                                    this.message = this.service.getLastError()
                                }
                            })
                        } else {
                            this.service.login(this.username.trimAscii(), this.password, { success: Bool =>
                                if (success) {
                                    this.isError = false
                                    this.message = ""
                                    this.onLoginSuccess()
                                } else {
                                    this.isError = true
                                    this.message = this.service.getLastError()
                                }
                            })
                        }
                    })

                Row() {
                    Text(if (isRegisterMode) { "已有账号？" } else { "还没有账号？" })
                        .fontColor(UI_COLOR_TEXT_WEAK)
                        .fontSize(UI_FONT_SIZE_HINT)
                    Text(if (isRegisterMode) { "去登录" } else { "去注册" })
                        .fontColor(UI_COLOR_PRIMARY)
                        .fontSize(UI_FONT_SIZE_HINT)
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
            .padding(top: 22, bottom: 22, left: 18, right: 18)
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
