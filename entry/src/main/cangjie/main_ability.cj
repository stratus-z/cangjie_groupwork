package ohos_app_cangjie_entry
import ohos.app.ability.ui_ability.UIAbility
import ohos.window.WindowStage
class MainAbility <: UIAbility {
    public override func onWindowStageCreate(windowStage: WindowStage): Unit { windowStage.loadContent("MainIndex") }
}
