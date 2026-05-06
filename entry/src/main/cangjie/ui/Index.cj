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
    @State var backendService: JobService = JobService()
    @State var currentIndex: Int64 = 0
    @State var isLogged: Bool = false // 记录登录态，默认第一次启动时为 false
    @State var globalRefreshCounter: Int64 = 0 // 全局刷新触发器

    func build() {
        if (!isLogged) {
            // 未登录展示登录界面
            LoginView(service: backendService, onLoginSuccess: { =>
                this.isLogged = true
            })
        } else {
            // 已登录展示应用主功能
            Tabs(BarPosition.End) {
                TabContent() {
                    MarketView(
                        service: backendService,
                        globalRefreshCounter: this.globalRefreshCounter,
                        onGlobalRefresh: { => this.globalRefreshCounter++ }
                    )
                }
                .tabBar("校园集市")

                TabContent() {
                    ProfileView(
                        service: backendService,
                        globalRefreshCounter: this.globalRefreshCounter,
                        onLogout: { =>
                            this.isLogged = false
                            this.currentIndex = 0
                        },
                        onGlobalRefresh: { => this.globalRefreshCounter++ }
                    )
                }
                .tabBar("个人中心")
            }
            .onChange({ index: Int32 =>
                this.currentIndex = Int64(index)
                // 每次切换Tab时强制刷新数据状态
                this.globalRefreshCounter++
            })
        }
    }
}