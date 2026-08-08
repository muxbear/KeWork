import { NavPathStack } from '@kit.ArkUI'

export interface ChatPageParams {
  query: string
  workspaceId: string
}

/** 占位:Task 13 替换为完整聊天页 */
@Component
export struct ChatPage {
  pathStack: NavPathStack = new NavPathStack()
  params: ChatPageParams = { query: '', workspaceId: '' }

  build() {
    NavDestination() {
      Column().width('100%').height('100%')
    }
    .hideTitleBar(true)
    .backgroundColor($r('app.color.bg'))
  }
}
