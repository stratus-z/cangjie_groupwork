/**
 * Created on 2026/5/1
 */
package ohos_app_cangjie_entry.ui

import ohos.base.*
import ohos.component.*
import ohos.state_manage.*
import ohos.state_macro_manage.*
import ohos_app_cangjie_entry.service.JobService

@Entry
@Component
class MainIndex {
    // 实例化后端服务，作为单一数据源下发
    @State var backendService: JobService = JobService()
    @State var currentIndex: Int64 = 0

    func build() {
        Tabs(BarPosition.End) {
            TabContent() {
                MarketView(service: backendService)
            }
            .tabBar("校园集市")

            TabContent() {
                ProfileView(service: backendService)
            }
            .tabBar("个人中心")
        }
        .onChange({ index: Int32 =>
            this.currentIndex = Int64(index)
        })
    }
}