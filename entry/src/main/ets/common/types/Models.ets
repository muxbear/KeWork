/** 统一响应包装 */
export interface ApiResponse<T> {
  code: number
  message: string
  data: T | null
}

/** Service 层统一返回类型 */
export type Result<T> =
  | { ok: true; value: T }
  | { ok: false; code: number; message: string }

export interface UserProfile {
  nickname: string
  phone: string
  level: string
  avatarColor: string
}

export interface PointsSummary {
  balance: number
  nextMilestone: number
  basic: { used: number; total: number }
  gifted: { used: number; total: number }
}

export interface Workspace {
  id: string
  name: string
  device?: string
}

export interface CloudTask {
  id: string
  title: string
  status: 'running' | 'done' | 'failed'
}

export type ChatMode = 'cloud' | 'desktop'

/** AI 回复结构化内容块 */
export type ContentBlock =
  | { type: 'text'; content: string }
  | { type: 'heading'; content: string }
  | { type: 'table'; headers: string[]; rows: string[][] }
  | { type: 'list'; items: string[] }

export interface ChatMessage {
  id: string
  role: 'user' | 'assistant'
  content: string
  blocks?: ContentBlock[]
  status: 'thinking' | 'done'
  createdAt: number
}

/** ApiResponse -> Result 转换(0=成功,401=未登录) */
export function toResult<T>(resp: ApiResponse<T>): Result<T> {
  if (resp.code === 0 && resp.data !== null) {
    return { ok: true, value: resp.data }
  }
  return { ok: false, code: resp.code, message: resp.message }
}
