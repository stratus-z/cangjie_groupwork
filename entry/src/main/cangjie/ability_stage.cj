package ohos_app_cangjie_entry

import ohos.app.ability.ability_stage.AbilityStage
import ohos.hilog.Hilog

class MyAbilityStage <: AbilityStage {
    public override func onCreate(): Unit {
        Hilog.info(0x0001, "AbilityStage", "MyAbilityStage onCreated.", [])
    }
}
