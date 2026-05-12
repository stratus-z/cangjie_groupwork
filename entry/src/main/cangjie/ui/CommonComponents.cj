package ohos_app_cangjie_entry.ui

import ohos.base.*
import ohos.arkui.component.*
import ohos.arkui.component.common.ClickEvent
import ohos.arkui.state_management.*
import ohos.arkui.state_macro_manage.*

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
            .padding(top: 8, bottom: 8, left: 12, right: 12)
            .backgroundColor(if (this.isError) { Color(0xFFFFEEF1) } else { UI_COLOR_APPROVED_BG })
            .borderRadius(UI_RADIUS_INPUT)
            .width(92.percent)
            .margin(bottom: 10)
        }
    }
}

@Component
public class EmptyStateView {
    var text: String

    func build() {
        Column() {
            Text(this.text)
                .fontSize(UI_FONT_SIZE_BODY)
                .fontColor(UI_COLOR_TEXT_WEAK)
                .margin(top: 50)
        }
        .width(100.percent)
    }
}

@Component
public class RefreshIconButton {
    var onRefresh: () -> Unit

    func build() {
        Button("↻")
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .backgroundColor(Color.Transparent)
            .fontColor(UI_COLOR_ACCENT)
            .onClick({ _: ClickEvent => this.onRefresh() })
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
                .fontSize(14)
                .fontColor(UI_COLOR_TEXT_SECONDARY)
                .width(100.percent)
                .margin(bottom: 6)
            
            TextInput(placeholder: this.placeholderText, text: this.textValue)
                .height(44)
                .backgroundColor(UI_COLOR_CARD_BG)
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
                    .fontSize(24)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(UI_COLOR_TEXT_MAIN)
                Text(this.subtitle)
                    .fontSize(12)
                    .fontColor(UI_COLOR_TEXT_WEAK)
                    .margin(top: 2)
            }
            .alignItems(HorizontalAlign.Start)
            
            Blank()

            Button("刷新")
                .height(34)
                .fontSize(13)
                .borderRadius(UI_RADIUS_PILL)
                .backgroundColor(UI_COLOR_PRIMARY_SOFT)
                .fontColor(UI_COLOR_PRIMARY)
                .onClick({ _: ClickEvent => this.onRefresh() })
        }
        .width(92.percent)
        .margin(top: 22, bottom: 18)
    }
}


