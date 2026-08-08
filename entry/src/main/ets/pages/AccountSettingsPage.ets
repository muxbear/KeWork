import { NavPathStack } from '@kit.ArkUI'

/** 占位:Task 14 替换为完整账号设置页 */
@Component
export struct AccountSettingsPage {
  pathStack: NavPathStack = new NavPathStack()

  build() {
    NavDestination() {
      Column().width('100%').height('100%')
    }
    .hideTitleBar(true)
    .backgroundColor($r('app.color.bg_secondary'))
  }
}
