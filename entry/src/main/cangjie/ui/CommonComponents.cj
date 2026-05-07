package ohos_app_cangjie_entry.ui

import ohos.base.*
import ohos.component.*
import ohos.state_manage.*
import ohos.state_macro_manage.*

@Component
public class StatusMessageView {
    var message: String
    var isError: Bool

    func build() {
        if (this.message.size > 0) {
            Text(this.message)
                .fontSize(UI_FONT_SIZE_HINT)
                .fontColor(if (this.isError) { UI_COLOR_ERROR } else { UI_COLOR_SUCCESS })
                .width(90.percent)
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
            .backgroundColor(Color.TRANSPARENT)
            .fontColor(UI_COLOR_ACCENT)
            .onClick({ _ => this.onRefresh() })
    }
}
