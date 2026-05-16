package ohos_app_cangjie_entry.ui
import ohos.base.*
import ohos.arkui.component.*
import ohos.arkui.state_management.*
import ohos.arkui.state_macro_manage.*
import std.convert.*
import std.sync.*
import std.time.*
import ohos_app_cangjie_entry.models.*
@Component
public class PublishView {
	let onPublish: (String, String, Int64, String, String, String, String, String, Int64, String) -> Unit
	let onCancel: () -> Unit
	@State var title: String = ""
	@State var taskType: String = TaskType.partTime
	@State var salaryStr: String = ""
	@State var desc: String = ""
	@State var contactInfo: String = ""
	@State var location: String = ""
	@State var deadline: String = ""
	@State var workingTime: String = ""
	@State var quotaStr: String = ""
	@State var remark: String = ""
	@State var errorMsg: String = ""
	@State var submitting: Bool = false
	@State var errorSeq: Int64 = 0
	@State var errorOpacity: Float64 = Float64(1)
	private var errorTimer: Option<Timer> = Option<Timer>.None
	private var errorFadeTimer: Option<Timer> = Option<Timer>.None
	protected override func aboutToAppear(): Unit {
        ()
    }
	private func fadeErrorMessage(seq: Int64): Unit {
        if (seq == this.errorSeq) { this.errorOpacity = Float64(0.35) }
    }
	private func clearErrorMessage(seq: Int64): Unit {
        if (seq == this.errorSeq) {
            this.errorMsg = ""; this.errorOpacity = Float64(1); this.errorTimer = Option<Timer>.None
            this.errorFadeTimer = Option<Timer>.None
        }
    }
	private func showErrorMessage(text: String): Unit {
		match (this.errorTimer) {
			case Some(timer) => timer.cancel()
			case None => ()
		}
		match (this.errorFadeTimer) {
			case Some(timer) => timer.cancel()
			case None => ()
		}
		this.errorSeq++; this.errorMsg = text; this.errorOpacity = Float64(1)
		if (text.size > 0) {
			let localSeq = this.errorSeq
			this.errorFadeTimer = Some(Timer.once(Duration.millisecond * 7500, { => this.fadeErrorMessage(localSeq) }))
			this.errorTimer = Some(Timer.once(Duration.millisecond * 10000, { => this.clearErrorMessage(localSeq) }))
		}
	}
	private func resetErrorMessage(): Unit {
		match (this.errorTimer) {
			case Some(timer) => timer.cancel()
			case None => ()
		}
		match (this.errorFadeTimer) {
			case Some(timer) => timer.cancel()
			case None => ()
		}
		this.errorSeq++; this.errorMsg = ""; this.errorOpacity = Float64(1)
		this.errorTimer = Option<Timer>.None; this.errorFadeTimer = Option<Timer>.None
	}
	private func isBlank(value: String): Bool {
		return value.trimAscii().size == 0
	}
	private func containsReservedDelimiter(value: String): Bool {
		return value.indexOf("@@").isSome() || value.indexOf("||").isSome() || value.indexOf(";;").isSome()
	}
	private func validateAndSubmit(): Unit {
		if (this.submitting) { return }
		if (this.isBlank(this.title) || this.isBlank(this.salaryStr) || this.isBlank(this.contactInfo) ||
			this.isBlank(this.location) || this.isBlank(this.deadline) || this.isBlank(this.quotaStr)) {
			this.showErrorMessage("请完善标题、酬金、地点、截止时间、人数和联系方式。"); return
		}
		if (this.title.size > 40 || this.location.size > 60 || this.contactInfo.size > 40) {
			this.showErrorMessage("标题、地点或联系方式过长，请精简后发布。"); return
		}
		if (this.desc.size > 500 || this.remark.size > 160) {
			this.showErrorMessage("描述或备注过长，请保留关键信息。"); return
		}
		if (this.contactInfo.indexOf(" ").isSome()) {
			this.showErrorMessage("联系方式不能包含空格。"); return
		}
		if (this.containsReservedDelimiter(this.title) || this.containsReservedDelimiter(this.desc) ||
			this.containsReservedDelimiter(this.contactInfo) || this.containsReservedDelimiter(this.location)) {
			this.showErrorMessage("输入不能包含 @@、||、;; 等保留分隔符。"); return
		}
		var salary: Int64 = 0
		var quota: Int64 = 0
		try {
			salary = Int64.parse(this.salaryStr.trimAscii())
		} catch (e: Exception) {
			this.showErrorMessage("酬金必须是正整数。"); return
		}
		try {
			quota = Int64.parse(this.quotaStr.trimAscii())
		} catch (e: Exception) {
			this.showErrorMessage("人数需求必须是正整数。"); return
		}
		if (salary <= 0 || salary > 100000) {
			this.showErrorMessage("酬金范围建议为 1~100000 元。"); return
		}
		if (quota <= 0 || quota > 9999) {
			this.showErrorMessage("人数需求范围应为 1~9999。"); return
		}
		this.resetErrorMessage(); this.submitting = true
		let timeText =
            if (this.workingTime.trimAscii().size > 0) { this.workingTime.trimAscii() }
            else { this.deadline.trimAscii() }
		this.onPublish(
			this.title.trimAscii(), this.taskType, salary,
			this.desc.trimAscii(), this.contactInfo.trimAscii(), this.location.trimAscii(),
			timeText, this.deadline.trimAscii(), quota, this.remark.trimAscii()
		)
	}
	func build() {
		Stack(alignContent: Alignment.Center) {
			Column() {
			Row() {
				AppButton(text: "取消", bg: UI_COLOR_PRIMARY_SOFT, fg: UI_COLOR_TEXT_SECONDARY,
                    heightValue: 36, onClick: this.onCancel
                )
				Blank()
				AppButton(text: if (this.submitting) { "发布中" } else { "发布" },
                    bg: if (this.submitting) { UI_COLOR_MUTED_BUTTON } else { UI_COLOR_PRIMARY },
                    heightValue: 36, enabled: !this.submitting, onClick: { => this.validateAndSubmit() }
                )
			}.width(100.percent).margin(top: 10, bottom: 18)
			Scroll() {
				Column() {
					UiText(text: "发布校园任务", size: UI_FONT_SIZE_HERO, bold: true)
					UiText(text: "用清晰的信息提高报名质量，发布后可在我的发布中管理审核。", size: UI_FONT_SIZE_HINT,
                        color: UI_COLOR_TEXT_WEAK, top: 6, bottom: 18)
					StatusMessageView(message: this.errorMsg, isError: true, opacityValue: this.errorOpacity)
					Column() {
						UiText(text: "基础信息", size: UI_FONT_SIZE_SECTION, bold: true, bottom: 14)
						CommonTextInput(label: "任务标题 *", textValue: this.title, placeholderText: "例如：周五活动签到协助",
                            onTextChange: { value => this.title = value })
						UiText(text: "任务类型 *", size: UI_FONT_SIZE_HINT, color: UI_COLOR_TEXT_SECONDARY, bottom: 8)
						TaskTypeChips(selectedType: this.taskType, onTypeChange: { value => this.taskType = value })
					}.alignItems(HorizontalAlign.Start).padding(18).backgroundColor(UI_COLOR_CARD_BG)
                    .borderRadius(UI_RADIUS_CARD).width(100.percent)
					Column() {
						UiText(text: "酬金与安排", size: UI_FONT_SIZE_SECTION, bold: true, bottom: 14)
						CommonTextInput(label: "酬金（元）*", textValue: this.salaryStr, placeholderText: "例如：80",
                            onTextChange: { value => this.salaryStr = value })
						CommonTextInput(label: "人数需求 *", textValue: this.quotaStr, placeholderText: "例如：3",
                            onTextChange: { value => this.quotaStr = value })
						CommonTextInput(label: "地点 *", textValue: this.location, placeholderText: "例如：图书馆一层",
                            onTextChange: { value => this.location = value })
						CommonTextInput(label: "截止时间 *", textValue: this.deadline, placeholderText: "例如：5月20日 18:00",
                            onTextChange: { value => this.deadline = value })
						CommonTextInput(label: "任务时间", textValue: this.workingTime, placeholderText: "例如：5月21日 14:00-17:00",
                            onTextChange: { value => this.workingTime = value })
					}.alignItems(HorizontalAlign.Start).padding(18).backgroundColor(UI_COLOR_CARD_BG)
                    .borderRadius(UI_RADIUS_CARD).width(100.percent).margin(top: 14)
					Column() {
						UiText(text: "详情与联系", size: UI_FONT_SIZE_SECTION, bold: true, bottom: 14)
						CommonTextInput(label: "联系方式 *", textValue: this.contactInfo, placeholderText: "微信 / 手机号 / 邮箱",
                            onTextChange: { value => this.contactInfo = value })
						UiText(text: "任务描述", size: UI_FONT_SIZE_HINT, color: UI_COLOR_TEXT_SECONDARY, bottom: 6)
						TextArea(placeholder: "说明具体工作内容、报名条件和注意事项", text: this.desc).height(122)
                        .backgroundColor(UI_COLOR_SURFACE_SOFT).borderRadius(UI_RADIUS_INPUT)
                            .onChange({ value: String => this.desc = value }).margin(bottom: 14)
						UiText(text: "备注", size: UI_FONT_SIZE_HINT, color: UI_COLOR_TEXT_SECONDARY, bottom: 6)
						TextArea(placeholder: "可选：如自备物品、集合方式等", text: this.remark).height(76)
                        .backgroundColor(UI_COLOR_SURFACE_SOFT).borderRadius(UI_RADIUS_INPUT).onChange({ value: String => this.remark = value })
					}.alignItems(HorizontalAlign.Start).padding(18).backgroundColor(UI_COLOR_CARD_BG)
                    .borderRadius(UI_RADIUS_CARD).width(100.percent).margin(top: 14)
					ListSpacer(heightValue: 100)
				}.width(92.percent).alignItems(HorizontalAlign.Start)
			}.layoutWeight(1).width(100.percent)
			}.padding(top: 16, bottom: 10, left: 0, right: 0).width(100.percent).height(100.percent)
            .backgroundColor(UI_COLOR_PAGE_BG)
		}.width(100.percent).height(100.percent)
	}
}
