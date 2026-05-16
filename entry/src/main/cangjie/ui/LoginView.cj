package ohos_app_cangjie_entry.ui
import ohos.base.*
import ohos.arkui.component.*
import ohos.arkui.component.common.ClickEvent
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
	@State var messageOpacity: Float64 = Float64(1)
	private var messageController: TimedMessageController = TimedMessageController()
	var service: JobService
	var onLoginSuccess: () -> Unit
	private func applyMessageState(text: String, error: Bool, opacityValue: Float64): Unit {
		this.message = text; this.isError = error; this.messageOpacity = opacityValue
	}
	private func showError(text: String): Unit {
		this.messageController.showError(text, { t: String, e: Bool, o: Float64 => this.applyMessageState(t, e, o) })
	}
	private func resetMessage(): Unit {
		this.messageController.reset({ t: String, e: Bool, o: Float64 => this.applyMessageState(t, e, o) })
	}
	private func validateAndSubmit(): Unit {
		if (this.username.trimAscii().size == 0 || this.password.trimAscii().size == 0) {
			this.showError("用户名和密码不能为空"); return
		}
		this.resetMessage()
		if (this.isRegisterMode) {
			this.service.registerUser(this.username.trimAscii(), this.password, { success: Bool =>
				if (success) { this.isRegisterMode = false; this.resetMessage() }
				else { this.showError(this.service.getLastError()) }
			})
		} else {
			this.service.login(this.username.trimAscii(), this.password, { success: Bool =>
				if (success) { this.resetMessage(); this.onLoginSuccess() }
				else { this.showError(this.service.getLastError()) }
			})
		}
	}
	func build() {
		Stack(alignContent: Alignment.Center) {
			Column() {
			Blank().height(6.percent)
			Column() {
				Stack() {
					Circle(width: Float64(74), height: Float64(74)).fill(UI_COLOR_PRIMARY)
					UiText(text: "集", size: 26, bold: true, color: UI_COLOR_WHITE)
				}.shadow(radius: Float64(16), color: Color(0x22306BFF)).margin(bottom: 16)
				UiText(text: "校园集市", size: 32, bold: true)
				UiText(text: if (isRegisterMode) { "创建账号后即可发布和报名校园任务" } else { "登录后发现靠谱任务，管理你的报名和收益" },
					size: UI_FONT_SIZE_HINT, color: UI_COLOR_TEXT_WEAK, top: 6, bottom: 22)
			}.width(100.percent)
			Column() {
				UiText(text: if (isRegisterMode) { "创建账号" } else { "欢迎回来" },
					size: UI_FONT_SIZE_TITLE, bold: true, bottom: 16)
				CommonTextInput(
					label: "用户名", textValue: this.username, placeholderText: "请输入用户名",
					onTextChange: { val => this.username = val }
				)
				CommonTextInput(
					label: "密码", textValue: this.password, placeholderText: "请输入密码", isPassword: true,
					onTextChange: { val => this.password = val }
				)
				Button(if (this.isRegisterMode) { "注册并继续" } else { "登录" }).height(46).width(100.percent)
					.borderRadius(UI_RADIUS_BUTTON).backgroundColor(UI_COLOR_PRIMARY).fontColor(UI_COLOR_WHITE)
					.onClick({ _: ClickEvent => this.validateAndSubmit() })
				Row() {
					UiText(text: if (isRegisterMode) { "已有账号？" } else { "还没有账号？" }, color: UI_COLOR_TEXT_WEAK,
						size: UI_FONT_SIZE_HINT)
					Text(if (isRegisterMode) { "去登录" } else { "去注册" }).fontColor(UI_COLOR_PRIMARY)
					.fontSize(UI_FONT_SIZE_HINT).fontWeight(FontWeight.Medium).margin(left: 4).onClick({ _: ClickEvent =>
							this.isRegisterMode = !this.isRegisterMode
							this.resetMessage()
						})
				}.width(100.percent).justifyContent(FlexAlign.Center).margin(top: 16)
				StatusMessageView(message: this.message, isError: this.isError, opacityValue: this.messageOpacity)
			}.width(86.percent).padding(top: 22, bottom: 22, left: UI_PADDING_CARD, right: UI_PADDING_CARD)
			.backgroundColor(UI_COLOR_CARD_BG).borderRadius(UI_RADIUS_CARD)
			.shadow(radius: Float64(16), color: Color(0x12000000))
			Blank()
			}.width(100.percent).height(100.percent).backgroundColor(UI_COLOR_PAGE_BG)
		}.width(100.percent).height(100.percent)
	}
}
