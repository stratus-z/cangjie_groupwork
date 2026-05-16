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
	protected override func aboutToAppear(): Unit {
		this.refreshUser()
	}
	func onGlobalRefreshChanged(): Unit {
		this.refreshUser()
	}
	private func refreshUser() {
		let currentUser = this.service.getCurrentUser()
		if (currentUser.isNone()) {
			this.currentUserName = ""; this.currentUserIncomeText = "0"; this.incomeRenderKey = "income-empty"
			this.publishedJobCount = 0; this.appliedJobCount = 0; this.refreshTick++
			return
		}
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
                Text(this.refreshTick.toString()).height(0).opacity(Float64(0))
                Column() {
                    Row() {
                        Stack() {
                            Circle(width: Float64(72), height: Float64(72)).fill(UI_COLOR_PRIMARY)
                            UiText(text: "校", size: 24, bold: true, color: Color(0xFFFFFFFF))
                        }.margin(right: 14)
                        Column() {
                            UiText(text: this.currentUserName, size: 24, bold: true, color: Color(0xFFFFFFFF))
                        }.alignItems(HorizontalAlign.Start)
                        Blank()
                    }.width(100.percent)
                    Row() {
                        Text(this.incomeRenderKey).height(0).opacity(Float64(0))
                        Text("累计收益 ￥" + this.currentUserIncomeText).fontSize(UI_FONT_SIZE_BODY)
                            .fontWeight(FontWeight.Bold).fontColor(Color(0xFFFFFFFF))
                        Blank()
                    }.width(100.percent).margin(top: 18)
                }.padding(22).width(92.percent).backgroundColor(UI_COLOR_PRIMARY).borderRadius(24)
                    .shadow(radius: Float64(18), color: Color(0x242F6BFF)).margin(top: 0, bottom: 12)
                Row() {
                    Text("我的发布").fontSize(UI_FONT_SIZE_BODY).fontWeight(FontWeight.Bold).fontColor(UI_COLOR_TEXT_MAIN)
                    Blank()
                    Text(this.publishedJobCount.toString()).fontSize(22).fontWeight(FontWeight.Bold).fontColor(UI_COLOR_PRIMARY)
                }.width(92.percent).padding(top: 16, bottom: 16, left: 18, right: 18).backgroundColor(UI_COLOR_CARD_BG)
                    .borderRadius(UI_RADIUS_CARD_SMALL).shadow(radius: Float64(8), color: Color(0x0B000000)).margin(bottom: 8)
                Row() {
                    Text("我的报名").fontSize(UI_FONT_SIZE_BODY).fontWeight(FontWeight.Bold).fontColor(UI_COLOR_TEXT_MAIN)
                    Blank()
                    Text(this.appliedJobCount.toString()).fontSize(22).fontWeight(FontWeight.Bold).fontColor(UI_COLOR_ACCENT)
                }.width(92.percent).padding(top: 16, bottom: 16, left: 18, right: 18).backgroundColor(UI_COLOR_CARD_BG)
                    .borderRadius(UI_RADIUS_CARD_SMALL).shadow(radius: Float64(8), color: Color(0x0B000000)).margin(bottom: 8)
                AppButton(text: "退出登录", bg: UI_COLOR_DANGER_SOFT, fg: UI_COLOR_DANGER, heightValue: 44,
                    radius: UI_RADIUS_BUTTON, percentWidth: 92, marginTop: 6, marginBottom: 110,
                    onClick: { => this.service.logout(); this.onLogout()}
                )
            }.width(100.percent).alignItems(HorizontalAlign.Center)
        }.width(100.percent).height(100.percent).backgroundColor(UI_COLOR_PAGE_BG)
	}
}
