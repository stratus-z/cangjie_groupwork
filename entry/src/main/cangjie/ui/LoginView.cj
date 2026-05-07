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
        Column(10) {
            Text(if (isRegisterMode) { "注册账号" } else { "用户登录" })
                .fontSize(UI_FONT_SIZE_TITLE)
                .margin(top: 50, bottom: 20)

            TextInput(placeholder: "请输入用户名", text: username)
                .onChange({ value: String => this.username = value })
                .width(300)

            TextInput(placeholder: "请输入密码", text: password)
                .onChange({ value: String => this.password = value })
                .setType(InputType.Password)
                .width(300)

            if (this.message.size > 0) {
                Text(this.message)
                    .fontSize(UI_FONT_SIZE_HINT)
                    .fontColor(if (this.isError) { UI_COLOR_ERROR } else { UI_COLOR_SUCCESS })
                    .width(300)
            }

            Button(if (isRegisterMode) { "注册" } else { "登录" })
                .width(300)
                .onClick({ event: ClickEvent =>
                    if (username.size == 0 || password.size == 0) {
                        this.message = "用户名和密码不能为空"
                        this.isError = true
                        return // 校验空值
                    }
                    this.message = ""
                    if (isRegisterMode) {
                        // 🌟 修改点 1：注册改为异步回调
                        service.registerUser(username, password, { success =>
                            if (success) {
                                // 注册成功后，自动切回登录模式
                                this.isRegisterMode = false
                                this.isError = false
                                this.message = "注册成功，请登录"
                            } else {
                                this.isError = true
                                this.message = service.getLastError()
                            }
                        })
                    } else {
                        // 🌟 修改点 2：登录改为异步回调
                        service.login(username, password, { success =>
                            if (success) {
                                // 登录成功，调用父组件传进来的闭包函数，触发页面跳转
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

            Text(if (isRegisterMode) { "已有账号？去登录" } else { "没有账号？去注册" })
                .fontColor(UI_COLOR_PRIMARY)
                .margin(top: 20)
                .onClick({ event: ClickEvent =>
                    this.isRegisterMode = !this.isRegisterMode
                    this.message = ""
                })
        }
        .width(100.percent)
        .height(100.percent)
    }
}
