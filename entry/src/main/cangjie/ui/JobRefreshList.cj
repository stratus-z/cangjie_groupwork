package ohos_app_cangjie_entry.ui
import ohos.base.*
import ohos.arkui.component.*
import ohos.arkui.state_management.*
import ohos.arkui.state_macro_manage.*
import std.collection.ArrayList
import ohos_app_cangjie_entry.models.*

@Component
public class JobRefreshList {
	@Prop var jobs: ArrayList<Job>
	var currentUserName: String
	@Prop var isRefreshing: Bool
	var emptyText: String
	var manageMode: Bool = false
	var bottomPadding: Int64 = 0
	var onRefresh: () -> Unit
	var onOpen: (Job) -> Unit
	var onClose: (Job) -> Unit
	func build() { Refresh(RefreshOptions(refreshing: this.isRefreshing)) { Column() {
		if (this.jobs.size == 0) { EmptyStateView(text: this.emptyText) } else { List(space: 14) {
			ForEach(this.jobs, itemGenerator: { job: Job, index: Int64 => ListItem() { Column() {
				TaskCard(job: job, currentUserName: this.currentUserName, onCardClick: { => this.onOpen(job) })
				if (this.manageMode) { Row() {
					AppButton(text: "审核报名", bg: UI_COLOR_PRIMARY, heightValue: 38, radius: UI_RADIUS_BUTTON, weight: 1, marginRight: 10, onClick: { => this.onOpen(job) })
					AppButton(text: "关闭", bg: UI_COLOR_DANGER_SOFT, fg: UI_COLOR_DANGER, heightValue: 38, radius: UI_RADIUS_BUTTON, widthValue: 88, onClick: { => this.onClose(job) })
				}.width(100.percent).margin(top: 8) }
			} } })
			ListItem() { ListSpacer() }
		}.width(92.percent).layoutWeight(1).padding(bottom: this.bottomPadding) }
	}.width(100.percent).layoutWeight(1) }.onRefreshing({ => this.onRefresh() }).width(100.percent).layoutWeight(1) }
}
