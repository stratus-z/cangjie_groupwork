package ohos_app_cangjie_entry.ui
import ohos.base.*
import ohos.arkui.component.*
import ohos.arkui.component.common.ClickEvent
import ohos.arkui.state_management.*
import ohos.arkui.state_macro_manage.*
import ohos_app_cangjie_entry.models.*
public func statusBgColor(status: String): Color {
    if (status == TaskStatus.recruiting) { return UI_COLOR_PRIMARY_SOFT }
    if (status == TaskStatus.reviewing || status == ApplicationStatus.pending) { return UI_COLOR_WARNING_SOFT }
    if (status == ApplicationStatus.approved || status == TaskStatus.inProgress) { return UI_COLOR_SUCCESS_SOFT }
    if (status == ApplicationStatus.rejected) { return UI_COLOR_DANGER_SOFT }
    if (status == TaskStatus.completed || status == ApplicationStatus.completed) { return Color(0xFFEAF0F8) }
    return Color(0xFFF0F2F6)
}
public func statusFontColor(status: String): Color {
    if (status == TaskStatus.recruiting) { return UI_COLOR_PRIMARY }
    if (status == TaskStatus.reviewing || status == ApplicationStatus.pending) { return UI_COLOR_WARNING }
    if (status == ApplicationStatus.approved || status == TaskStatus.inProgress) { return UI_COLOR_SUCCESS }
    if (status == ApplicationStatus.rejected) { return UI_COLOR_DANGER }
    if (status == TaskStatus.completed || status == ApplicationStatus.completed) { return Color(0xFF4D6687) }
    return UI_COLOR_TEXT_SECONDARY
}
public func readableStatus(status: String): String {
    if (status == TaskStatus.recruiting || status == TaskStatus.reviewing || status == TaskStatus.inProgress ||
        status == TaskStatus.completed || status == TaskStatus.closed) {
        return TaskStatus.label(status)
    }
    return ApplicationStatus.label(status)
}
@Component
public class StatusTag {
    var status: String
    var text: String = ""
    func build() {
        Row() {
            UiText(text: if (this.text.size > 0) { this.text } else { readableStatus(this.status) }, size: UI_FONT_SIZE_CAPTION, medium: true, color: statusFontColor(this.status))
        }.padding(top: 5, bottom: 5, left: 10, right: 10).backgroundColor(statusBgColor(this.status)).borderRadius(UI_RADIUS_PILL)
    }
}
@Component
public class MoneyText {
    var amount: Int64
    var size: Int64 = UI_FONT_SIZE_MONEY
    func build() {
        UiText(text: "￥" + this.amount.toString(), size: this.size, bold: true, color: UI_COLOR_WARNING)
    }
}
@Component
public class UiText {
    var text: String
    var size: Int64 = UI_FONT_SIZE_BODY
    var color: Color = UI_COLOR_TEXT_MAIN
    var bold: Bool = false
    var medium: Bool = false
    var lines: Int64 = 0
    var top: Int64 = 0
    var bottom: Int64 = 0
    var left: Int64 = 0
    var right: Int64 = 0
    func build() {
        if (this.lines > 0) {
            Text(this.text).fontSize(this.size).fontWeight(if (this.bold) { FontWeight.Bold } else if (this.medium) { FontWeight.Medium } else { FontWeight.Normal }).fontColor(this.color).maxLines(this.lines).margin(top: this.top, bottom: this.bottom, left: this.left, right: this.right)
        } else {
            Text(this.text).fontSize(this.size).fontWeight(if (this.bold) { FontWeight.Bold } else if (this.medium) { FontWeight.Medium } else { FontWeight.Normal }).fontColor(this.color).margin(top: this.top, bottom: this.bottom, left: this.left, right: this.right)
        }
    }
}
@Component
public class SectionTitle {
    var text: String
    var bottom: Int64 = 14
    func build() {
        UiText(text: this.text, size: UI_FONT_SIZE_SECTION, bold: true, bottom: this.bottom)
    }
}
@Component
public class InfoLine {
    var label: String
    var value: String
    var top: Int64 = 8
    var weak: Bool = false
    func build() {
        UiText(text: this.label + this.value, size: if (this.weak) { UI_FONT_SIZE_CAPTION } else { UI_FONT_SIZE_BODY }, color: if (this.weak) { UI_COLOR_TEXT_SECONDARY } else { UI_COLOR_TEXT_MAIN }, top: this.top)
    }
}
@Component
public class StatusMessageView {
    var message: String
    var isError: Bool
    func build() {
        if (this.message.size > 0) {
            Row() {
                UiText(text: this.message, size: UI_FONT_SIZE_HINT, color: if (this.isError) { UI_COLOR_ERROR } else { UI_COLOR_SUCCESS })
            }.padding(top: 9, bottom: 9, left: 12, right: 12).backgroundColor(if (this.isError) { UI_COLOR_DANGER_SOFT } else { UI_COLOR_SUCCESS_SOFT }).borderRadius(UI_RADIUS_INPUT).width(92.percent).margin(bottom: 10)
        }
    }
}
@Component
public class SectionCard {
    var title: String
    var subtitle: String = ""
    func build() {
        Column() {
            UiText(text: this.title, size: UI_FONT_SIZE_SECTION, bold: true)
            if (this.subtitle.size > 0) {
                UiText(text: this.subtitle, size: UI_FONT_SIZE_HINT, color: UI_COLOR_TEXT_WEAK, top: 4)
            }
        }.alignItems(HorizontalAlign.Start).padding(top: 18, bottom: 18, left: 18, right: 18).backgroundColor(UI_COLOR_CARD_BG).borderRadius(UI_RADIUS_CARD).shadow(radius: Float64(10), color: Color(0x0F000000)).width(100.percent)
    }
}
@Component
public class PageHero {
    var title: String
    var subtitle: String
    var tagStatus: String = TaskStatus.recruiting
    var tagText: String = ""
    func build() {
        Column() {
            Row() {
                Column() {
                    Text(this.title).fontSize(UI_FONT_SIZE_HERO).fontWeight(FontWeight.Bold).fontColor(Color(0xFFFFFFFF))
                    Text(this.subtitle).fontSize(UI_FONT_SIZE_HINT).fontColor(Color(0xDFFFFFFF)).margin(top: 4)
                }.alignItems(HorizontalAlign.Start)
                Blank()
                StatusTag(status: this.tagStatus, text: this.tagText)
            }.width(100.percent)
        }.width(92.percent).padding(top: 22, bottom: 22, left: 18, right: 18).borderRadius(24).backgroundColor(UI_COLOR_PRIMARY).margin(top: 18, bottom: 16).shadow(radius: Float64(18), color: Color(0x242F6BFF))
    }
}
@Component
public class EmptyStateView {
    var text: String
    var actionText: String = ""
    var onAction: () -> Unit = { => () }
    func build() {
        Column() {
            UiText(text: "暂无内容", size: UI_FONT_SIZE_SECTION, bold: true)
            UiText(text: this.text, size: UI_FONT_SIZE_HINT, color: UI_COLOR_TEXT_WEAK, top: 6)
            if (this.actionText.size > 0) {
                AppButton(text: this.actionText, bg: UI_COLOR_PRIMARY_SOFT, fg: UI_COLOR_PRIMARY, heightValue: 36, marginTop: 16, onClick: this.onAction)
            }
        }.width(100.percent).padding(top: 48, bottom: 48, left: 20, right: 20)
    }
}
@Component
public class ListSpacer {
    var heightValue: Int64 = 110
    func build() {
        Row() {}.height(this.heightValue)
    }
}
@Component
public class FilterChip {
    var label: String
    var value: String
    @Prop var selectedType: String
    var onTypeChange: (String) -> Unit
    func build() {
        Row() {
            Text(this.label).fontSize(UI_FONT_SIZE_HINT).fontWeight(if (this.selectedType == this.value) { FontWeight.Bold } else { FontWeight.Normal }).fontColor(if (this.selectedType == this.value) { UI_COLOR_PRIMARY } else { UI_COLOR_TEXT_SECONDARY })
        }.height(34).padding(left: 13, right: 13).backgroundColor(if (this.selectedType == this.value) { UI_COLOR_PRIMARY_SOFT } else { UI_COLOR_CARD_BG }).borderRadius(UI_RADIUS_PILL).onClick({ _: ClickEvent => this.onTypeChange(this.value) })
    }
}
@Component
public class TaskTypeChips {
    @Prop var selectedType: String
    var onTypeChange: (String) -> Unit
    var includeAll: Bool = false
    var topMargin: Int64 = 0
    func build() {
        Scroll() {
            Row() {
                if (this.includeAll) {
                    FilterChip(label: "全部", value: TaskType.all, selectedType: this.selectedType, onTypeChange: this.onTypeChange)
                }
                FilterChip(label: "兼职", value: TaskType.partTime, selectedType: this.selectedType, onTypeChange: this.onTypeChange)
                FilterChip(label: "跑腿", value: TaskType.errand, selectedType: this.selectedType, onTypeChange: this.onTypeChange)
                FilterChip(label: "辅导", value: TaskType.tutor, selectedType: this.selectedType, onTypeChange: this.onTypeChange)
                FilterChip(label: "活动", value: TaskType.activity, selectedType: this.selectedType, onTypeChange: this.onTypeChange)
                FilterChip(label: "其他", value: TaskType.other, selectedType: this.selectedType, onTypeChange: this.onTypeChange)
            }.height(42)
        }.scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off).width(100.percent).margin(top: this.topMargin)
    }
}
@Component
public class SearchFilterBar {
    var keyword: String
    @Prop var selectedType: String
    var onKeywordChange: (String) -> Unit
    var onTypeChange: (String) -> Unit
    func build() {
        Column() {
            TextInput(placeholder: "搜索任务、地点、发布者", text: this.keyword).height(44).backgroundColor(UI_COLOR_CARD_BG).borderRadius(UI_RADIUS_PILL).onChange({ value: String => this.onKeywordChange(value) }).width(100.percent)
            TaskTypeChips(selectedType: this.selectedType, onTypeChange: this.onTypeChange, includeAll: true, topMargin: 12)
        }.width(100.percent)
    }
}
@Component
public class StatusFilterBar {
    @Prop var selectedStatus: String
    var onStatusChange: (String) -> Unit
    func build() {
        Scroll() {
            Row() {
                FilterChip(label: "全部", value: TaskType.all, selectedType: this.selectedStatus, onTypeChange: this.onStatusChange)
                FilterChip(label: "招募中", value: TaskStatus.recruiting, selectedType: this.selectedStatus, onTypeChange: this.onStatusChange)
                FilterChip(label: "待审核", value: TaskStatus.reviewing, selectedType: this.selectedStatus, onTypeChange: this.onStatusChange)
                FilterChip(label: "进行中", value: TaskStatus.inProgress, selectedType: this.selectedStatus, onTypeChange: this.onStatusChange)
                FilterChip(label: "已完成", value: TaskStatus.completed, selectedType: this.selectedStatus, onTypeChange: this.onStatusChange)
                FilterChip(label: "已关闭", value: TaskStatus.closed, selectedType: this.selectedStatus, onTypeChange: this.onStatusChange)
            }.height(42)
        }.scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off).width(100.percent)
    }
}
@Component
public class ApplicationStatusFilterBar {
    @Prop var selectedStatus: String
    var onStatusChange: (String) -> Unit
    func build() {
        Scroll() {
            Row() {
                FilterChip(label: "全部", value: TaskType.all, selectedType: this.selectedStatus, onTypeChange: this.onStatusChange)
                FilterChip(label: "待审核", value: ApplicationStatus.pending, selectedType: this.selectedStatus, onTypeChange: this.onStatusChange)
                FilterChip(label: "已通过", value: ApplicationStatus.approved, selectedType: this.selectedStatus, onTypeChange: this.onStatusChange)
                FilterChip(label: "已拒绝", value: ApplicationStatus.rejected, selectedType: this.selectedStatus, onTypeChange: this.onStatusChange)
                FilterChip(label: "进行中", value: ApplicationStatus.inProgress, selectedType: this.selectedStatus, onTypeChange: this.onStatusChange)
                FilterChip(label: "已完成", value: ApplicationStatus.completed, selectedType: this.selectedStatus, onTypeChange: this.onStatusChange)
            }.height(42)
        }.scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off).width(100.percent)
    }
}
@Component
public class UserBriefCard {
    var name: String
    var subtitle: String
    var score: String = "4.8"
    func build() {
        Row() {
            Stack() {
                Circle(width: Float64(46), height: Float64(46)).fill(UI_COLOR_PRIMARY)
                UiText(text: "校", size: 18, bold: true, color: Color(0xFFFFFFFF))
            }.margin(right: 12)
            Column() {
                UiText(text: this.name, size: UI_FONT_SIZE_BODY, bold: true)
                UiText(text: this.subtitle, size: UI_FONT_SIZE_HINT, color: UI_COLOR_TEXT_WEAK, top: 3)
            }.alignItems(HorizontalAlign.Start)
            Blank()
            StatusTag(status: TaskStatus.recruiting, text: "信用 " + this.score)
        }.width(100.percent)
    }
}
@Component
public class StatCard {
    var label: String
    var value: String
    var accent: Color = UI_COLOR_PRIMARY
    func build() {
        Column() {
            UiText(text: this.label, size: UI_FONT_SIZE_HINT, color: UI_COLOR_TEXT_WEAK)
            UiText(text: this.value, size: 24, bold: true, color: this.accent, top: 8)
        }.alignItems(HorizontalAlign.Start).padding(16).backgroundColor(UI_COLOR_CARD_BG).borderRadius(UI_RADIUS_CARD_SMALL).shadow(radius: Float64(8), color: Color(0x0B000000))
    }
}
@Component
public class ActionBar {
    var primaryText: String
    var secondaryText: String = ""
    var enabled: Bool = true
    var onPrimary: () -> Unit
    var onSecondary: () -> Unit = { => () }
    func build() {
        Row() {
            if (this.secondaryText.size > 0) {
                AppButton(text: this.secondaryText, bg: UI_COLOR_PRIMARY_SOFT, fg: UI_COLOR_PRIMARY, heightValue: 46, radius: UI_RADIUS_BUTTON, weight: 1, marginRight: 10, onClick: this.onSecondary)
            }
            AppButton(text: this.primaryText, bg: if (this.enabled) { UI_COLOR_PRIMARY } else { UI_COLOR_MUTED_BUTTON }, heightValue: 46, radius: UI_RADIUS_BUTTON, weight: 1, enabled: this.enabled, onClick: this.onPrimary)
        }.width(100.percent).padding(top: 12, bottom: 12, left: 16, right: 16).backgroundColor(Color(0xFAFFFFFF))
    }
}
@Component
public class AppButton {
    var text: String
    var bg: Color
    var fg: Color = Color(0xFFFFFFFF)
    var heightValue: Int64 = 34
    var radius: Int64 = UI_RADIUS_PILL
    var opacityValue: Float64 = 1.0
    var enabled: Bool = true
    var widthValue: Int64 = 0
    var percentWidth: Int64 = 0
    var weight: Int64 = 0
    var marginRight: Int64 = 0
    var marginTop: Int64 = 0
    var marginBottom: Int64 = 0
    var onClick: () -> Unit
    func build() {
        if (this.weight > 0) {
            Button(this.text).height(this.heightValue).layoutWeight(this.weight).borderRadius(this.radius).backgroundColor(this.bg).fontColor(this.fg).enabled(this.enabled).opacity(this.opacityValue).margin(top: this.marginTop, right: this.marginRight, bottom: this.marginBottom).onClick({ _: ClickEvent => this.onClick() })
        } else if (this.percentWidth > 0) {
            Button(this.text).width(this.percentWidth.percent).height(this.heightValue).borderRadius(this.radius).backgroundColor(this.bg).fontColor(this.fg).enabled(this.enabled).opacity(this.opacityValue).margin(top: this.marginTop, right: this.marginRight, bottom: this.marginBottom).onClick({ _: ClickEvent => this.onClick() })
        } else if (this.widthValue > 0) {
            Button(this.text).width(this.widthValue).height(this.heightValue).borderRadius(this.radius).backgroundColor(this.bg).fontColor(this.fg).enabled(this.enabled).opacity(this.opacityValue).margin(top: this.marginTop, right: this.marginRight, bottom: this.marginBottom).onClick({ _: ClickEvent => this.onClick() })
        } else {
            Button(this.text).height(this.heightValue).borderRadius(this.radius).backgroundColor(this.bg).fontColor(this.fg).enabled(this.enabled).opacity(this.opacityValue).margin(top: this.marginTop, right: this.marginRight, bottom: this.marginBottom).onClick({ _: ClickEvent => this.onClick() })
        }
    }
}
@Component
public class ConfirmDialog {
    @Prop var visible: Bool
    var title: String
    var message: String
    var confirmText: String
    var onConfirm: () -> Unit
    var onCancel: () -> Unit
    func build() {
        if (this.visible) {
            Stack(alignContent: Alignment.Center) {
                Column() {}.width(100.percent).height(100.percent).backgroundColor(Color(0x66000000)).onClick({ _: ClickEvent => this.onCancel() })
                Column() {
                    UiText(text: this.title, size: UI_FONT_SIZE_SECTION, bold: true)
                    UiText(text: this.message, size: UI_FONT_SIZE_HINT, color: UI_COLOR_TEXT_SECONDARY, top: 8, bottom: 18)
                    Row() {
                        AppButton(text: "取消", bg: UI_COLOR_SURFACE_SOFT, fg: UI_COLOR_TEXT_SECONDARY, heightValue: 40, radius: UI_RADIUS_BUTTON, weight: 1, marginRight: 10, onClick: this.onCancel)
                        AppButton(text: this.confirmText, bg: UI_COLOR_DANGER, heightValue: 40, radius: UI_RADIUS_BUTTON, weight: 1, onClick: this.onConfirm)
                    }.width(100.percent)
                }.width(84.percent).padding(20).backgroundColor(UI_COLOR_CARD_BG).borderRadius(UI_RADIUS_CARD).shadow(radius: Float64(18), color: Color(0x26000000))
            }.width(100.percent).height(100.percent)
        }
    }
}
@Component
public class CommonTextInput {
    var label: String
    var textValue: String
    var placeholderText: String = ""
    var isPassword: Bool = false
    var onTextChange: (String) -> Unit
    func build() {
        Column() {
            UiText(text: this.label, size: UI_FONT_SIZE_HINT, color: UI_COLOR_TEXT_SECONDARY, bottom: 6)
            TextInput(placeholder: this.placeholderText, text: this.textValue).height(46).backgroundColor(UI_COLOR_SURFACE_SOFT).borderRadius(UI_RADIUS_INPUT).onChange({ val: String => this.onTextChange(val) }).margin(bottom: 14)
        }.width(100.percent)
    }
}
@Component
public class PageHeaderView {
    var title: String
    var subtitle: String
    var onBack: () -> Unit
    var onRefresh: () -> Unit
    func build() {
        Row() {
            AppButton(text: "←", bg: UI_COLOR_PRIMARY_SOFT, fg: UI_COLOR_TEXT_SECONDARY, heightValue: 36, marginRight: 12, onClick: this.onBack)
            Column() {
                UiText(text: this.title, size: UI_FONT_SIZE_TITLE, bold: true)
                UiText(text: this.subtitle, size: UI_FONT_SIZE_CAPTION, color: UI_COLOR_TEXT_WEAK, top: 2)
            }.alignItems(HorizontalAlign.Start)
            Blank()
            AppButton(text: "刷新", bg: UI_COLOR_PRIMARY_SOFT, fg: UI_COLOR_PRIMARY, onClick: this.onRefresh)
        }.width(92.percent).margin(top: 22, bottom: 18)
    }
}
