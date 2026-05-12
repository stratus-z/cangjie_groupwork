package ohos_app_cangjie_entry

import ohos.hilog.Hilog
import ohos.app.ability.ui_ability.UIAbility
import ohos.app.ability.want.Want
import ohos.app.ability.ability_constant.LaunchParam
import ohos.app.ability.ability_constant.LaunchReason
import ohos.window.WindowStage

class MainAbility <: UIAbility {
    public override func onCreate(want: Want, launchParam: LaunchParam): Unit {
        Hilog.info(0x0001, "MainAbility", "MainAbility OnCreated.%s", [want.abilityName])
        match (launchParam.launchReason) {
            case LaunchReason.StartAbility => Hilog.info(0x0001, "MainAbility", "START_ABILITY", [])
            case _ => ()
        }
    }

    public override func onWindowStageCreate(windowStage: WindowStage): Unit {
        Hilog.info(0x0001, "MainAbility", "MainAbility onWindowStageCreate.", [])
        windowStage.loadContent("MainIndex")
    }
}
