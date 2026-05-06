/**
 * Created on 2026/5/1
 */
package ohos_app_cangjie_entry.ui

import ohos.base.*
import ohos.component.*
import ohos.state_manage.*
import ohos.state_macro_manage.*
import ohos_app_cangjie_entry.service.JobService

@Component
public class ProfileView {
    var service: JobService
    @Watch[onGlobalRefreshChanged]
    @Prop var globalRefreshCounter: Int64
    var onLogout: () -> Unit // Logout callback
    var onGlobalRefresh: () -> Unit // Global refresh callback

    // 新增状态以触发UI刷新
    @State var currentUserName: String = ""
    @State var currentUserIncome: Int64 = 0
    @State var showMyDemands: Bool = false
    @State var showAppliedDemands: Bool = false
    @State var publishedJobCount: Int64 = 0

    // 每次显示时刷新数据
    protected override func aboutToAppear() {
        this.refreshUser()
    }

    // 监听全局刷新信号，响应来自其他Tab页面的收入增长
    func onGlobalRefreshChanged(): Unit {
        this.refreshUser()
    }

    private func refreshUser() {
        let user = service.getUserInfo()
        this.currentUserName = user.name
        this.currentUserIncome = user.totalIncome

        this.service.getAllJobs({ list =>
            var count = 0
            for (job in list) {
                if (job.publisherName == this.currentUserName) {
                    count++
                }
            }
            this.publishedJobCount = count
        })
    }

    func build() {
        if (this.showMyDemands) {
            MyDemandsView(
                service: this.service,
                globalRefreshCounter: this.globalRefreshCounter,
                onGlobalRefresh: this.onGlobalRefresh,
                onBack: { => this.showMyDemands = false }
            )
        } else if (this.showAppliedDemands) {
            AppliedDemandsView(
                service: this.service,
                globalRefreshCounter: this.globalRefreshCounter,
                onGlobalRefresh: this.onGlobalRefresh,
                onBack: { => this.showAppliedDemands = false }
            )
        } else {
            Scroll() {
                Column() {
                    // 头像区域
                    Circle(width: 80, height: 80)
                            .fill(Color(0x1E90FF))
                            .margin(top: 40, bottom: 20)

                        Text(this.currentUserName)
                            .fontSize(22)
                            .fontWeight(FontWeight.Bold)

                        // 退出登录按钮
                        Button("切换账号 / 退出登录")
                            .backgroundColor(Color(0xFF4500))
                            .margin(top: 15)
                            .width(85.percent)
                            .height(40)
                            .onClick({ event: ClickEvent =>
                                this.service.logout()
                                this.onLogout()
                            })

                        // 统计数据卡片
                        Column() {
                            Row() {
                                Text("赚取兼职总收入")
                                    .fontSize(16)
                                    .fontColor(Color(0x666666))
                                Blank()
                                Button("↻")
                                    .fontSize(20)
                                    .fontWeight(FontWeight.Bold)
                                    .backgroundColor(Color.TRANSPARENT)
                                    .fontColor(Color(0x32CD32))
                                    .onClick({ _ => 
                                        this.refreshUser() 
                                    })
                            }
                            .width(100.percent)

                            Text("￥${this.currentUserIncome}")
                                .fontSize(36)
                                .fontColor(Color(0xFF4500))
                                .fontWeight(FontWeight.Bold)
                                .margin(top: 10)
                            
                            Row() {
                                Blank()
                                Text("查看已报名的需求 >")
                                    .fontSize(14)
                                    .fontColor(Color(0x1E90FF))
                            }.width(100.percent).margin(top: 5)
                        }
                        .padding(30)
                        .margin(top: 30)
                        .width(85.percent)
                        .backgroundColor(Color(0xFFFFFF))
                        .borderRadius(15)
                        // 添加卡片阴影增强美观度
                        .shadow(radius: 10, color: Color(0xDDDDDD))
                        .onClick({ _ => this.showAppliedDemands = true })

                        // 新版：管理需求卡片 (放置在预计总收入下面)
                        Column() {
                            Row() {
                                Text("我发布的需求")
                                    .fontSize(16)
                                    .fontColor(Color(0x666666))
                                Blank()
                                Text("管理 >")
                                    .fontSize(14)
                                    .fontColor(Color(0x1E90FF))
                            }
                            .width(100.percent)

                            Text("${this.publishedJobCount} 个")
                                .fontSize(30)
                                .fontColor(Color(0xFF8C00))
                                .fontWeight(FontWeight.Bold)
                                .margin(top: 10)
                        }
                        .padding(30)
                        .margin(top: 20)
                        .width(85.percent)
                        .backgroundColor(Color(0xFFFFFF))
                        .borderRadius(15)
                        .shadow(radius: 10, color: Color(0xDDDDDD))
                        .onClick({ _ => this.showMyDemands = true })

                        Blank()
                    }
                    .width(100.percent)
                    .padding(bottom: 10)
                }
                .width(100.percent)
                .height(100.percent)
             .width(100.percent)
             .height(100.percent)
             .backgroundColor(Color(0xF5F5F5))
        }
    }
}


