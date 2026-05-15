package ohos_app_cangjie_entry.ui
import ohos.base.*
import ohos.arkui.component.*
import ohos.arkui.state_management.*
import ohos.arkui.state_macro_manage.*
import std.collection.ArrayList
import ohos_app_cangjie_entry.models.*
import ohos_app_cangjie_entry.service.JobService
@Component
public class ProfileView {
	var service: JobService
	@Prop var globalRefreshCounter: Int64
	var onLogout: () -> Unit
	@State var currentUserName: String = ""
	@State var currentUserIncome: Int64 = 0
	@State var publishedJobCount: Int64 = 0
	@State var appliedJobCount: Int64 = 0
	protected override func aboutToAppear(): Unit {
		this.refreshUser()
	}
	func onGlobalRefreshChanged(): Unit {
		this.refreshUser()
	}
	private func refreshUser() {
		let currentUser = this.service.getCurrentUser()
		if (currentUser.isNone()) {
			this.currentUserName = ""
			this.currentUserIncome = 0
			this.publishedJobCount = 0
			this.appliedJobCount = 0
			return
		}
		let user = currentUser.getOrThrow()
		this.currentUserName = user.name
		this.currentUserIncome = user.totalIncome
		this.service.refreshCurrentUser({ ok =>
			match (this.service.getCurrentUser()) {
				case Some(freshUser) => this.currentUserIncome = freshUser.totalIncome
				case None => ()
			}
		})
		this.service.getAllJobs({ list: ArrayList<Job> =>
			var published = 0
			var applied = 0
			for (job in list) {
				if (isPublisher(job, this.currentUserName)) {
					published++
				}
				match (findApplication(job, this.currentUserName)) {
					case Some(app) =>
						applied++
					case None => ()
				}
			}
			this.publishedJobCount = published
			this.appliedJobCount = applied
		})
	}
	func build() {
		Scroll() {
				Column() {
					Column() {
						Row() {
							Stack() {
								Circle(width: Float64(72), height: Float64(72)).fill(UI_COLOR_PRIMARY)
								UiText(text: "校", size: 24, bold: true, color: Color(0xFFFFFFFF))
							}.margin(right: 14)
							Column() {
								UiText(text: this.currentUserName, size: 24, bold: true, color: Color(0xFFFFFFFF))
								UiText(text: "星河大学", size: UI_FONT_SIZE_HINT, color: Color(0xDFFFFFFF), top: 5)
							}.alignItems(HorizontalAlign.Start)
							Blank()
						}.width(100.percent)
						Row() {
							UiText(text: "累计收益 ￥" + this.currentUserIncome.toString(), size: UI_FONT_SIZE_BODY, bold: true, color: Color(0xFFFFFFFF))
							Blank()
						}.width(100.percent).margin(top: 18)
					}.padding(22).width(92.percent).backgroundColor(UI_COLOR_PRIMARY).borderRadius(24).shadow(radius: Float64(18), color: Color(0x242F6BFF)).margin(top: 24, bottom: 16)
					ProfileMetricRow(label: "我的发布", value: this.publishedJobCount.toString(), accent: UI_COLOR_PRIMARY)
					ProfileMetricRow(label: "我的报名", value: this.appliedJobCount.toString(), accent: UI_COLOR_ACCENT)
					AppButton(text: "退出登录", bg: UI_COLOR_DANGER_SOFT, fg: UI_COLOR_DANGER, heightValue: 44, radius: UI_RADIUS_BUTTON, percentWidth: 92, marginTop: 6, marginBottom: 110, onClick: { =>
							this.service.logout()
							this.onLogout()
						})
				}.width(100.percent).alignItems(HorizontalAlign.Center)
			}.width(100.percent).height(100.percent).backgroundColor(UI_COLOR_PAGE_BG)
	}
}
@Component
class ProfileMetricRow {
	var label: String
	var value: String
	var accent: Color
	func build() { Row() { UiText(text: this.label, size: UI_FONT_SIZE_BODY, bold: true); Blank(); UiText(text: this.value, size: 22, bold: true, color: this.accent) }.width(92.percent).padding(top: 16, bottom: 16, left: 18, right: 18).backgroundColor(UI_COLOR_CARD_BG).borderRadius(UI_RADIUS_CARD_SMALL).shadow(radius: Float64(8), color: Color(0x0B000000)).margin(bottom: 10) }
}
