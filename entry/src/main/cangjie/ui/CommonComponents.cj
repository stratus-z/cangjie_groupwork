package ohos_app_cangjie_entry.ui

import ohos.base.*
import ohos.arkui.component.*
import ohos.arkui.component.common.ClickEvent
import ohos.arkui.state_management.*
import ohos.arkui.state_macro_manage.*
import std.time.*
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
            Text(if (this.text.size > 0) { this.text } else { readableStatus(this.status) })
                .fontSize(UI_FONT_SIZE_CAPTION)
                .fontWeight(FontWeight.Medium)
                .fontColor(statusFontColor(this.status))
        }
        .padding(top: 5, bottom: 5, left: 10, right: 10)
        .backgroundColor(statusBgColor(this.status))
        .borderRadius(UI_RADIUS_PILL)
    }
}

@Component
public class MoneyText {
    var amount: Int64
    var size: Int64 = UI_FONT_SIZE_MONEY

    func build() {
        Text("￥" + this.amount.toString())
            .fontSize(this.size)
            .fontWeight(FontWeight.Bold)
            .fontColor(UI_COLOR_WARNING)
    }
}

@Component
public class StatusMessageView {
    var message: String
    var isError: Bool

    func build() {
        if (this.message.size > 0) {
            Row() {
                Text(this.message)
                    .fontSize(UI_FONT_SIZE_HINT)
                    .fontColor(if (this.isError) { UI_COLOR_ERROR } else { UI_COLOR_SUCCESS })
            }
            .padding(top: 9, bottom: 9, left: 12, right: 12)
            .backgroundColor(if (this.isError) { UI_COLOR_DANGER_SOFT } else { UI_COLOR_SUCCESS_SOFT })
            .borderRadius(UI_RADIUS_INPUT)
            .width(92.percent)
            .margin(bottom: 10)
        }
    }
}

@Component
public class SectionCard {
    var title: String
    var subtitle: String = ""

    func build() {
        Column() {
            Text(this.title)
                .fontSize(UI_FONT_SIZE_SECTION)
                .fontWeight(FontWeight.Bold)
                .fontColor(UI_COLOR_TEXT_MAIN)
                .width(100.percent)
            if (this.subtitle.size > 0) {
                Text(this.subtitle)
                    .fontSize(UI_FONT_SIZE_HINT)
                    .fontColor(UI_COLOR_TEXT_WEAK)
                    .margin(top: 4)
                    .width(100.percent)
            }
        }
        .alignItems(HorizontalAlign.Start)
        .padding(top: 18, bottom: 18, left: 18, right: 18)
        .backgroundColor(UI_COLOR_CARD_BG)
        .borderRadius(UI_RADIUS_CARD)
        .shadow(radius: Float64(10), color: Color(0x0F000000))
        .width(100.percent)
    }
}

@Component
public class EmptyStateView {
    var text: String
    var actionText: String = ""
    var onAction: () -> Unit = { => () }

    func build() {
        Column() {
            Text("暂无内容")
                .fontSize(UI_FONT_SIZE_SECTION)
                .fontWeight(FontWeight.Bold)
                .fontColor(UI_COLOR_TEXT_MAIN)
            Text(this.text)
                .fontSize(UI_FONT_SIZE_HINT)
                .fontColor(UI_COLOR_TEXT_WEAK)
                .margin(top: 6)
            if (this.actionText.size > 0) {
                Button(this.actionText)
                    .height(36)
                    .borderRadius(UI_RADIUS_PILL)
                    .backgroundColor(UI_COLOR_PRIMARY_SOFT)
                    .fontColor(UI_COLOR_PRIMARY)
                    .margin(top: 16)
                    .onClick({ _: ClickEvent => this.onAction() })
            }
        }
        .width(100.percent)
        .padding(top: 48, bottom: 48, left: 20, right: 20)
    }
}

@Component
public class LoadingView {
    var text: String = "正在加载..."

    func build() {
        Column() {
            LoadingProgress()
                .width(32)
                .height(32)
                .color(UI_COLOR_PRIMARY)
            Text(this.text)
                .fontSize(UI_FONT_SIZE_HINT)
                .fontColor(UI_COLOR_TEXT_WEAK)
                .margin(top: 10)
        }
        .width(100.percent)
        .padding(top: 40, bottom: 40)
    }
}

@Component
public class ErrorView {
    var text: String
    var onRetry: () -> Unit

