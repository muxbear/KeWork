import { NavPathStack } from '@kit.ArkUI'

/** 占位:Task 12 替换为完整首页 */
@Component
export struct HomePage {
  pathStack: NavPathStack = new NavPathStack()

  build() {
    NavDestination() {
      Column().width('100%').height('100%')
    }
    .hideTitleBar(true)
    .backgroundColor($r('app.color.bg'))
  }
}
