import { ObservedV2, Trace } from '@kit.ArkUI'
import { ChatMessage, ChatMode, ContentBlock, Workspace } from '../common/types/Models'
import { ServiceFactory } from '../services/ServiceFactory'

/** 当前会话(全局单例) */
@ObservedV2
export class ChatStore {
  @Trace mode: ChatMode = 'cloud'
  @Trace messages: ChatMessage[] = []
  @Trace selectedWorkspace: Workspace = { id: 'task', name: '任务' }
  @Trace sending: boolean = false
  private seq: number = 0

  reset(): void {
    this.messages = []
    this.sending = false
    this.seq = 0
  }

  /** 发送消息:先入 user 气泡,再入 thinking 助手,完成后转 done */
  async send(text: string): Promise<void> {
    const trimmed = text.trim()
    if (!trimmed || this.sending) {
      return
    }
    this.sending = true
    const userMsg: ChatMessage = {
      id: `u${++this.seq}`,
      role: 'user',
      content: trimmed,
      status: 'done',
      createdAt: Date.now(),
    }
    const assistantMsg: ChatMessage = {
      id: `a${++this.seq}`,
      role: 'assistant',
      content: '',
      status: 'thinking',
      createdAt: Date.now(),
    }
    this.messages = [...this.messages, userMsg, assistantMsg]

    const r = await ServiceFactory.getChat().send({
      mode: this.mode,
      workspaceId: this.selectedWorkspace.id,
      message: trimmed,
      history: [],
    })

    if (r.ok) {
      this.messages = this.messages.map(m =>
        m.id === assistantMsg.id
          ? { ...m, status: 'done' as const, blocks: r.value.reply as ContentBlock[] }
          : m
      )
    } else {
      this.messages = this.messages.map(m =>
        m.id === assistantMsg.id
          ? { ...m, status: 'done' as const, blocks: [{ type: 'text' as const, content: r.message }] }
          : m
      )
    }
    this.sending = false
  }
}

export const chatStore = new ChatStore()