    func build() {
        Column() {
            Text("加载失败")
                .fontSize(UI_FONT_SIZE_SECTION)
                .fontWeight(FontWeight.Bold)
                .fontColor(UI_COLOR_TEXT_MAIN)
            Text(this.text)
                .fontSize(UI_FONT_SIZE_HINT)
                .fontColor(UI_COLOR_TEXT_WEAK)
                .margin(top: 6, bottom: 16)
            Button("重试")
                .height(38)
                .borderRadius(UI_RADIUS_PILL)
                .backgroundColor(UI_COLOR_PRIMARY)
                .fontColor(Color(0xFFFFFFFF))
                .onClick({ _: ClickEvent => this.onRetry() })
        }
        .width(100.percent)
        .padding(top: 44, bottom: 44)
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
            Text(this.label)
                .fontSize(UI_FONT_SIZE_HINT)
                .fontWeight(if (this.selectedType == this.value) { FontWeight.Bold } else { FontWeight.Normal })
                .fontColor(if (this.selectedType == this.value) { UI_COLOR_PRIMARY } else { UI_COLOR_TEXT_SECONDARY })
        }
        .height(34)
        .padding(left: 13, right: 13)
        .backgroundColor(if (this.selectedType == this.value) { UI_COLOR_PRIMARY_SOFT } else { UI_COLOR_CARD_BG })
        .borderRadius(UI_RADIUS_PILL)
        .onClick({ _: ClickEvent => this.onTypeChange(this.value) })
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
            TextInput(placeholder: "搜索任务、地点、发布者", text: this.keyword)
                .height(44)
                .backgroundColor(UI_COLOR_CARD_BG)
                .borderRadius(UI_RADIUS_PILL)
                .onChange({ value: String => this.onKeywordChange(value) })
                .width(100.percent)

            Scroll() {
                Row() {
                    FilterChip(label: "全部", value: TaskType.all, selectedType: this.selectedType, onTypeChange: this.onTypeChange)
                    FilterChip(label: "兼职", value: TaskType.partTime, selectedType: this.selectedType, onTypeChange: this.onTypeChange)
                    FilterChip(label: "跑腿", value: TaskType.errand, selectedType: this.selectedType, onTypeChange: this.onTypeChange)
                    FilterChip(label: "辅导", value: TaskType.tutor, selectedType: this.selectedType, onTypeChange: this.onTypeChange)
                    FilterChip(label: "活动", value: TaskType.activity, selectedType: this.selectedType, onTypeChange: this.onTypeChange)
                    FilterChip(label: "二手", value: TaskType.secondHand, selectedType: this.selectedType, onTypeChange: this.onTypeChange)
                }
                .height(42)
            }
            .scrollable(ScrollDirection.Horizontal)
            .scrollBar(BarState.Off)
            .width(100.percent)
            .margin(top: 12)
        }
        .width(100.percent)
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
            }
            .height(42)
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width(100.percent)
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
            }
            .height(42)
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width(100.percent)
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
                Circle(width: Float64(46), height: Float64(46))
                    .fill(UI_COLOR_PRIMARY)
                Text("校")
                    .fontSize(18)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Color(0xFFFFFFFF))
            }
            .margin(right: 12)
            Column() {
                Text(this.name)
                    .fontSize(UI_FONT_SIZE_BODY)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(UI_COLOR_TEXT_MAIN)
                Text(this.subtitle)
                    .fontSize(UI_FONT_SIZE_HINT)
                    .fontColor(UI_COLOR_TEXT_WEAK)
                    .margin(top: 3)
            }
            .alignItems(HorizontalAlign.Start)
            Blank()
            StatusTag(status: TaskStatus.recruiting, text: "信用 " + this.score)
        }
        .width(100.percent)
    }
}

@Component
public class StatCard {
    var label: String
    var value: String
    var accent: Color = UI_COLOR_PRIMARY

