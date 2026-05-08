/**
 * Created on 2026/5/2
 */
package ohos_app_cangjie_entry.ui

import ohos.base.*
import ohos.component.*
import ohos.state_manage.*
import ohos.state_macro_manage.*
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
                Circle(width: 72, height: 72)
                    .fill(UI_COLOR_PRIMARY)
                Text("CJ")
                    .fontSize(24)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Color(0xFFFFFFFF))
            }
            .shadow(radius: 16, color: Color(0x22306BFF))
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
                Text("用户名")
                    .fontSize(14)
                    .fontColor(UI_COLOR_TEXT_SECONDARY)
                    .width(100.percent)
                    .margin(bottom: 6)

                TextInput(placeholder: "请输入用户名", text: username)
                    .onChange({ value: String => this.username = value })
                    .width(100.percent)
                    .height(46)
                    .backgroundColor(UI_COLOR_SURFACE_SOFT)
                    .borderRadius(UI_RADIUS_INPUT)
                    .margin(bottom: 14)

                Text("密码")
                    .fontSize(14)
                    .fontColor(UI_COLOR_TEXT_SECONDARY)
                    .width(100.percent)
                    .margin(bottom: 6)

                TextInput(placeholder: "请输入密码", text: password)
                    .onChange({ value: String => this.password = value })
                    .setType(InputType.Password)
                    .width(100.percent)
                    .height(46)
                    .backgroundColor(UI_COLOR_SURFACE_SOFT)
                    .borderRadius(UI_RADIUS_INPUT)
                    .margin(bottom: 16)

                if (this.message.size > 0) {
                    Row() {
                        Text(this.message)
                            .fontSize(UI_FONT_SIZE_HINT)
                            .fontColor(if (this.isError) { UI_COLOR_ERROR } else { UI_COLOR_SUCCESS })
                    }
                    .width(100.percent)
                    .padding(top: 8, bottom: 8, left: 10, right: 10)
                    .backgroundColor(if (this.isError) { Color(0xFFFFEEF1) } else { UI_COLOR_APPROVED_BG })
                    .borderRadius(UI_RADIUS_INPUT)
                    .margin(bottom: 14)
                }

                Button(if (isRegisterMode) { "注册并继续" } else { "登录" })
                    .width(100.percent)
                    .height(46)
                    .backgroundColor(UI_COLOR_PRIMARY)
                    .fontColor(Color(0xFFFFFFFF))
                    .borderRadius(UI_RADIUS_PILL)
                    .fontWeight(FontWeight.Medium)
                    .onClick({ event: ClickEvent =>
                        if (username.size == 0 || password.size == 0) {
                            this.message = "用户名和密码不能为空"
                            this.isError = true
                            return
                        }
                        this.message = ""
                        if (isRegisterMode) {
                            service.registerUser(username, password, { success =>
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
                            service.login(username, password, { success =>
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
                        .onClick({ event: ClickEvent =>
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
            .shadow(radius: 16, color: Color(0x12000000))

            Blank()
        }
        .width(100.percent)
        .height(100.percent)
        .backgroundColor(UI_COLOR_PAGE_BG)
    }
}
