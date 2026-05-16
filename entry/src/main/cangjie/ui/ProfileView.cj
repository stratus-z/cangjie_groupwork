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
	@State var currentUserIncomeText: String = "0"
	@State var incomeRenderKey: String = "income-0"
	@State var publishedJobCount: Int64 = 0
	@State var appliedJobCount: Int64 = 0
	@State var refreshTick: Int64 = 0
	protected override func aboutToAppear(): Unit { this.refreshUser() }
	func onGlobalRefreshChanged(): Unit { this.refreshUser() }
	private func resetEmptyState(): Unit {
		this.currentUserName = ""; this.currentUserIncomeText = "0"; this.incomeRenderKey = "income-empty"
		this.publishedJobCount = 0; this.appliedJobCount = 0; this.refreshTick++
	}
	private func refreshUser() {
		let currentUser = this.service.getCurrentUser()
		if (currentUser.isNone()) { this.resetEmptyState(); return }
		let user = currentUser.getOrThrow()
		let userName = user.name
		this.currentUserName = userName
		this.currentUserIncomeText = user.totalIncome.toString()
		this.incomeRenderKey = "income-local-" + this.refreshTick.toString()
		this.service.refreshCurrentUser({ ok => match (this.service.getCurrentUser()) {
			case Some(freshUser) =>
				this.currentUserName = freshUser.name; this.currentUserIncomeText = freshUser.totalIncome.toString()
				this.refreshTick++; this.incomeRenderKey = "income-remote-" + this.refreshTick.toString()
			case None => ()
		}})
		this.service.getAllJobs({ list: ArrayList<Job> =>
			let (published, applied) = countUserJobStats(list, userName)
			this.publishedJobCount = published; this.appliedJobCount = applied; this.refreshTick++
		})
	}
	func build() {
		Scroll() {
			Column() {
				HiddenRefreshKey(token: this.refreshTick.toString())
				Column() {
					Row() {
						Stack() {
							Circle(width: Float64(72), height: Float64(72)).fill(UI_COLOR_PRIMARY)
							UiText(text: "校", size: 24, bold: true, color: UI_COLOR_WHITE)
						}.margin(right: 14)
						Column() {
							UiText(text: this.currentUserName, size: 24, bold: true, color: UI_COLOR_WHITE)
						}.alignItems(HorizontalAlign.Start)
						Blank()
					}.width(100.percent)
					Row() {
						HiddenRefreshKey(token: this.incomeRenderKey)
						Text("累计收益 ￥" + this.currentUserIncomeText).fontSize(UI_FONT_SIZE_BODY)
							.fontWeight(FontWeight.Bold).fontColor(UI_COLOR_WHITE)
						Blank()
					}.width(100.percent).margin(top: UI_PADDING_CARD)
				}.padding(22).width(92.percent).backgroundColor(UI_COLOR_PRIMARY).borderRadius(24)
					.shadow(radius: UI_SHADOW_HERO_RADIUS, color: UI_COLOR_PRIMARY_GLOW).margin(top: 0, bottom: 12)
				ProfileStatRow(label: "我的发布", valueText: this.publishedJobCount.toString())
				ProfileStatRow(label: "我的报名", valueText: this.appliedJobCount.toString(), valueColor: UI_COLOR_ACCENT)
				AppButton(text: "退出登录", bg: UI_COLOR_DANGER_SOFT, fg: UI_COLOR_DANGER, heightValue: 44,
					radius: UI_RADIUS_BUTTON, percentWidth: 92, marginTop: 6, marginBottom: 110,
					onClick: { => this.service.logout(); this.onLogout() }
				)
			}.width(100.percent).alignItems(HorizontalAlign.Center)
		}.width(100.percent).height(100.percent).backgroundColor(UI_COLOR_PAGE_BG)
	}
}