    func build() {
        Column() {
            Text(this.label)
                .fontSize(UI_FONT_SIZE_HINT)
                .fontColor(UI_COLOR_TEXT_WEAK)
                .width(100.percent)
            Text(this.value)
                .fontSize(24)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.accent)
                .margin(top: 8)
                .width(100.percent)
        }
        .alignItems(HorizontalAlign.Start)
        .padding(16)
        .backgroundColor(UI_COLOR_CARD_BG)
        .borderRadius(UI_RADIUS_CARD_SMALL)
        .shadow(radius: Float64(8), color: Color(0x0B000000))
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
                Button(this.secondaryText)
                    .height(46)
                    .layoutWeight(1)
                    .borderRadius(UI_RADIUS_BUTTON)
                    .backgroundColor(UI_COLOR_PRIMARY_SOFT)
                    .fontColor(UI_COLOR_PRIMARY)
                    .margin(right: 10)
                    .onClick({ _: ClickEvent => this.onSecondary() })
            }
            Button(this.primaryText)
                .height(46)
                .layoutWeight(1)
                .borderRadius(UI_RADIUS_BUTTON)
                .backgroundColor(if (this.enabled) { UI_COLOR_PRIMARY } else { UI_COLOR_MUTED_BUTTON })
                .fontColor(Color(0xFFFFFFFF))
                .enabled(this.enabled)
                .onClick({ _: ClickEvent => this.onPrimary() })
        }
        .width(100.percent)
        .padding(top: 12, bottom: 12, left: 16, right: 16)
        .backgroundColor(Color(0xFAFFFFFF))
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
                Column() {}
                    .width(100.percent)
                    .height(100.percent)
                    .backgroundColor(Color(0x66000000))
                    .onClick({ _: ClickEvent => this.onCancel() })
                Column() {
                    Text(this.title)
                        .fontSize(UI_FONT_SIZE_SECTION)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(UI_COLOR_TEXT_MAIN)
                    Text(this.message)
                        .fontSize(UI_FONT_SIZE_HINT)
                        .fontColor(UI_COLOR_TEXT_SECONDARY)
                        .margin(top: 8, bottom: 18)
                    Row() {
                        Button("取消")
                            .layoutWeight(1)
                            .height(40)
                            .borderRadius(UI_RADIUS_BUTTON)
                            .backgroundColor(UI_COLOR_SURFACE_SOFT)
                            .fontColor(UI_COLOR_TEXT_SECONDARY)
                            .margin(right: 10)
                            .onClick({ _: ClickEvent => this.onCancel() })
                        Button(this.confirmText)
                            .layoutWeight(1)
                            .height(40)
                            .borderRadius(UI_RADIUS_BUTTON)
                            .backgroundColor(UI_COLOR_DANGER)
                            .fontColor(Color(0xFFFFFFFF))
                            .onClick({ _: ClickEvent => this.onConfirm() })
                    }
                    .width(100.percent)
                }
                .width(84.percent)
                .padding(20)
                .backgroundColor(UI_COLOR_CARD_BG)
                .borderRadius(UI_RADIUS_CARD)
                .shadow(radius: Float64(18), color: Color(0x26000000))
            }
            .width(100.percent)
            .height(100.percent)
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
            Text(this.label)
                .fontSize(UI_FONT_SIZE_HINT)
                .fontColor(UI_COLOR_TEXT_SECONDARY)
                .width(100.percent)
                .margin(bottom: 6)
            TextInput(placeholder: this.placeholderText, text: this.textValue)
                .height(46)
                .backgroundColor(UI_COLOR_SURFACE_SOFT)
                .borderRadius(UI_RADIUS_INPUT)
                .onChange({ val: String => this.onTextChange(val) })
                .margin(bottom: 14)
        }
        .width(100.percent)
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
            Button("←")
                .backgroundColor(UI_COLOR_PRIMARY_SOFT)
                .fontColor(UI_COLOR_TEXT_SECONDARY)
                .borderRadius(UI_RADIUS_PILL)
                .height(36)
                .margin(right: 12)
                .onClick({ _: ClickEvent => this.onBack() })
            Column() {
                Text(this.title)
                    .fontSize(UI_FONT_SIZE_TITLE)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(UI_COLOR_TEXT_MAIN)
                Text(this.subtitle)
                    .fontSize(UI_FONT_SIZE_CAPTION)
                    .fontColor(UI_COLOR_TEXT_WEAK)
                    .margin(top: 2)
            }
            .alignItems(HorizontalAlign.Start)
            Blank()
            Button("刷新")
                .height(34)
                .fontSize(UI_FONT_SIZE_HINT)
                .borderRadius(UI_RADIUS_PILL)
                .backgroundColor(UI_COLOR_PRIMARY_SOFT)
                .fontColor(UI_COLOR_PRIMARY)
                .onClick({ _: ClickEvent => this.onRefresh() })
        }
        .width(92.percent)
        .margin(top: 22, bottom: 18)
    }
}
