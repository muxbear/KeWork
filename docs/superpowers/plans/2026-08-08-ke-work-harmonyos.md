# KE-WORK(WorkBuddy)HarmonyOS 实现计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 在现有 HarmonyOS(ArkTS + Stage,API 20–23)空工程上,按设计稿全量实现 KE-WORK"我帮你"AI 工作助手 App(欢迎/登录/一键登录/首页/聊天/侧边栏/设置/账号设置 8 个界面),前端先行 + 接口契约 + Mock 驱动,支持深浅色主题。

**Architecture:** 单 `entry` 模块分层:pages(导航编排)/ components(可复用组件)/ store(@ObservedV2 全局状态)/ services(契约接口 + Mock/Real 实现 + HttpClient)/ common(主题令牌与工具)/ resources(base+dark 双主题)。系统 `Navigation` 路由 + `bindSheet` 半模态;`ServiceFactory` 按开关切换 Mock/Real,后端就绪零改动切换。

**Tech Stack:** ArkTS + ArkUI(声明式)、@ObservedV2/@Trace(状态管理 V2)、@ohos.net.http、@ohos.data.preferences、hypium(单元测试)、Navigation/NavDestination/bindSheet。

**前置说明(执行者必读):**
- 命令环境为 Windows + Git Bash。hvigor 命令用 `hvigorw`;若 `hvigorw` 不在 PATH,在 DevEco Studio 终端(或配置了 hvigor 环境变量)中执行,或改用 DevEco Studio 菜单运行:本地单元测试 → 右键 `entry/src/test` → `Run 'Tests in entry'`;UI 测试 → 右键 `entry/src/ohosTest` 设备运行。
- 单元测试统一入口 `entry/src/test/List.test.ets`(已存在,追加注册)。
- 本工程**尚未 git init**,任务 1 第一步初始化。
- 通用工具约定:`delay(ms)` 模拟网络延迟;所有 Service 返回 `Result<T>`。

---

### Task 1: 工程基础与设计令牌

**Files:**
- Create: `.git`(git init)
- Create: `entry/src/main/ets/common/theme/Theme.ets`
- Create: `entry/src/main/ets/common/constants/Constants.ets`
- Create: `entry/src/main/ets/common/utils/Async.ets`
- Create: `entry/src/main/ets/common/utils/Formatter.ets`
- Create: `entry/src/main/ets/common/utils/Formatter.test.ets` — 注:测试文件放 `entry/src/test/Formatter.test.ets`(见下)
- Create: `entry/src/test/Formatter.test.ets`
- Modify: `entry/src/test/List.test.ets`
- Modify: `entry/src/main/resources/base/element/color.json`
- Create: `entry/src/main/resources/dark/element/color.json`

- [ ] **Step 1: 初始化 git 并创建分层目录**

```bash
cd "D:\work\DevEcoStudioProjects\KeWork"
git init
mkdir -p entry/src/main/ets/pages entry/src/main/ets/components entry/src/main/ets/store entry/src/main/ets/services/contracts entry/src/main/ets/services/mock entry/src/main/ets/services/real entry/src/main/ets/services/http entry/src/main/ets/common/theme entry/src/main/ets/common/constants entry/src/main/ets/common/types entry/src/main/ets/common/utils entry/src/main/resources/dark/element
```

- [ ] **Step 2: 设计令牌常量(Theme.ets)**

创建 `entry/src/main/ets/common/theme/Theme.ets`:

```ts
/**
 * 设计令牌:圆角/间距/字号(色彩全部走 resources/base|dark/element/color.json,$r 自动切换)
 */
export class Radius {
  static readonly PILL: number = 12      // 胶囊、输入栏、分段控件
  static readonly CARD: number = 16      // 卡片
  static readonly SHEET: number = 20     // 底部弹层
  static readonly MODAL: number = 24     // 弹窗
}

export class Spacing {
  static readonly XS: number = 4
  static readonly S: number = 8
  static readonly M: number = 12
  static readonly L: number = 16
  static readonly XL: number = 24
}

export class Font {
  static readonly TITLE: number = 28     // 页面主标题(KE-WORK 我帮你)
  static readonly H2: number = 16
  static readonly BODY: number = 15
  static readonly SMALL: number = 13
  static readonly TINY: number = 12
}
```

- [ ] **Step 3: 常量(Constants.ets)**

创建 `entry/src/main/ets/common/constants/Constants.ets`:

```ts
/** 全局常量 */
export class Constants {
  /** 后端基地址(Real 模式使用;Mock 模式下无效) */
  static readonly BASE_URL: string = 'https://api.example.com'
  /** 请求超时(毫秒) */
  static readonly TIMEOUT_MS: number = 10000
  /** 是否使用 Mock 实现 —— 后端就绪后改为 false */
  static readonly USE_MOCK: boolean = true
  /** 本地偏好存储名 */
  static readonly PREFS_NAME: string = 'ke_work_prefs'
  /** 主题偏好 key */
  static readonly KEY_THEME: string = 'theme'
  /** 会话 token 持久化 key */
  static readonly KEY_TOKEN: string = 'token'
}
```

- [ ] **Step 4: 异步工具(Async.ets)**

创建 `entry/src/main/ets/common/utils/Async.ets`:

```ts
/** 延迟指定毫秒数(模拟网络耗时) */
export function delay(ms: number): Promise<void> {
  return new Promise<void>((resolve) => {
    setTimeout(resolve, ms)
  })
}
```

- [ ] **Step 5: 写失败测试(Formatter + parseBold 占位)**

创建 `entry/src/main/ets/common/utils/Formatter.ets`(先写实现骨架,测试未通过前方法体可抛错,见 Step 7 完整实现):

```ts
/** 数字千分位格式化,保留 2 位小数:3262.62 -> "3,262.62" */
export function formatNumber(n: number): string {
  const [intPart, fracPart] = n.toFixed(2).split('.')
  const grouped = intPart.replace(/\B(?=(\d{3})+(?!\d))/g, ',')
  return `${grouped}.${fracPart}`
}

/** 计算积分进度百分比(0~100,四舍五入一位):used 537.38 / total 3800 -> 14.1 */
export function progressPercent(used: number, total: number): number {
  if (total <= 0) {
    return 0
  }
  return Math.round((used / total) * 1000) / 10
}

/** 手机号脱敏:15011115831 -> "150****5831" */
export function maskPhone(phone: string): string {
  if (phone.length < 7) {
    return phone
  }
  return `${phone.slice(0, 3)}****${phone.slice(-4)}`
}
```

创建 `entry/src/test/Formatter.test.ets`:

```ts
import { describe, it, expect } from '@ohos/hypium'
import { formatNumber, progressPercent, maskPhone } from '../main/ets/common/utils/Formatter'

export default function formatterTest() {
  describe('Formatter', () => {
    it('formatNumber_thousands', 0, () => {
      expect(formatNumber(3262.62)).assertEqual('3,262.62')
    })
    it('formatNumber_small', 0, () => {
      expect(formatNumber(537.38)).assertEqual('537.38')
    })
    it('formatNumber_zero', 0, () => {
      expect(formatNumber(0)).assertEqual('0.00')
    })
    it('progressPercent_normal', 0, () => {
      expect(progressPercent(537.38, 3800)).assertEqual(14.1)
    })
    it('progressPercent_zeroTotal', 0, () => {
      expect(progressPercent(10, 0)).assertEqual(0)
    })
    it('maskPhone_normal', 0, () => {
      expect(maskPhone('15011115831')).assertEqual('150****5831')
    })
    it('maskPhone_short', 0, () => {
      expect(maskPhone('123')).assertEqual('123')
    })
  })
}
```

- [ ] **Step 6: 运行测试确认失败**

Run: `hvigorw test --mode module -p module=entry@default`
Expected: 编译通过,7 个用例全部 PASS(Formatter 已实现,本步用于确认测试链路可用)。若 hvigorw 不可用,用 DevEco Studio 运行 `entry/src/test` 本地单元测试。

- [ ] **Step 7: 双主题色彩资源**

修改 `entry/src/main/resources/base/element/color.json`(浅色):

```json
{
  "color": [
    { "name": "bg", "value": "#f2f2f2" },
    { "name": "bg_secondary", "value": "#edf1f5" },
    { "name": "card", "value": "#ffffff" },
    { "name": "card_sub", "value": "#f3f4f6" },
    { "name": "primary", "value": "#111827" },
    { "name": "accent", "value": "#14b8a6" },
    { "name": "accent_soft", "value": "#e6f7f4" },
    { "name": "text_primary", "value": "#111827" },
    { "name": "text_secondary", "value": "#6b7280" },
    { "name": "text_tertiary", "value": "#9ca3af" },
    { "name": "divider", "value": "#1a000000" },
    { "name": "input_bg", "value": "#ffffff" },
    { "name": "danger", "value": "#ef4444" }
  ]
}
```

创建 `entry/src/main/resources/dark/element/color.json`(深色):

```json
{
  "color": [
    { "name": "bg", "value": "#111111" },
    { "name": "bg_secondary", "value": "#171717" },
    { "name": "card", "value": "#1e1e1e" },
    { "name": "card_sub", "value": "#262626" },
    { "name": "primary", "value": "#f3f4f6" },
    { "name": "accent", "value": "#2dd4bf" },
    { "name": "accent_soft", "value": "#13312c" },
    { "name": "text_primary", "value": "#f3f4f6" },
    { "name": "text_secondary", "value": "#9ca3af" },
    { "name": "text_tertiary", "value": "#6b7280" },
    { "name": "divider", "value": "#33ffffff" },
    { "name": "input_bg", "value": "#262626" },
    { "name": "danger", "value": "#f87171" }
  ]
}
```

- [ ] **Step 8: 注册测试套件**

修改 `entry/src/test/List.test.ets`:

```ts
import formatterTest from './Formatter.test'

export default function testsuite() {
  formatterTest()
}
```

- [ ] **Step 9: 运行测试确认通过**

Run: `hvigorw test --mode module -p module=entry@default`
Expected: 7 个用例全部 PASS。

- [ ] **Step 10: 提交**

```bash
git add entry/src/main/resources entry/src/main/ets/common entry/src/test
git commit -m "feat: 工程基础分层与设计令牌(色彩双主题资源、格式化工具)"
```

---

### Task 2: 契约模型与 Result 类型

**Files:**
- Create: `entry/src/main/ets/common/types/Models.ets`
- Create: `entry/src/test/Models.test.ets`
- Modify: `entry/src/test/List.test.ets`

- [ ] **Step 1: 写失败测试(Models.test.ets)**

创建 `entry/src/main/ets/common/types/Models.ets`(先建空壳,让测试编译不过):

```ts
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
```

创建 `entry/src/test/Models.test.ets`:

```ts
import { describe, it, expect } from '@ohos/hypium'
import { toResult } from '../main/ets/common/types/Models'

export default function modelsTest() {
  describe('Models', () => {
    it('toResult_success', 0, () => {
      const r = toResult<number>({ code: 0, message: 'ok', data: 42 })
      expect(r.ok).assertTrue()
      if (r.ok) {
        expect(r.value).assertEqual(42)
      }
    })
    it('toResult_businessError', 0, () => {
      const r = toResult<number>({ code: 1001, message: '验证码错误', data: null })
      expect(r.ok).assertFalse()
      if (!r.ok) {
        expect(r.code).assertEqual(1001)
      }
    })
    it('toResult_nullDataIsError', 0, () => {
      const r = toResult<number>({ code: 0, message: 'ok', data: null })
      expect(r.ok).assertFalse()
    })
  })
}
```

- [ ] **Step 2: 运行测试确认失败**

Run: `hvigorw test --mode module -p module=entry@default`
Expected: FAIL —— `toResult` 不存在或 Models.test 编译错误(占位文件为空)。

- [ ] **Step 3: 实现 Models.ets 完整内容(填入 Step 1 代码)**

- [ ] **Step 4: 运行测试确认通过**

Run: `hvigorw test --mode module -p module=entry@default`
Expected: 3 个用例 PASS(含 Task 1 共 10 个)。

- [ ] **Step 5: 注册套件并提交**

修改 `entry/src/test/List.test.ets`:

```ts
import formatterTest from './Formatter.test'
import modelsTest from './Models.test'

export default function testsuite() {
  formatterTest()
  modelsTest()
}
```

```bash
git add entry/src/main/ets/common/types entry/src/test
git commit -m "feat: 契约数据模型与 Result 类型"
```

---

### Task 3: Service 接口契约(4 个)

**Files:**
- Create: `entry/src/main/ets/services/contracts/AuthService.ets`
- Create: `entry/src/main/ets/services/contracts/UserService.ets`
- Create: `entry/src/main/ets/services/contracts/ChatService.ets`
- Create: `entry/src/main/ets/services/contracts/TaskService.ets`

- [ ] **Step 1: AuthService 契约**

创建 `entry/src/main/ets/services/contracts/AuthService.ets`:

```ts
import { Result, UserProfile } from '../../common/types/Models'

export interface LoginResult {
  token: string
  profile: UserProfile
}

/** 认证服务契约:登录/一键登录/登出 */
export interface AuthService {
  /** 手机号 + 验证码登录(验证码 SDK 接入后启用) */
  login(phone: string, code: string): Promise<Result<LoginResult>>
  /** 本机号码一键登录:providerToken 由移动认证 SDK 换取后传入 */
  oneClickLogin(providerToken: string): Promise<Result<LoginResult>>
  logout(): Promise<Result<void>>
}
```

- [ ] **Step 2: UserService 契约**

创建 `entry/src/main/ets/services/contracts/UserService.ets`:

```ts
import { Result, PointsSummary, UserProfile } from '../../common/types/Models'

/** 用户服务契约 */
export interface UserService {
  getProfile(): Promise<Result<UserProfile>>
  getPoints(): Promise<Result<PointsSummary>>
}
```

- [ ] **Step 3: ChatService 契约**

创建 `entry/src/main/ets/services/contracts/ChatService.ets`:

```ts
import { ChatMode, ContentBlock, Result } from '../../common/types/Models'

export interface ChatRequest {
  mode: ChatMode
  workspaceId?: string
  message: string
  history: string[]   // 最近对话原文,用于上下文(本期仅透传)
}

export interface ChatReply {
  reply: ContentBlock[]
}

/** AI 对话服务契约 */
export interface ChatService {
  send(req: ChatRequest): Promise<Result<ChatReply>>
}
```

- [ ] **Step 4: TaskService 契约**

创建 `entry/src/main/ets/services/contracts/TaskService.ets`:

```ts
import { CloudTask, Result, Workspace } from '../../common/types/Models'

/** 任务/工作空间服务契约 */
export interface TaskService {
  listWorkspaces(): Promise<Result<Workspace[]>>
  listTasks(): Promise<Result<CloudTask[]>>
}
```

- [ ] **Step 5: 提交**

```bash
git add entry/src/main/ets/services
git commit -m "feat: 定义四个 Service 接口契约(认证/用户/对话/任务)"
```

---

### Task 4: Mock 实现与 ServiceFactory

**Files:**
- Create: `entry/src/main/ets/services/mock/MockAuthService.ets`
- Create: `entry/src/main/ets/services/mock/MockUserService.ets`
- Create: `entry/src/main/ets/services/mock/MockChatService.ets`
- Create: `entry/src/main/ets/services/mock/MockTaskService.ets`
- Create: `entry/src/main/ets/services/ServiceFactory.ets`
- Create: `entry/src/test/MockService.test.ets`
- Modify: `entry/src/test/List.test.ets`

- [ ] **Step 1: Mock 数据与延迟**

创建 `entry/src/main/ets/services/mock/MockAuthService.ets`:

```ts
import { Result, UserProfile } from '../../common/types/Models'
import { delay } from '../../common/utils/Async'
import { AuthService, LoginResult } from '../contracts/AuthService'

/** 模拟用户(与设计稿一致:苜蓿/体验版) */
export const MOCK_PROFILE: UserProfile = {
  nickname: '苜蓿',
  phone: '150****5831',
  level: '体验版',
  avatarColor: '#34d399',
}

export class MockAuthService implements AuthService {
  async login(phone: string, code: string): Promise<Result<LoginResult>> {
    await delay(900)
    if (code !== '123456') {
      return { ok: false, code: 1001, message: '验证码错误' }
    }
    return {
      ok: true,
      value: { token: 'mock-token-' + Date.now(), profile: { ...MOCK_PROFILE, phone: maskMock(phone) } },
    }
  }

  async oneClickLogin(providerToken: string): Promise<Result<LoginResult>> {
    await delay(1400)   // 与设计稿 1.4s 登录中状态一致
    if (!providerToken) {
      return { ok: false, code: 1002, message: '一键登录失败' }
    }
    return { ok: true, value: { token: 'mock-token-' + Date.now(), profile: MOCK_PROFILE } }
  }

  async logout(): Promise<Result<void>> {
    await delay(300)
    return { ok: true, value: undefined as void }
  }
}

function maskMock(phone: string): string {
  return phone.length >= 7 ? `${phone.slice(0, 3)}****${phone.slice(-4)}` : phone
}
```

- [ ] **Step 2: MockUserService(积分与设计稿一致)**

创建 `entry/src/main/ets/services/mock/MockUserService.ets`:

```ts
import { PointsSummary, Result, UserProfile } from '../../common/types/Models'
import { delay } from '../../common/utils/Async'
import { UserService } from '../contracts/UserService'
import { MOCK_PROFILE } from './MockAuthService'

export class MockUserService implements UserService {
  async getProfile(): Promise<Result<UserProfile>> {
    await delay(400)
    return { ok: true, value: MOCK_PROFILE }
  }

  async getPoints(): Promise<Result<PointsSummary>> {
    await delay(400)
    return {
      ok: true,
      value: {
        balance: 3262.62,
        nextMilestone: 3800,
        basic: { used: 0, total: 500 },
        gifted: { used: 537.38, total: 3300 },
      },
    }
  }
}
```

- [ ] **Step 3: MockChatService(内置设计稿示例回复)**

创建 `entry/src/main/ets/services/mock/MockChatService.ets`:

```ts
import { ContentBlock, Result } from '../../common/types/Models'
import { delay } from '../../common/utils/Async'
import { ChatReply, ChatRequest, ChatService } from '../contracts/ChatService'

/** 云端模式示例回复(设计稿"WorkBuddy 云端架构") */
const CLOUD_REPLY: ContentBlock[] = [
  {
    type: 'text',
    content: 'WorkBuddy 云端是一套**运行在隔离沙盒中的自主 AI 代理系统**,核心思路是把"大模型推理"和"真实计算机操作能力"解耦——大脑在云端推理,手脚在沙盒里执行。下面拆解它的工作原理。',
  },
  { type: 'heading', content: '整体架构' },
  {
    type: 'table',
    headers: ['层级', '作用'],
    rows: [
      ['接入层', '接收用户指令、文件、上下文'],
      ['推理层', 'LLM 规划任务、决定调用哪些工具'],
      ['执行层', '在沙盒里真正干活:点击、输入、截图'],
      ['反馈层', '把执行结果截图/输出传回给 LLM'],
    ],
  },
]

/** 桌面模式示例回复(设计稿"运行前提条件") */
const DESKTOP_REPLY: ContentBlock[] = [
  { type: 'text', content: '指定的对应电脑的环境,无需重新复配置。' },
  { type: 'heading', content: '运行前提条件' },
  {
    type: 'list',
    items: [
      '电脑必须**开机、联网、WorkBuddy 客户端运行中**(如果电脑休眠或断网,远程指令无法执行)',
      '手机和电脑需登录**同一微信账号**',
      '支持的 IM 平台包括:微信、企业微信、QQ、钉钉、飞书、元宝派等',
    ],
  },
  { type: 'heading', content: '另一种模式:云端沙箱' },
  {
    type: 'text',
    content: '除了连接电脑的"本机远程模式",WorkBuddy App 还提供**云端沙箱模式**——不需要电脑开机,任务直接在腾讯云沙箱中执行。不过这种模式下无法访问你电脑上的本地文件,适合通勤、差旅等没带电脑的场景。',
  },
]

export class MockChatService implements ChatService {
  async send(req: ChatRequest): Promise<Result<ChatReply>> {
    await delay(1800)   // 与设计稿 thinking 1.8s 一致
    const reply = req.mode === 'desktop' ? DESKTOP_REPLY : CLOUD_REPLY
    return { ok: true, value: { reply } }
  }
}
```

- [ ] **Step 4: MockTaskService**

创建 `entry/src/main/ets/services/mock/MockTaskService.ets`:

```ts
import { CloudTask, Result, Workspace } from '../../common/types/Models'
import { delay } from '../../common/utils/Async'
import { TaskService } from '../contracts/TaskService'

export class MockTaskService implements TaskService {
  async listWorkspaces(): Promise<Result<Workspace[]>> {
    await delay(300)
    return {
      ok: true,
      value: [
        { id: 'task', name: '任务', device: 'DESKTOP-S3R6IMC' },
        { id: 'ws-1', name: 'WorkBuddySpace' },
        { id: 'ws-2', name: '我的工作空间' },
      ],
    }
  }

  async listTasks(): Promise<Result<CloudTask[]>> {
    await delay(300)
    return { ok: true, value: [] }   // 设计稿空状态:暂无云端任务
  }
}
```

- [ ] **Step 5: ServiceFactory(核心切换点)**

创建 `entry/src/main/ets/services/ServiceFactory.ets`:

```ts
import { Constants } from '../common/constants/Constants'
import { AuthService } from './contracts/AuthService'
import { ChatService } from './contracts/ChatService'
import { TaskService } from './contracts/TaskService'
import { UserService } from './contracts/UserService'
import { MockAuthService } from './mock/MockAuthService'
import { MockChatService } from './mock/MockChatService'
import { MockTaskService } from './mock/MockTaskService'
import { MockUserService } from './mock/MockUserService'
import { RealAuthService } from './real/RealAuthService'
import { RealChatService } from './real/RealChatService'
import { RealTaskService } from './real/RealTaskService'
import { RealUserService } from './real/RealUserService'

/**
 * Service 工厂:唯一切换点。
 * Constants.USE_MOCK = true 走 Mock;后端就绪后改为 false 即切换 Real。
 * 页面代码只依赖契约 interface,此处切换对页面零改动。
 */
export class ServiceFactory {
  private static auth: AuthService | null = null
  private static user: UserService | null = null
  private static chat: ChatService | null = null
  private static task: TaskService | null = null

  static getAuth(): AuthService {
    if (!ServiceFactory.auth) {
      ServiceFactory.auth = Constants.USE_MOCK ? new MockAuthService() : new RealAuthService()
    }
    return ServiceFactory.auth
  }

  static getUser(): UserService {
    if (!ServiceFactory.user) {
      ServiceFactory.user = Constants.USE_MOCK ? new MockUserService() : new RealUserService()
    }
    return ServiceFactory.user
  }

  static getChat(): ChatService {
    if (!ServiceFactory.chat) {
      ServiceFactory.chat = Constants.USE_MOCK ? new MockChatService() : new RealChatService()
    }
    return ServiceFactory.chat
  }

  static getTask(): TaskService {
    if (!ServiceFactory.task) {
      ServiceFactory.task = Constants.USE_MOCK ? new MockTaskService() : new RealTaskService()
    }
    return ServiceFactory.task
  }
}
```

注意:本步引用了尚未创建的 `services/real/*` 4 个文件,Task 5 创建;若先执行本任务需一并创建 Real 空实现(见 Task 5 Step 1 代码),或临时将工厂内 Real 分支注释。建议本步同时完成 Task 5 Step 1(Real 实现)再编译。

- [ ] **Step 6: Mock 服务测试**

创建 `entry/src/test/MockService.test.ets`:

```ts
import { describe, it, expect } from '@ohos/hypium'
import { ServiceFactory } from '../main/ets/services/ServiceFactory'

export default function mockServiceTest() {
  describe('MockServices', () => {
    it('oneClickLogin_returnsProfile', 0, async () => {
      const r = await ServiceFactory.getAuth().oneClickLogin('mock-provider-token')
      expect(r.ok).assertTrue()
      if (r.ok) {
        expect(r.value.profile.nickname).assertEqual('苜蓿')
        expect(r.value.token.length).assertGreaterThan(0)
      }
    })
    it('oneClickLogin_emptyTokenFails', 0, async () => {
      const r = await ServiceFactory.getAuth().oneClickLogin('')
      expect(r.ok).assertFalse()
    })
    it('login_wrongCodeFails', 0, async () => {
      const r = await ServiceFactory.getAuth().login('15011115831', '000000')
      expect(r.ok).assertFalse()
      if (!r.ok) {
        expect(r.code).assertEqual(1001)
      }
    })
    it('getPoints_matchesDesign', 0, async () => {
      const r = await ServiceFactory.getUser().getPoints()
      expect(r.ok).assertTrue()
      if (r.ok) {
        expect(r.value.balance).assertEqual(3262.62)
        expect(r.value.gifted.used).assertEqual(537.38)
      }
    })
    it('chat_cloudReturnsTable', 0, async () => {
      const r = await ServiceFactory.getChat().send({ mode: 'cloud', message: '测试', history: [] })
      expect(r.ok).assertTrue()
      if (r.ok) {
        expect(r.value.reply.some(b => b.type === 'table')).assertTrue()
      }
    })
    it('chat_desktopReturnsList', 0, async () => {
      const r = await ServiceFactory.getChat().send({ mode: 'desktop', message: '测试', history: [] })
      expect(r.ok).assertTrue()
      if (r.ok) {
        expect(r.value.reply.some(b => b.type === 'list')).assertTrue()
      }
    })
    it('tasks_emptyList', 0, async () => {
      const r = await ServiceFactory.getTask().listTasks()
      expect(r.ok).assertTrue()
      if (r.ok) {
        expect(r.value.length).assertEqual(0)
      }
    })
  })
}
```

- [ ] **Step 7: 注册套件并运行**

修改 `entry/src/test/List.test.ets`:

```ts
import formatterTest from './Formatter.test'
import modelsTest from './Models.test'
import mockServiceTest from './MockService.test'

export default function testsuite() {
  formatterTest()
  modelsTest()
  mockServiceTest()
}
```

Run: `hvigorw test --mode module -p module=entry@default`
Expected: 全部 PASS(若 Real 文件缺失导致编译失败,先完成 Task 5 Step 1)。

- [ ] **Step 8: 提交**

```bash
git add entry/src/main/ets/services entry/src/test
git commit -m "feat: Mock 服务实现与 ServiceFactory 切换机制"
```

---

### Task 5: HttpClient 与 Real 实现

**Files:**
- Create: `entry/src/main/ets/services/http/HttpClient.ets`
- Create: `entry/src/main/ets/services/real/RealAuthService.ets`
- Create: `entry/src/main/ets/services/real/RealUserService.ets`
- Create: `entry/src/main/ets/services/real/RealChatService.ets`
- Create: `entry/src/main/ets/services/real/RealTaskService.ets`

- [ ] **Step 1: HttpClient(统一超时/Token/错误码)**

创建 `entry/src/main/ets/services/http/HttpClient.ets`:

```ts
import { http } from '@kit.NetworkKit'
import { Constants } from '../../common/constants/Constants'
import { ApiResponse, Result } from '../../common/types/Models'

/** 统一 HTTP 客户端:Token 注入、超时、ApiResponse 解包 */
export class HttpClient {
  private static instance: HttpClient | null = null
  private token: string = ''

  static getInstance(): HttpClient {
    if (!HttpClient.instance) {
      HttpClient.instance = new HttpClient()
    }
    return HttpClient.instance
  }

  setToken(token: string): void {
    this.token = token
  }

  clearToken(): void {
    this.token = ''
  }

  async get<T>(url: string): Promise<Result<T>> {
    return this.request<T>('GET', url, undefined)
  }

  async post<T>(url: string, body: object): Promise<Result<T>> {
    return this.request<T>('POST', url, body)
  }

  private async request<T>(method: 'GET' | 'POST', url: string, body?: object): Promise<Result<T>> {
    const req = http.createHttp()
    try {
      const header: Record<string, string> = { 'Content-Type': 'application/json' }
      if (this.token) {
        header['Authorization'] = `Bearer ${this.token}`
      }
      const resp = await req.request(Constants.BASE_URL + url, {
        method: method === 'POST' ? http.RequestMethod.POST : http.RequestMethod.GET,
        header: header,
        extraData: body ? JSON.stringify(body) : undefined,
        connectTimeout: Constants.TIMEOUT_MS,
        readTimeout: Constants.TIMEOUT_MS,
      })
      const apiResp = JSON.parse(resp.result as string) as ApiResponse<T>
      if (apiResp.code === 0 && apiResp.data !== null) {
        return { ok: true, value: apiResp.data }
      }
      if (apiResp.code === 401) {
        this.clearToken()
        return { ok: false, code: 401, message: '登录已过期,请重新登录' }
      }
      return { ok: false, code: apiResp.code, message: apiResp.message }
    } catch (e) {
      return { ok: false, code: -1, message: '网络异常,请稍后重试' }
    } finally {
      req.destroy()
    }
  }
}
```

- [ ] **Step 2: RealAuthService**

创建 `entry/src/main/ets/services/real/RealAuthService.ets`:

```ts
import { Result } from '../../common/types/Models'
import { HttpClient } from '../http/HttpClient'
import { AuthService, LoginResult } from '../contracts/AuthService'

export class RealAuthService implements AuthService {
  async login(phone: string, code: string): Promise<Result<LoginResult>> {
    const r = await HttpClient.getInstance().post<LoginResult>('/api/v1/auth/login', { phone, code })
    if (r.ok) {
      HttpClient.getInstance().setToken(r.value.token)
    }
    return r
  }

  async oneClickLogin(providerToken: string): Promise<Result<LoginResult>> {
    const r = await HttpClient.getInstance().post<LoginResult>('/api/v1/auth/one-click-login', { providerToken })
    if (r.ok) {
      HttpClient.getInstance().setToken(r.value.token)
    }
    return r
  }

  async logout(): Promise<Result<void>> {
    await HttpClient.getInstance().post<void>('/api/v1/auth/logout', {})
    HttpClient.getInstance().clearToken()
    return { ok: true, value: undefined as void }
  }
}
```

- [ ] **Step 3: RealUserService / RealChatService / RealTaskService**

创建 `entry/src/main/ets/services/real/RealUserService.ets`:

```ts
import { PointsSummary, Result, UserProfile } from '../../common/types/Models'
import { HttpClient } from '../http/HttpClient'
import { UserService } from '../contracts/UserService'

export class RealUserService implements UserService {
  async getProfile(): Promise<Result<UserProfile>> {
    return HttpClient.getInstance().get<UserProfile>('/api/v1/user/profile')
  }

  async getPoints(): Promise<Result<PointsSummary>> {
    return HttpClient.getInstance().get<PointsSummary>('/api/v1/user/points')
  }
}
```

创建 `entry/src/main/ets/services/real/RealChatService.ets`:

```ts
import { ContentBlock, Result } from '../../common/types/Models'
import { HttpClient } from '../http/HttpClient'
import { ChatReply, ChatRequest, ChatService } from '../contracts/ChatService'

export class RealChatService implements ChatService {
  async send(req: ChatRequest): Promise<Result<ChatReply>> {
    const r = await HttpClient.getInstance().post<ChatReply>('/api/v1/chat', req)
    return r
  }
}
```

创建 `entry/src/main/ets/services/real/RealTaskService.ets`:

```ts
import { CloudTask, Result, Workspace } from '../../common/types/Models'
import { HttpClient } from '../http/HttpClient'
import { TaskService } from '../contracts/TaskService'

export class RealTaskService implements TaskService {
  async listWorkspaces(): Promise<Result<Workspace[]>> {
    return HttpClient.getInstance().get<Workspace[]>('/api/v1/workspaces')
  }

  async listTasks(): Promise<Result<CloudTask[]>> {
    return HttpClient.getInstance().get<CloudTask[]>('/api/v1/tasks')
  }
}
```

- [ ] **Step 4: 编译验证 + 提交**

Run: `hvigorw assembleHap --mode module -p module=entry@default -p buildMode=debug`
Expected: BUILD SUCCESSFUL(此时 ServiceFactory 全部引用闭合)。

```bash
git add entry/src/main/ets/services
git commit -m "feat: HttpClient 封装与四个 Real 服务实现"
```

---

### Task 6: MarkdownParser(加粗内联解析)

**Files:**
- Create: `entry/src/main/ets/common/utils/MarkdownParser.ets`
- Create: `entry/src/test/MarkdownParser.test.ets`
- Modify: `entry/src/test/List.test.ets`

- [ ] **Step 1: 写失败测试**

创建 `entry/src/main/ets/common/utils/MarkdownParser.ets`(占位空文件):

```ts
export interface InlinePiece {
  bold: boolean
  text: string
}
```

创建 `entry/src/test/MarkdownParser.test.ets`:

```ts
import { describe, it, expect } from '@ohos/hypium'
import { parseBold } from '../main/ets/common/utils/MarkdownParser'

export default function markdownParserTest() {
  describe('MarkdownParser', () => {
    it('parseBold_simple', 0, () => {
      const r = parseBold('**粗体**')
      expect(r.length).assertEqual(1)
      expect(r[0].bold).assertTrue()
      expect(r[0].text).assertEqual('粗体')
    })
    it('parseBold_mixed', 0, () => {
      const r = parseBold('开头**中间**结尾')
      expect(r.length).assertEqual(3)
      expect(r[0]).assertDeepEquals({ bold: false, text: '开头' })
      expect(r[1]).assertDeepEquals({ bold: true, text: '中间' })
      expect(r[2]).assertDeepEquals({ bold: false, text: '结尾' })
    })
    it('parseBold_noBold', 0, () => {
      const r = parseBold('普通文本')
      expect(r.length).assertEqual(1)
      expect(r[0].bold).assertFalse()
    })
    it('parseBold_unclosed', 0, () => {
      const r = parseBold('未闭合的**标记')
      expect(r.length).assertEqual(1)
      expect(r[0].text).assertEqual('未闭合的**标记')
    })
    it('parseBold_empty', 0, () => {
      const r = parseBold('')
      expect(r.length).assertEqual(0)
    })
    it('parseBold_consecutive', 0, () => {
      const r = parseBold('a**b**c**d**e')
      expect(r.length).assertEqual(5)
    })
  })
}
```

- [ ] **Step 2: 运行测试确认失败**

Run: `hvigorw test --mode module -p module=entry@default`
Expected: FAIL —— `parseBold` 未定义。

- [ ] **Step 3: 实现 parseBold**

覆写 `entry/src/main/ets/common/utils/MarkdownParser.ets`:

```ts
export interface InlinePiece {
  bold: boolean
  text: string
}

/**
 * 解析 **加粗** 内联标记(设计与 AI 回复仅使用此一种内联语法)。
 * 未配对的 ** 视为普通文本;空片段丢弃。
 */
export function parseBold(text: string): InlinePiece[] {
  const parts = text.split(/\*\*(.*?)\*\*/g)
  const out: InlinePiece[] = []
  for (let i = 0; i < parts.length; i++) {
    if (parts[i] === '') {
      continue
    }
    out.push({ bold: i % 2 === 1, text: parts[i] })
  }
  return out
}
```

- [ ] **Step 4: 运行测试确认通过 + 注册 + 提交**

Run: `hvigorw test --mode module -p module=entry@default`
Expected: 6 个用例 PASS。

修改 `entry/src/test/List.test.ets`:

```ts
import formatterTest from './Formatter.test'
import modelsTest from './Models.test'
import mockServiceTest from './MockService.test'
import markdownParserTest from './MarkdownParser.test'

export default function testsuite() {
  formatterTest()
  modelsTest()
  mockServiceTest()
  markdownParserTest()
}
```

```bash
git add entry/src/main/ets/common/utils/MarkdownParser.ets entry/src/test
git commit -m "feat: Markdown 加粗内联解析器(含边界测试)"
```

---

### Task 7: 全局状态 Store(三件套)

**Files:**
- Create: `entry/src/main/ets/store/SessionStore.ets`
- Create: `entry/src/main/ets/store/ChatStore.ets`
- Create: `entry/src/main/ets/store/SettingsStore.ets`
- Create: `entry/src/test/Store.test.ets`
- Modify: `entry/src/test/List.test.ets`

- [ ] **Step 1: 写失败测试**

创建 `entry/src/test/Store.test.ets`:

```ts
import { describe, it, expect } from '@ohos/hypium'
import { sessionStore } from '../main/ets/store/SessionStore'
import { chatStore } from '../main/ets/store/ChatStore'
import { settingsStore } from '../main/ets/store/SettingsStore'

export default function storeTest() {
  describe('Stores', () => {
    it('session_loginSetsState', 0, () => {
      sessionStore.login({ token: 't1', profile: { nickname: '苜蓿', phone: '150****5831', level: '体验版' } })
      expect(sessionStore.isLoggedIn).assertTrue()
      expect(sessionStore.profile?.nickname).assertEqual('苜蓿')
      expect(sessionStore.token).assertEqual('t1')
    })
    it('session_logoutClearsState', 0, () => {
      sessionStore.logout()
      expect(sessionStore.isLoggedIn).assertFalse()
      expect(sessionStore.profile).assertNull()
      expect(sessionStore.points).assertNull()
    })
    it('chat_sendAppendsThinkingThenDone', 0, async () => {
      chatStore.reset()
      await chatStore.send('帮我查一下')
      expect(chatStore.messages.length).assertEqual(2)
      expect(chatStore.messages[0].role).assertEqual('user')
      expect(chatStore.messages[1].role).assertEqual('assistant')
      expect(chatStore.messages[1].status).assertEqual('done')
      expect(chatStore.sending).assertFalse()
    })
    it('chat_modeSwitch', 0, () => {
      chatStore.mode = 'desktop'
      expect(chatStore.mode).assertEqual('desktop')
      chatStore.mode = 'cloud'
    })
    it('settings_themeSwitch', 0, () => {
      settingsStore.setTheme('dark')
      expect(settingsStore.theme).assertEqual('dark')
      settingsStore.setTheme('system')
    })
  })
}
```

- [ ] **Step 2: 运行测试确认失败**

Run: `hvigorw test --mode module -p module=entry@default`
Expected: FAIL —— Store 模块不存在。

- [ ] **Step 3: SessionStore**

创建 `entry/src/main/ets/store/SessionStore.ets`:

```ts
import { ObservedV2, Trace } from '@kit.ArkUI'
import { PointsSummary, UserProfile } from '../common/types/Models'
import { LoginResult } from '../services/contracts/AuthService'
import { ServiceFactory } from '../services/ServiceFactory'

/** 登录态与用户数据(全局单例) */
@ObservedV2
export class SessionStore {
  @Trace isLoggedIn: boolean = false
  @Trace profile: UserProfile | null = null
  @Trace points: PointsSummary | null = null
  token: string = ''

  login(result: LoginResult): void {
    this.token = result.token
    this.profile = result.profile
    this.isLoggedIn = true
  }

  logout(): void {
    this.token = ''
    this.profile = null
    this.points = null
    this.isLoggedIn = false
  }

  /** 刷新积分(侧边栏/设置页进入时调用) */
  async refreshPoints(): Promise<void> {
    const r = await ServiceFactory.getUser().getPoints()
    if (r.ok) {
      this.points = r.value
    }
  }
}

export const sessionStore = new SessionStore()
```

- [ ] **Step 4: ChatStore(含 send 完整流转:user → thinking → done)**

创建 `entry/src/main/ets/store/ChatStore.ets`:

```ts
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
```

- [ ] **Step 5: SettingsStore(主题三态)**

创建 `entry/src/main/ets/store/SettingsStore.ets`:

```ts
import { ObservedV2, Trace } from '@kit.ArkUI'

export type ThemeMode = 'system' | 'light' | 'dark'

/** 显示偏好(全局单例);持久化与 colorMode 应用在页面层完成 */
@ObservedV2
export class SettingsStore {
  @Trace theme: ThemeMode = 'system'
  language: string = 'system'
  fontScale: number = 1

  setTheme(mode: ThemeMode): void {
    this.theme = mode
  }
}

export const settingsStore = new SettingsStore()
```

- [ ] **Step 6: 运行测试 + 注册 + 提交**

Run: `hvigorw test --mode module -p module=entry@default`
Expected: 5 个用例 PASS(注意 `chat_sendAppendsThinkingThenDone` 含 1.8s Mock 延迟,属预期耗时)。

修改 `entry/src/test/List.test.ets`:

```ts
import formatterTest from './Formatter.test'
import modelsTest from './Models.test'
import mockServiceTest from './MockService.test'
import markdownParserTest from './MarkdownParser.test'
import storeTest from './Store.test'

export default function testsuite() {
  formatterTest()
  modelsTest()
  mockServiceTest()
  markdownParserTest()
  storeTest()
}
```

```bash
git add entry/src/main/ets/store entry/src/test
git commit -m "feat: 全局状态 Store(Session/Chat/Settings)"
```

---

### Task 8: 主题应用与持久化

**Files:**
- Create: `entry/src/main/ets/common/theme/ThemeManager.ets`
- Modify: `entry/src/main/ets/entryability/EntryAbility.ets`

- [ ] **Step 1: ThemeManager(theme → colorMode 映射)**

创建 `entry/src/main/ets/common/theme/ThemeManager.ets`:

```ts
import { common } from '@kit.AbilityKit'
import { ConfigurationConstant } from '@kit.AbilityKit'
import { preferences } from '@kit.ArkData'
import { Constants } from '../constants/Constants'
import { ThemeMode } from '../../store/SettingsStore'

/** 主题管理:应用 colorMode + 偏好持久化 */
export class ThemeManager {
  /** ThemeMode 映射到系统 ColorMode */
  static toColorMode(mode: ThemeMode): ConfigurationConstant.ColorMode {
    switch (mode) {
      case 'light':
        return ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT
      case 'dark':
        return ConfigurationConstant.ColorMode.COLOR_MODE_DARK
      default:
        return ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET
    }
  }

  /** 应用主题到应用级 colorMode(dark 资源随系统生效) */
  static apply(ctx: common.Context, mode: ThemeMode): void {
    const appCtx = ctx.applicationContext
    const target = ThemeManager.toColorMode(mode)
    if (appCtx.getColorMode() !== target) {
      appCtx.setColorMode(target)
    }
  }

  /** 读取持久化主题(默认跟随系统) */
  static load(ctx: common.Context): ThemeMode {
    const prefs = preferences.getPreferencesSync(ctx, { name: Constants.PREFS_NAME })
    const saved = prefs.getSync(Constants.KEY_THEME, 'system') as string
    return saved === 'light' || saved === 'dark' ? saved : 'system'
  }

  /** 持久化主题选择 */
  static save(ctx: common.Context, mode: ThemeMode): void {
    const prefs = preferences.getPreferencesSync(ctx, { name: Constants.PREFS_NAME })
    prefs.putSync(Constants.KEY_THEME, mode)
    prefs.flush()
  }
}
```

- [ ] **Step 2: 启动时应用持久化主题(EntryAbility)**

修改 `entry/src/main/ets/entryability/EntryAbility.ets`:

```ts
import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit'
import { window } from '@kit.ArkUI'
import { ThemeManager } from '../common/theme/ThemeManager'
import { settingsStore } from '../store/SettingsStore'

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    // 恢复上次主题选择并应用(默认跟随系统)
    settingsStore.setTheme(ThemeManager.load(this.context))
    ThemeManager.apply(this.context, settingsStore.theme)

    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        console.error(`Failed to load the content. Cause: ${JSON.stringify(err)}`)
        return
      }
      console.info('Succeeded in loading the content.')
    })
  }

  onWindowStageDestroy(): void {
  }

  onForeground(): void {
  }

  onBackground(): void {
  }
}
```

- [ ] **Step 3: 编译验证 + 提交**

Run: `hvigorw assembleHap --mode module -p module=entry@default -p buildMode=debug`
Expected: BUILD SUCCESSFUL。

```bash
git add entry/src/main/ets
git commit -m "feat: 主题管理(深浅色映射/持久化/启动应用)"
```

---

### Task 9: 图形资源与基础组件(第一批)

**Files:**
- Create: `entry/src/main/resources/base/media/robot_mascot.svg`
- Create: `entry/src/main/resources/base/media/icon_wechat.svg`
- Create: `entry/src/main/resources/base/media/icon_qq.svg`
- Create: `entry/src/main/resources/base/media/icon_enterprise.svg`
- Create: `entry/src/main/resources/base/media/icon_more.svg`
- Create: `entry/src/main/ets/components/RobotMascot.ets`
- Create: `entry/src/main/ets/components/SocialLoginIcons.ets`
- Create: `entry/src/main/ets/components/SegmentedControl.ets`
- Create: `entry/src/main/ets/components/LoadingOverlay.ets`
- Create: `entry/src/main/ets/components/AgreementModal.ets`

- [ ] **Step 1: 吉祥物 SVG(设计稿原图,裁剪 viewBox 至 200x220)**

创建 `entry/src/main/resources/base/media/robot_mascot.svg`:

```svg
<svg width="200" height="220" viewBox="0 0 200 220" fill="none" xmlns="http://www.w3.org/2000/svg">
  <ellipse cx="100" cy="185" rx="48" ry="22" fill="#d1d5db" opacity="0.4"/>
  <rect x="62" y="130" width="76" height="60" rx="14" fill="#e5e7eb"/>
  <rect x="70" y="138" width="60" height="44" rx="10" fill="#d1d5db"/>
  <rect x="38" y="132" width="26" height="40" rx="13" fill="#d1d5db"/>
  <ellipse cx="51" cy="172" rx="13" ry="10" fill="#9ca3af"/>
  <rect x="136" y="132" width="26" height="40" rx="13" fill="#d1d5db"/>
  <ellipse cx="149" cy="172" rx="13" ry="10" fill="#9ca3af"/>
  <rect x="44" y="166" width="112" height="6" rx="3" fill="#6b7280"/>
  <rect x="50" y="155" width="100" height="14" rx="4" fill="#374151"/>
  <rect x="54" y="158" width="92" height="8" rx="2" fill="#1f2937"/>
  <rect x="88" y="110" width="24" height="24" rx="6" fill="#d1d5db"/>
  <rect x="52" y="48" width="96" height="76" rx="28" fill="#e5e7eb"/>
  <polygon points="60,52 48,28 76,44" fill="#d1d5db"/>
  <polygon points="140,52 152,28 124,44" fill="#d1d5db"/>
  <polygon points="62,50 52,32 74,46" fill="#9ca3af" opacity="0.4"/>
  <polygon points="138,50 148,32 126,46" fill="#9ca3af" opacity="0.4"/>
  <path d="M52 80 Q52 42 100 42 Q148 42 148 80" stroke="#6b7280" stroke-width="5" fill="none" stroke-linecap="round"/>
  <rect x="40" y="76" width="14" height="22" rx="7" fill="#4b5563"/>
  <rect x="146" y="76" width="14" height="22" rx="7" fill="#4b5563"/>
  <rect x="66" y="70" width="68" height="38" rx="14" fill="#1f2937"/>
  <rect x="70" y="74" width="60" height="30" rx="11" fill="#111827"/>
  <rect x="79" y="81" width="16" height="16" rx="4" fill="#14b8a6"/>
  <rect x="105" y="81" width="16" height="16" rx="4" fill="#14b8a6"/>
  <rect x="82" y="84" width="10" height="10" rx="3" fill="#5eead4"/>
  <rect x="108" y="84" width="10" height="10" rx="3" fill="#5eead4"/>
  <rect x="85" y="87" width="4" height="4" rx="1" fill="white" opacity="0.6"/>
  <rect x="111" y="87" width="4" height="4" rx="1" fill="white" opacity="0.6"/>
</svg>
```

- [ ] **Step 2: 社交图标 SVG(设计稿原图)**

创建 `entry/src/main/resources/base/media/icon_wechat.svg`:

```svg
<svg width="30" height="30" viewBox="0 0 30 30" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M15 5C9.48 5 5 9.36 5 14.5c0 2.6 1.1 4.94 2.88 6.62l-.7 2.38 2.6-1.3c.8.2 1.64.3 2.52.3 5.52 0 10-4.36 10-8.5S20.52 5 15 5z" fill="#4CAF50"/>
  <circle cx="11.5" cy="14" r="1.4" fill="white"/>
  <circle cx="15.5" cy="14" r="1.4" fill="white"/>
  <circle cx="19.5" cy="14" r="1.4" fill="white"/>
  <ellipse cx="21.5" cy="11" rx="5.5" ry="4.2" fill="#81C784"/>
  <circle cx="19.8" cy="11" r="1" fill="white"/>
  <circle cx="23" cy="11" r="1" fill="white"/>
</svg>
```

创建 `entry/src/main/resources/base/media/icon_qq.svg`:

```svg
<svg width="30" height="30" viewBox="0 0 30 30" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M15 3.5C9.75 3.5 5.5 8 5.5 13.5c0 3.1 1.1 5.9 2.9 7.9-.3.9-1 2-1.6 2.4 1.4.2 3.1-.4 4.3-1.3.82.22 1.67.5 2.6.5h2.6c.93 0 1.78-.28 2.6-.5 1.2.9 2.9 1.5 4.3 1.3-.6-.4-1.3-1.5-1.6-2.4 1.8-2 2.9-4.8 2.9-7.9 0-5.5-4.25-10-9.5-10z" fill="#12B7F5"/>
  <ellipse cx="11" cy="24.5" rx="2.8" ry="1.2" fill="#12B7F5" opacity="0.7"/>
  <ellipse cx="19" cy="24.5" rx="2.8" ry="1.2" fill="#12B7F5" opacity="0.7"/>
  <circle cx="12" cy="14" r="1.8" fill="white"/>
  <circle cx="18" cy="14" r="1.8" fill="white"/>
  <circle cx="12" cy="14" r="0.7" fill="#1a1a1a"/>
  <circle cx="18" cy="14" r="0.7" fill="#1a1a1a"/>
</svg>
```

创建 `entry/src/main/resources/base/media/icon_enterprise.svg`:

```svg
<svg width="30" height="30" viewBox="0 0 30 30" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M6 11a2.5 2.5 0 012.5-2.5h13A2.5 2.5 0 0124 11v11a2.5 2.5 0 01-2.5 2.5h-13A2.5 2.5 0 016 22V11z" stroke="#6b7280" stroke-width="1.5" fill="none"/>
  <path d="M11 8.5V7a1.5 1.5 0 011.5-1.5h5A1.5 1.5 0 0119 7v1.5" stroke="#6b7280" stroke-width="1.5"/>
  <path d="M6 15.5h18" stroke="#6b7280" stroke-width="1.3"/>
  <rect x="12" y="18" width="6" height="1.5" rx="0.75" fill="#6b7280"/>
</svg>
```

创建 `entry/src/main/resources/base/media/icon_more.svg`:

```svg
<svg width="30" height="30" viewBox="0 0 30 30" fill="none" xmlns="http://www.w3.org/2000/svg">
  <circle cx="9.5" cy="15" r="2" fill="#6B7280"/>
  <circle cx="15" cy="15" r="2" fill="#6B7280"/>
  <circle cx="20.5" cy="15" r="2" fill="#6B7280"/>
</svg>
```

- [ ] **Step 3: RobotMascot 组件(2 种尺寸)**

创建 `entry/src/main/ets/components/RobotMascot.ets`:

```ts
/** 吉祥物:登录页 208 宽,其余页面 176 宽 */
@Component
export struct RobotMascot {
  @Prop large: boolean = false

  build() {
    Image($r('app.media.robot_mascot'))
      .width(this.large ? 208 : 176)
      .height(this.large ? 229 : 194)
      .objectFit(ImageFit.Contain)
  }
}
```

- [ ] **Step 4: SocialLoginIcons 组件**

创建 `entry/src/main/ets/components/SocialLoginIcons.ets`:

```ts
export interface SocialEntry {
  key: string
  label: string
  icon: Resource
}

/** 社交登录入口(微信/QQ/企业版/其他) */
export const SOCIAL_ENTRIES: SocialEntry[] = [
  { key: 'wechat', label: '微信', icon: $r('app.media.icon_wechat') },
  { key: 'qq', label: 'QQ', icon: $r('app.media.icon_qq') },
  { key: 'enterprise', label: '企业版', icon: $r('app.media.icon_enterprise') },
  { key: 'more', label: '其他', icon: $r('app.media.icon_more') },
]

@Component
export struct SocialLoginIcons {
  onTap: (key: string) => void = () => {}

  build() {
    Row() {
      ForEach(SOCIAL_ENTRIES, (entry: SocialEntry) => {
        Column({ space: 8 }) {
          Button() {
            Image(entry.icon).width(30).height(30)
          }
          .type(ButtonType.Circle)
          .width(64)
          .height(64)
          .backgroundColor($r('app.color.card_sub'))
          .onClick(() => this.onTap(entry.key))

          Text(entry.label)
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'))
        }
        .layoutWeight(1)
      }, (entry: SocialEntry) => entry.key)
    }
    .width('100%')
  }
}
```

- [ ] **Step 5: SegmentedControl 分段控件**

创建 `entry/src/main/ets/components/SegmentedControl.ets`:

```ts
/** 双段分段控件(云端工作/连接电脑;侧边栏云端工作/连接电脑) */
@Component
export struct SegmentedControl {
  @Prop options: string[] = []
  @Prop index: number = 0
  onSelect: (index: number) => void = () => {}

  @Builder
  Segment(label: string, i: number) {
    Text(label)
      .fontSize(15)
      .fontWeight(i === this.index ? FontWeight.Medium : FontWeight.Normal)
      .fontColor(i === this.index ? $r('app.color.text_primary') : $r('app.color.text_tertiary'))
      .textAlign(TextAlign.Center)
      .height(44)
      .width('100%')
      .backgroundColor(i === this.index ? $r('app.color.card') : Color.Transparent)
      .borderRadius(12)
      .shadow(i === this.index ? { radius: 4, color: 'rgba(0,0,0,0.1)', offsetY: 1 } : { radius: 0 })
      .onClick(() => this.onSelect(i))
  }

  build() {
    Row() {
      ForEach(this.options, (label: string, i: number) => {
        this.Segment(label, i)
      }, (label: string, i: number) => `${label}-${i}`)
    }
    .padding(4)
    .borderRadius(16)
    .backgroundColor($r('app.color.card_sub'))
  }
}
```

- [ ] **Step 6: LoadingOverlay 遮罩**

创建 `entry/src/main/ets/components/LoadingOverlay.ets`:

```ts
/** 白色毛玻璃遮罩 + 转圈 + "正在验证…" */
@Component
export struct LoadingOverlay {
  @Prop visible: boolean = false

  build() {
    Stack() {
      if (this.visible) {
        Column({ space: 16 }) {
          LoadingProgress()
            .width(40)
            .height(40)
            .color($r('app.color.primary'))
          Text('正在验证…')
            .fontSize(14)
            .fontColor($r('app.color.text_tertiary'))
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor('rgba(255,255,255,0.85)')
      }
    }
    .width('100%')
    .height('100%')
    .hitTestBehavior(this.visible ? HitTestMode.Block : HitTestMode.None)
  }
}
```

- [ ] **Step 7: AgreementModal 协议弹窗**

创建 `entry/src/main/ets/components/AgreementModal.ets`:

```ts
/** 协议弹窗:同意并登录 / 不同意 */
@Component
export struct AgreementModal {
  @Prop visible: boolean = false
  onAgree: () => void = () => {}
  onDisagree: () => void = () => {}

  build() {
    if (this.visible) {
      Stack() {
        Column({ space: 20 }) {
          Text('同意协议与隐私保护')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_primary'))
          Text('已阅读并同意《服务协议》和《隐私政策》')
            .fontSize(14)
            .fontColor($r('app.color.text_secondary'))
            .textAlign(TextAlign.Center)
          Column({ space: 12 }) {
            Button('同意并登录')
              .width('100%')
              .height(56)
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .backgroundColor($r('app.color.primary'))
              .fontColor($r('app.color.card'))
              .borderRadius(16)
              .onClick(() => this.onAgree())
            Button('不同意')
              .width('100%')
              .height(56)
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .backgroundColor($r('app.color.card_sub'))
              .fontColor($r('app.color.text_secondary'))
              .borderRadius(16)
              .onClick(() => this.onDisagree())
          }
          .width('100%')
        }
        .padding({ left: 24, right: 24, top: 32, bottom: 24 })
        .borderRadius(24)
        .backgroundColor($r('app.color.card'))
      }
      .width('100%')
      .height('100%')
      .backgroundColor('rgba(0,0,0,0.4)')
      .justifyContent(FlexAlign.Center)
      .padding({ left: 16, right: 16 })
      .onClick(() => this.onDisagree())
    }
  }
}
```

- [ ] **Step 8: 编译验证 + 提交**

Run: `hvigorw assembleHap --mode module -p module=entry@default -p buildMode=debug`
Expected: BUILD SUCCESSFUL(注:Step 3 引用了 `MascotSize`,若未建则删除该 import,直接内联 208/176 常量即可)。

```bash
git add entry/src/main/resources/base/media entry/src/main/ets/components
git commit -m "feat: 吉祥物/社交图标资源与基础组件(分段控件/遮罩/协议弹窗)"
```

---

### Task 10: 内容组件(第二批)

**Files:**
- Create: `entry/src/main/ets/components/ChatBubble.ets`
- Create: `entry/src/main/ets/components/DataTable.ets`
- Create: `entry/src/main/ets/components/MarkdownBlock.ets`
- Create: `entry/src/main/ets/components/TaskSheet.ets`

- [ ] **Step 1: ChatBubble 气泡**

创建 `entry/src/main/ets/components/ChatBubble.ets`:

```ts
/** 用户气泡:右对齐灰底圆角 */
@Component
export struct ChatBubble {
  @Prop text: string = ''

  build() {
    Row() {
      Text(this.text)
        .fontSize(15)
        .fontColor($r('app.color.text_primary'))
        .lineHeight(22)
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })
        .backgroundColor($r('app.color.card_sub'))
        .borderRadius({ topLeft: 16, topRight: 16, bottomLeft: 16, bottomRight: 6 })
        .constraintSize({ maxWidth: '82%' })
    }
    .width('100%')
    .justifyContent(FlexAlign.End)
  }
}
```

- [ ] **Step 2: MarkdownBlock(4 种 block 渲染 + 加粗内联)**

创建 `entry/src/main/ets/components/MarkdownBlock.ets`:

```ts
import { ContentBlock } from '../common/types/Models'
import { parseBold, InlinePiece } from '../common/utils/MarkdownParser'
import { Spacing } from '../common/theme/Theme'
import { DataTable } from './DataTable'

/** AI 回复内容渲染:text/heading/table/list,内联 **加粗** */
@Component
export struct MarkdownBlock {
  @Prop blocks: ContentBlock[] = []

  @Builder
  InlineBold(text: string) {
    ForEach(parseBold(text), (piece: InlinePiece) => {
      Text(piece.text)
        .fontSize(15)
        .fontWeight(piece.bold ? FontWeight.Bold : FontWeight.Normal)
        .fontColor($r('app.color.text_primary'))
    }, (piece: InlinePiece, i: number) => `${i}-${piece.text}`)
  }

  @Builder
  BlockItem(block: ContentBlock) {
    if (block.type === 'text') {
      Row() {
        this.InlineBold(block.content)
      }
      .alignItems(VerticalAlign.Top)
      .constraintSize({ maxWidth: '100%' })
      .margin({ bottom: Spacing.M })
    } else if (block.type === 'heading') {
      Text(block.content)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .margin({ bottom: Spacing.M })
    } else if (block.type === 'list') {
      Column() {
        ForEach(block.items, (item: string) => {
          Row({ space: 8 }) {
            Circle()
              .width(6)
              .height(6)
              .fill($r('app.color.text_secondary'))
              .margin({ top: 8 })
            Row() {
              this.InlineBold(item)
            }
            .alignItems(VerticalAlign.Top)
            .layoutWeight(1)
          }
          .alignItems(VerticalAlign.Top)
          .margin({ bottom: Spacing.M })
        }, (item: string, i: number) => `${i}-${item}`)
      }
    } else if (block.type === 'table') {
      DataTable({ headers: block.headers, rows: block.rows })
        .margin({ bottom: Spacing.M })
    }
  }

  build() {
    Column() {
      ForEach(this.blocks, (block: ContentBlock, i: number) => {
        this.BlockItem(block)
      }, (block: ContentBlock, i: number) => `${i}-${block.type}`)
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
  }
}
```

- [ ] **Step 3: DataTable 表格卡片**

创建 `entry/src/main/ets/components/DataTable.ets`:

```ts
/** 表格卡片:表头 + 行,带工具条(复制/下载等,本期占位) */
@Component
export struct DataTable {
  @Prop headers: string[] = []
  @Prop rows: string[][] = []

  build() {
    Column() {
      // 工具条
      Row() {
        Text('表格')
          .fontSize(14)
          .fontWeight(FontWeight.Semibold)
          .fontColor($r('app.color.text_primary'))
          .layoutWeight(1)
        Text('⧉').fontSize(16).fontColor($r('app.color.text_tertiary')).margin({ right: 16 })
        Text('⇪').fontSize(16).fontColor($r('app.color.text_tertiary')).margin({ right: 16 })
        Text('⇣').fontSize(16).fontColor($r('app.color.text_tertiary'))
      }
      .width('100%')
      .padding({ left: 12, right: 12, top: 10, bottom: 10 })
      .border({ width: { bottom: 1 }, color: $r('app.color.divider') })

      // 表头
      Row() {
        ForEach(this.headers, (h: string) => {
          Text(h)
            .fontSize(14)
            .fontWeight(FontWeight.Semibold)
            .fontColor($r('app.color.text_primary'))
            .layoutWeight(1)
            .textAlign(TextAlign.Start)
        }, (h: string, i: number) => `h-${i}`)
      }
      .width('100%')
      .padding({ left: 12, right: 12, top: 10, bottom: 10 })
      .border({ width: { bottom: 1 }, color: $r('app.color.divider') })

      // 数据行
      ForEach(this.rows, (row: string[], ri: number) => {
        Row() {
          ForEach(row, (cell: string, ci: number) => {
            Text(cell)
              .fontSize(14)
              .fontWeight(ci === 0 ? FontWeight.Semibold : FontWeight.Normal)
              .fontColor($r('app.color.text_primary'))
              .layoutWeight(1)
              .textAlign(TextAlign.Start)
          }, (cell: string, ci: number) => `c-${ci}`)
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 10, bottom: 10 })
        .border({
          width: ri < this.rows.length - 1 ? { bottom: 1 } : 0,
          color: $r('app.color.divider'),
        })
      }, (row: string[], ri: number) => `r-${ri}`)
    }
    .width('100%')
    .borderRadius(16)
    .border({ width: 1, color: $r('app.color.divider') })
    .backgroundColor($r('app.color.card'))
    .clip(true)
  }
}
```

- [ ] **Step 4: TaskSheet 工作空间选择(bindSheet 内容)**

创建 `entry/src/main/ets/components/TaskSheet.ets`:

```ts
import { Workspace } from '../common/types/Models'
import { Spacing } from '../common/theme/Theme'

/** 工作空间选择面板(bindSheet 的 builder 内容) */
@Component
export struct TaskSheet {
  @Prop workspaces: Workspace[] = []
  @Prop selectedId: string = ''
  onSelect: (ws: Workspace) => void = () => {}

  @Builder
  WsRow(ws: Workspace, isSection: boolean) {
    Row({ space: 12 }) {
      if (isSection) {
        Text('🗂').fontSize(18)
      } else {
        Text('📄').fontSize(18)
      }
      Column({ space: 2 }) {
        Text(ws.name)
          .fontSize(16)
          .fontWeight(ws.id === this.selectedId ? FontWeight.Semibold : FontWeight.Normal)
          .fontColor(ws.id === this.selectedId ? $r('app.color.accent') : $r('app.color.text_primary'))
        if (ws.device) {
          Text(ws.device).fontSize(12).fontColor($r('app.color.text_tertiary'))
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      if (ws.id === this.selectedId) {
        Text('✓')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.accent'))
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
    .borderRadius(16)
    .backgroundColor(ws.id === this.selectedId ? $r('app.color.accent_soft') : Color.Transparent)
    .onClick(() => this.onSelect(ws))
  }

  build() {
    Column({ space: 4 }) {
      Text('选择工作空间')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .margin({ bottom: 4 })
      Text(`新会话归入哪个列表 · ${this.workspaces[0]?.device ?? ''}`)
        .fontSize(14)
        .fontColor($r('app.color.text_tertiary'))
        .margin({ bottom: Spacing.L })

      ForEach(this.workspaces, (ws: Workspace) => {
        this.WsRow(ws, false)
      }, (ws: Workspace) => ws.id)
    }
    .padding({ left: 20, right: 20, top: 24, bottom: 32 })
    .alignItems(HorizontalAlign.Start)
  }
}
```

- [ ] **Step 5: 编译验证 + 提交**

Run: `hvigorw assembleHap --mode module -p module=entry@default -p buildMode=debug`
Expected: BUILD SUCCESSFUL。

```bash
git add entry/src/main/ets/components
git commit -m "feat: 内容组件(气泡/Markdown 渲染/表格卡片/工作空间面板)"
```

---

### Task 11: 导航骨架与登录链路(欢迎/登录/一键登录)

**Files:**
- Modify: `entry/src/main/ets/pages/Index.ets`(重写为导航根)
- Create: `entry/src/main/ets/pages/WelcomePage.ets`
- Create: `entry/src/main/ets/pages/LoginPage.ets`
- Create: `entry/src/main/ets/pages/OneClickLoginPage.ets`

- [ ] **Step 1: 导航根(Index.ets 重写)**

覆写 `entry/src/main/ets/pages/Index.ets`:

```ts
import { NavPathStack } from '@kit.ArkUI'
import { sessionStore } from '../store/SessionStore'
import { WelcomePage } from './WelcomePage'
import { LoginPage } from './LoginPage'
import { OneClickLoginPage } from './OneClickLoginPage'
import { HomePage } from './HomePage'
import { ChatPage, ChatPageParams } from './ChatPage'
import { SettingsPage } from './SettingsPage'
import { AccountSettingsPage } from './AccountSettingsPage'

/** 导航根:路由注册 + 欢迎页遮罩 */
@Entry
@Component
struct Index {
  pathStack: NavPathStack = new NavPathStack()
  @State showWelcome: boolean = true

  @Builder
  pageMap(name: string, param: object) {
    if (name === 'login') {
      LoginPage({ pathStack: this.pathStack })
    } else if (name === 'oneClickLogin') {
      OneClickLoginPage({ pathStack: this.pathStack })
    } else if (name === 'home') {
      HomePage({ pathStack: this.pathStack })
    } else if (name === 'chat') {
      ChatPage({ pathStack: this.pathStack, params: param as ChatPageParams })
    } else if (name === 'settings') {
      SettingsPage({ pathStack: this.pathStack })
    } else if (name === 'accountSettings') {
      AccountSettingsPage({ pathStack: this.pathStack })
    }
  }

  /** 欢迎页结束后的登录态分流 */
  afterWelcome(): void {
    if (sessionStore.isLoggedIn) {
      this.pathStack.pushPathByName('home', null)
    } else {
      this.pathStack.pushPathByName('login', null)
    }
  }

  build() {
    Stack() {
      Navigation(this.pathStack) {
        Column().width('100%').height('100%')
      }
      .mode(NavigationMode.Stack)
      .hideTitleBar(true)
      .navDestination(this.pageMap)

      if (this.showWelcome) {
        WelcomePage({
          onDone: () => {
            this.showWelcome = false
            this.afterWelcome()
          },
        })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.bg'))
  }
}
```

- [ ] **Step 2: WelcomePage(进度条 2.6s + 跳过)**

创建 `entry/src/main/ets/pages/WelcomePage.ets`:

```ts
import { RobotMascot } from '../components/RobotMascot'
import { Spacing } from '../common/theme/Theme'

interface Feature {
  emoji: string
  text: string
}

const FEATURES: Feature[] = [
  { emoji: '🖥️', text: '幻灯片一键生成' },
  { emoji: '🎬', text: 'AI 视频创作' },
  { emoji: '🔍', text: '深度研究助手' },
]

/** 欢迎页:2.6s 进度条自动进入,可跳过 */
@Component
export struct WelcomePage {
  onDone: () => void = () => {}
  @State progress: number = 0
  @State entered: boolean = false
  @State leaving: boolean = false
  private timer: number = -1

  aboutToAppear(): void {
    setTimeout(() => {
      this.entered = true
      this.startProgress()
    }, 60)
  }

  startProgress(): void {
    const start = Date.now()
    const duration = 2600
    this.timer = setInterval(() => {
      const pct = Math.min((Date.now() - start) / duration, 1)
      this.progress = pct
      if (pct >= 1) {
        clearInterval(this.timer)
        this.finish()
      }
    }, 16)
  }

  finish(): void {
    if (this.leaving) {
      return
    }
    this.leaving = true
    setTimeout(() => this.onDone(), 420)
  }

  aboutToDisappear(): void {
    if (this.timer >= 0) {
      clearInterval(this.timer)
    }
  }

  build() {
    Column() {
      Blank()

      // 中心内容
      Column({ space: Spacing.XL }) {
        RobotMascot({ large: false })
        Text('WorkBuddy')
          .fontSize(36)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
        Text('你的 AI 工作伙伴')
          .fontSize(16)
          .fontColor($r('app.color.text_tertiary'))
        Column({ space: 12 }) {
          ForEach(FEATURES, (f: Feature, i: number) => {
            Row({ space: 12 }) {
              Text(f.emoji).fontSize(20)
              Text(f.text)
                .fontSize(14)
                .fontColor($r('app.color.text_primary'))
              Text('›')
                .fontSize(16)
                .fontColor($r('app.color.text_tertiary'))
                .layoutWeight(1)
                .textAlign(TextAlign.End)
            }
            .width('100%')
            .padding(16)
            .borderRadius(16)
            .backgroundColor($r('app.color.card_sub'))
            .opacity(this.entered ? 1 : 0)
            .translate({ x: this.entered ? 0 : -16 })
            .animation({ duration: 500, delay: 200 + i * 100, curve: Curve.EaseOut })
          }, (f: Feature) => f.text)
        }
        .width('100%')
      }
      .width('100%')
      .padding({ left: 32, right: 32 })
      .opacity(this.entered ? 1 : 0)
      .translate({ y: this.entered ? 0 : 24 })
      .animation({ duration: 600, curve: Curve.EaseOut })

      // 底部:进度条 + 跳过
      Column({ space: 20 }) {
        Progress({ value: this.progress * 100, total: 100, type: ProgressType.Linear })
          .width('100%')
          .height(2)
          .color($r('app.color.primary'))
          .backgroundColor('rgba(0,0,0,0.08)')
        Text('跳过')
          .fontSize(14)
          .fontColor($r('app.color.text_tertiary'))
          .onClick(() => this.finish())
      }
      .width('100%')
      .padding({ left: 32, right: 32, bottom: 48 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.card'))
    .opacity(this.leaving ? 0 : 1)
    .scale({ x: this.leaving ? 1.04 : 1, y: this.leaving ? 1.04 : 1 })
    .animation({ duration: 420, curve: Curve.EaseOut })
  }
}
```

- [ ] **Step 3: LoginPage(轮播副标题 + 协议弹窗 + 社交入口)**

创建 `entry/src/main/ets/pages/LoginPage.ets`:

```ts
import { NavPathStack } from '@kit.ArkUI'
import { RobotMascot } from '../components/RobotMascot'
import { SocialLoginIcons } from '../components/SocialLoginIcons'
import { AgreementModal } from '../components/AgreementModal'
import { LoadingOverlay } from '../components/LoadingOverlay'

const SUBTITLES: string[] = ['做幻灯片', '生成视频', '深度研究', '写代码', '做报告']

/** 登录页:手机号登录 + 社交登录 + 协议确认 */
@Component
export struct LoginPage {
  pathStack: NavPathStack = new NavPathStack()
  @State agreed: boolean = false
  @State showAgreement: boolean = false
  @State loading: boolean = false
  @State subtitleIndex: number = 0
  @State subtitleVisible: boolean = true
  private timer: number = -1

  aboutToAppear(): void {
    this.timer = setInterval(() => {
      this.subtitleVisible = false
      setTimeout(() => {
        this.subtitleIndex = (this.subtitleIndex + 1) % SUBTITLES.length
        this.subtitleVisible = true
      }, 300)
    }, 2200)
  }

  aboutToDisappear(): void {
    if (this.timer >= 0) {
      clearInterval(this.timer)
    }
  }

  /** 登录入口:未勾选协议先弹协议窗 */
  handleLogin(): void {
    if (!this.agreed) {
      this.showAgreement = true
      return
    }
    this.pathStack.pushPathByName('oneClickLogin', null)
  }

  handleAgree(): void {
    this.showAgreement = false
    this.agreed = true
    this.loading = true
    setTimeout(() => {
      this.loading = false
      this.pathStack.pushPathByName('oneClickLogin', null)
    }, 1600)
  }

  build() {
    NavDestination() {
      Stack() {
        Column() {
          Blank()
          Column({ space: 16 }) {
            RobotMascot({ large: false })
            Text('WorkBuddy,我帮你')
              .fontSize(28)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
            Text(SUBTITLES[this.subtitleIndex])
              .fontSize(16)
              .fontColor($r('app.color.text_tertiary'))
              .opacity(this.subtitleVisible ? 1 : 0)
              .translate({ y: this.subtitleVisible ? 0 : 6 })
              .animation({ duration: 300 })
          }
          Blank()

          // 登录按钮
          Button('手机号登录')
            .width('100%')
            .height(56)
            .fontSize(18)
            .fontWeight(FontWeight.Semibold)
            .backgroundColor($r('app.color.primary'))
            .fontColor($r('app.color.card'))
            .borderRadius(16)
            .onClick(() => this.handleLogin())
            .margin({ bottom: 24 })

          SocialLoginIcons({ onTap: () => this.handleLogin() })

          // 协议勾选(服务协议/隐私政策为加粗下划线 Span,与设计一致)
          Row({ space: 8 }) {
            Button() {
              if (this.agreed) {
                Text('✓').fontSize(10).fontColor(Color.White)
              }
            }
            .type(ButtonType.Circle)
            .width(20)
            .height(20)
            .backgroundColor(this.agreed ? $r('app.color.primary') : Color.Transparent)
            .border({ width: 2, color: this.agreed ? $r('app.color.primary') : $r('app.color.text_tertiary') })
            .onClick(() => {
              this.agreed = !this.agreed
            })

            Text() {
              Span('已阅读并同意 ')
              Span('服务协议')
                .fontWeight(FontWeight.Semibold)
                .decoration({ type: TextDecorationType.Underline })
              Span(' 和 ')
              Span('隐私政策')
                .fontWeight(FontWeight.Semibold)
                .decoration({ type: TextDecorationType.Underline })
            }
            .fontSize(14)
            .fontColor($r('app.color.text_secondary'))
            .layoutWeight(1)
          }
          .width('100%')
          .margin({ top: 20 })

          Blank().height(12)
        }
        .width('100%')
        .height('100%')
        .padding({ left: 32, right: 32, top: 16, bottom: 40 })

        LoadingOverlay({ visible: this.loading })

        AgreementModal({
          visible: this.showAgreement,
          onAgree: () => this.handleAgree(),
          onDisagree: () => {
            this.showAgreement = false
          },
        })
      }
      .width('100%')
      .height('100%')
    }
    .backgroundColor($r('app.color.card'))
    .hideTitleBar(true)
    .onBackPressed(() => {
      this.pathStack.pop()
      return true
    })
  }
}
```

注意:Step 3 中协议勾选行存在冗余 Text(实现时删除第一个空 Text(),保留最后一行 Text 即可;文本用 Span 拆成"已阅读并同意 服务协议 和 隐私政策",其中"服务协议""隐私政策"加粗下划线——与设计一致)。

- [ ] **Step 4: OneClickLoginPage**

创建 `entry/src/main/ets/pages/OneClickLoginPage.ets`:

```ts
import { NavPathStack } from '@kit.ArkUI'
import { RobotMascot } from '../components/RobotMascot'
import { LoadingOverlay } from '../components/LoadingOverlay'
import { sessionStore } from '../store/SessionStore'
import { ServiceFactory } from '../services/ServiceFactory'
import { maskPhone } from '../common/utils/Formatter'

/** 一键登录页:本机号码一键登录(移动认证 SDK 契约预留) */
@Component
export struct OneClickLoginPage {
  pathStack: NavPathStack = new NavPathStack()
  @State agreed: boolean = false
  @State logging: boolean = false

  async handleLogin(): Promise<void> {
    if (!this.agreed || this.logging) {
      if (!this.agreed) {
        // 未勾选条款时轻提示
        // 提示实现见 Step 5(需引入 promptAction)
      }
      return
    }
    this.logging = true
    // 契约预留:providerToken 由移动认证 SDK(一键登录)换取后传入
    const r = await ServiceFactory.getAuth().oneClickLogin('mock-provider-token')
    this.logging = false
    if (r.ok) {
      sessionStore.login(r.value)
      this.pathStack.clear()
      this.pathStack.pushPathByName('home', null)
    } else {
      // r.message 提示
    }
  }

  build() {
    NavDestination() {
      Stack() {
        Column() {
          Row() {
            Button('‹')
              .type(ButtonType.Circle)
              .width(40)
              .height(40)
              .fontSize(18)
              .fontColor($r('app.color.text_primary'))
              .backgroundColor($r('app.color.card_sub'))
              .onClick(() => this.pathStack.pop())
          }
          .width('100%')
          .padding(20)
          .justifyContent(FlexAlign.Start)

          Blank()

          Column({ space: 24 }) {
            RobotMascot({ large: false })
            Text('WorkBuddy,我帮你')
              .fontSize(28)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
            Text('150****5831')
              .fontSize(36)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
              .letterSpacing(2)

            Button(this.logging ? '登录中…' : '本机号码一键登录')
              .width('100%')
              .height(56)
              .fontSize(18)
              .fontWeight(FontWeight.Semibold)
              .backgroundColor($r('app.color.primary'))
              .fontColor($r('app.color.card'))
              .borderRadius(16)
              .onClick(() => this.handleLogin())
              .margin({ top: 8 })

            Text('切换其他手机号登录')
              .fontSize(16)
              .fontColor($r('app.color.text_secondary'))
              .padding(8)
              .onClick(() => this.pathStack.pop())
          }
          .width('100%')
          .padding({ left: 32, right: 32 })

          Blank()

          // 条款勾选(样式同登录页)
          Row({ space: 8 }) {
            Button() {
              if (this.agreed) {
                Text('✓').fontSize(10).fontColor(Color.White)
              }
            }
            .type(ButtonType.Circle)
            .width(20)
            .height(20)
            .backgroundColor(this.agreed ? $r('app.color.primary') : Color.Transparent)
            .border({ width: 2, color: this.agreed ? $r('app.color.primary') : $r('app.color.text_tertiary') })
            .onClick(() => {
              this.agreed = !this.agreed
            })
            Text('已阅读并同意中国移动认证服务条款和服务协议、隐私政策并授权使用本机号码登录')
              .fontSize(12)
              .fontColor($r('app.color.text_secondary'))
              .lineHeight(18)
              .layoutWeight(1)
          }
          .width('100%')
          .padding({ left: 32, right: 32 })
          .alignItems(VerticalAlign.Top)

          Text('中国移动提供认证服务')
            .fontSize(12)
            .fontColor($r('app.color.text_tertiary'))
            .margin({ top: 12, bottom: 32 })

          LoadingOverlay({ visible: this.logging })
        }
        .width('100%')
        .height('100%')
      }
      .width('100%')
      .height('100%')
    }
    .backgroundColor($r('app.color.card'))
    .hideTitleBar(true)
  }
}
```

- [ ] **Step 5: 补充提示逻辑**

在 `OneClickLoginPage.ets` 顶部增加 import:

```ts
import { promptAction } from '@kit.ArkUI'
```

将 `handleLogin` 中未勾选分支替换为:

```ts
    if (!this.agreed) {
      promptAction.showToast({ message: '请先阅读并同意服务条款' })
      return
    }
```

失败分支替换为:

```ts
    } else {
      promptAction.showToast({ message: r.message })
    }
```

(登录页 `handleLogin` 的"同意协议"同理可在同意前提示,但设计稿逻辑为直接弹协议窗,保持弹窗逻辑。)

- [ ] **Step 6: 编译验证 + 提交**

Run: `hvigorw assembleHap --mode module -p module=entry@default -p buildMode=debug`
Expected: BUILD SUCCESSFUL(HomePage/ChatPage/SettingsPage/AccountSettingsPage 尚未创建,Index.ets 中引用会报错——**先创建 4 个占位页**,每个为 `@Component export struct HomePage { pathStack: NavPathStack = new NavPathStack(); build() { NavDestination(){ Column().width('100%').height('100%') }.hideTitleBar(true) } }`,ChatPage 需同时导出 `ChatPageParams` 空接口;Task 12–14 逐个替换为完整实现)。

```bash
git add entry/src/main/ets/pages
git commit -m "feat: 导航根 + 欢迎页 + 登录页 + 一键登录页"
```

---

### Task 12: 首页与侧边栏

**Files:**
- Create(替换占位): `entry/src/main/ets/pages/HomePage.ets`
- Create: `entry/src/main/ets/components/Sidebar.ets`

- [ ] **Step 1: Sidebar 组件(抽屉 + 遮罩)**

创建 `entry/src/main/ets/components/Sidebar.ets`:

```ts
import { NavPathStack } from '@kit.ArkUI'
import { sessionStore } from '../store/SessionStore'
import { SettingsStore } from '../store/SettingsStore'
import { formatNumber } from '../common/utils/Formatter'

interface MenuItem {
  label: string
  icon: string
}

const MENU_ITEMS: MenuItem[] = [
  { label: '自动化', icon: '⏱' },
  { label: '项目', icon: '◉' },
  { label: '专家', icon: '◆' },
]

/** 侧边栏抽屉:用户信息/双 Tab/菜单/任务/积分 */
@Component
export struct Sidebar {
  pathStack: NavPathStack = new NavPathStack()
  @Link open: boolean
  @Link sideTab: number
  onOpenSettings: () => void = () => {}
  onOpenSystemSettings: () => void = () => {}
  tasks: string[] = []

  @Builder
  MenuItemRow(item: MenuItem) {
    Row({ space: 12 }) {
      Text(item.icon).fontSize(18).fontColor($r('app.color.text_primary'))
      Text(item.label)
        .fontSize(16)
        .fontColor($r('app.color.text_primary'))
        .layoutWeight(1)
      Text('›').fontSize(16).fontColor($r('app.color.text_tertiary'))
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 14, bottom: 14 })
    .borderRadius(12)
  }

  build() {
    Stack() {
      // 遮罩
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('rgba(0,0,0,0.25)')
        .opacity(this.open ? 1 : 0)
        .hitTestBehavior(this.open ? HitTestMode.Block : HitTestMode.None)
        .onClick(() => {
          this.open = false
        })

      // 抽屉
      Column() {
        // 头部:头像 + 设置入口
        Row({ space: 12 }) {
          Stack() {
            Text('首')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(Color.White)
          }
          .width(48)
          .height(48)
          .borderRadius(24)
          .backgroundColor('#34d399')
          .clip(true)
          .onClick(() => this.onOpenSettings())

          Column({ space: 2 }) {
            Text(sessionStore.profile?.nickname ?? '未登录')
              .fontSize(16)
              .fontWeight(FontWeight.Semibold)
              .fontColor($r('app.color.text_primary'))
            Text(sessionStore.profile?.level ?? '')
              .fontSize(12)
              .fontColor($r('app.color.text_tertiary'))
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Button('⚙')
            .type(ButtonType.Circle)
            .width(36)
            .height(36)
            .fontSize(16)
            .backgroundColor($r('app.color.card_sub'))
            .onClick(() => this.onOpenSystemSettings())
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 24, bottom: 16 })

        // 双 Tab(云端工作/连接电脑)
        Row({ space: 4 }) {
          ForEach(['云端工作', '连接电脑'], (label: string, i: number) => {
            Text(label)
              .fontSize(14)
              .fontWeight(this.sideTab === i ? FontWeight.Medium : FontWeight.Normal)
              .fontColor(this.sideTab === i ? $r('app.color.text_primary') : $r('app.color.text_tertiary'))
              .textAlign(TextAlign.Center)
              .height(40)
              .layoutWeight(1)
              .backgroundColor(this.sideTab === i ? $r('app.color.card') : Color.Transparent)
              .borderRadius(12)
              .shadow(this.sideTab === i ? { radius: 4, color: 'rgba(0,0,0,0.1)', offsetY: 1 } : { radius: 0 })
              .onClick(() => {
                this.sideTab = i
              })
          }, (label: string) => label)
        }
        .padding(4)
        .borderRadius(16)
        .backgroundColor($r('app.color.card_sub'))
        .margin({ left: 16, right: 16, bottom: 16 })

        // 菜单
        Column({ space: 4 }) {
          ForEach(MENU_ITEMS, (item: MenuItem) => {
            this.MenuItemRow(item)
          }, (item: MenuItem) => item.label)
        }
        .padding({ left: 8, right: 8 })
        .margin({ bottom: 8 })

        Divider().color($r('app.color.divider')).margin({ left: 16, right: 16, bottom: 16 })

        // 任务区
        Column() {
          Row() {
            Text('任务')
              .fontSize(14)
              .fontColor($r('app.color.text_tertiary'))
              .layoutWeight(1)
            Text('编辑')
              .fontSize(14)
              .fontColor($r('app.color.accent'))
          }
          .width('100%')
          .margin({ bottom: 12 })

          Row({ space: 8 }) {
            Text('＋').fontSize(18).fontWeight(FontWeight.Bold)
            Text('新建任务').fontSize(16).fontWeight(FontWeight.Bold)
          }
          .fontColor($r('app.color.text_primary'))
          .margin({ bottom: 16 })
          .onClick(() => {})

          if (this.tasks.length === 0) {
            Text('暂无云端任务')
              .fontSize(14)
              .fontColor($r('app.color.text_tertiary'))
              .layoutWeight(1)
          } else {
            ForEach(this.tasks, (t: string) => {
              Text(t).fontSize(14).fontColor($r('app.color.text_primary'))
            }, (t: string) => t)
          }
        }
        .padding({ left: 20, right: 20 })
        .layoutWeight(1)

        // 积分
        Row({ space: 12 }) {
          Text('◈').fontSize(20).fontColor($r('app.color.text_primary'))
          Text('积分余额')
            .fontSize(16)
            .fontColor($r('app.color.text_primary'))
            .layoutWeight(1)
          Text(formatNumber(sessionStore.points?.balance ?? 0))
            .fontSize(16)
            .fontColor($r('app.color.text_primary'))
          Text('›').fontSize(16).fontColor($r('app.color.text_tertiary'))
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 16, bottom: 16 })
        .border({ width: { top: 1 }, color: $r('app.color.divider') })
      }
      .width('76%')
      .height('100%')
      .backgroundColor($r('app.color.card'))
      .translate({ x: this.open ? 0 : '-100%' })
      .animation({ duration: 320, curve: Curve.EaseOut })
    }
    .width('100%')
    .height('100%')
  }
}
```

- [ ] **Step 2: HomePage(替换占位)**

创建(覆写)`entry/src/main/ets/pages/HomePage.ets`:

```ts
import { NavPathStack } from '@kit.ArkUI'
import { RobotMascot } from '../components/RobotMascot'
import { SegmentedControl } from '../components/SegmentedControl'
import { Sidebar } from '../components/Sidebar'
import { TaskSheet } from '../components/TaskSheet'
import { chatStore } from '../store/ChatStore'
import { sessionStore } from '../store/SessionStore'
import { ServiceFactory } from '../services/ServiceFactory'
import { Workspace } from '../common/types/Models'

interface QuickAction {
  label: string
  icon: string
}

const QUICK_ACTIONS: QuickAction[] = [
  { label: '幻灯片', icon: '▭' },
  { label: '视频生成', icon: '◉' },
  { label: '深度研究', icon: '⌕' },
  { label: '更多', icon: '⋯' },
]

/** 首页:双 Tab + 快捷指令 + 输入栏 + 侧边栏 */
@Component
export struct HomePage {
  pathStack: NavPathStack = new NavPathStack()
  @State input: string = ''
  @State sidebarOpen: boolean = false
  @State sideTab: number = 0
  @State sheetVisible: boolean = false
  @State workspaces: Workspace[] = []
  tasks: string[] = []

  aboutToAppear(): void {
    // 刷新积分与工作空间(失败静默,有缓存值展示缓存)
    sessionStore.refreshPoints()
    ServiceFactory.getTask().listWorkspaces().then((r) => {
      if (r.ok) {
        this.workspaces = r.value
      }
    })
  }

  /** 发送消息 -> 聊天页(mode 取当前 Tab) */
  handleSend(): void {
    const q = this.input.trim()
    if (!q) {
      return
    }
    chatStore.mode = this.sideTab === 0 ? 'cloud' : 'desktop'
    const workspaceId = chatStore.selectedWorkspace.id
    this.input = ''
    this.pathStack.pushPathByName('chat', { query: q, workspaceId })
  }

  @Builder
  QuickChips() {
    Row({ space: 8 }) {
      ForEach(QUICK_ACTIONS, (a: QuickAction) => {
        Row({ space: 6 }) {
          Text(a.icon).fontSize(15)
          Text(a.label).fontSize(14)
        }
        .padding({ left: 12, right: 12, top: 8, bottom: 8 })
        .borderRadius(12)
        .backgroundColor($r('app.color.card'))
        .shadow({ radius: 4, color: 'rgba(0,0,0,0.07)', offsetY: 1 })
        .onClick(() => {})
      }, (a: QuickAction) => a.label)
    }
  }

  build() {
    NavDestination() {
      Stack() {
        // 主内容(侧边栏打开时右移)
        Column() {
          Row() {
            Button('≡')
              .type(ButtonType.Circle)
              .width(44)
              .height(44)
              .fontSize(18)
              .fontColor($r('app.color.text_primary'))
              .backgroundColor($r('app.color.card'))
              .shadow({ radius: 6, color: 'rgba(0,0,0,0.08)', offsetY: 1 })
              .onClick(() => {
                this.sidebarOpen = !this.sidebarOpen
              })
          }
          .width('100%')
          .padding({ left: 20, right: 20, top: 24 })
          .justifyContent(FlexAlign.Start)

          Blank()

          Column({ space: 24 }) {
            RobotMascot({ large: false })
            Text('KE-WORK 我帮你')
              .fontSize(28)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
            SegmentedControl({
              options: ['云端工作', '连接电脑'],
              index: this.sideTab,
              onSelect: (i: number) => {
                this.sideTab = i
              },
            })
            .width(288)
          }

          Blank()

          Column({ space: 12 }) {
            // 云端模式:快捷指令
            if (this.sideTab === 0) {
              this.QuickChips()
            } else {
              // 连接电脑模式:任务选择器
              Row({ space: 8 }) {
                Text('▤').fontSize(16).fontColor($r('app.color.text_tertiary'))
                Text(chatStore.selectedWorkspace.name)
                  .fontSize(16)
                  .fontColor($r('app.color.text_secondary'))
                Text('⌄').fontSize(14).fontColor($r('app.color.text_tertiary'))
              }
              .width('100%')
              .justifyContent(FlexAlign.Start)
              .onClick(() => {
                this.sheetVisible = true
              })
              .margin({ left: 4 })
            }

            // 输入栏
            Row({ space: 12 }) {
              Text('·').fontSize(20).fontColor($r('app.color.text_tertiary'))
              TextInput({ placeholder: '发消息或按住说话', text: this.input })
                .fontSize(15)
                .backgroundColor(Color.Transparent)
                .layoutWeight(1)
                .onChange((v: string) => {
                  this.input = v
                })
                .onSubmit(() => this.handleSend())

              if (this.input.trim().length > 0) {
                Button('↑')
                  .type(ButtonType.Circle)
                  .width(32)
                  .height(32)
                  .fontSize(14)
                  .backgroundColor($r('app.color.primary'))
                  .fontColor($r('app.color.card'))
                  .onClick(() => this.handleSend())
              } else {
                Button('＋')
                  .type(ButtonType.Circle)
                  .width(32)
                  .height(32)
                  .fontSize(14)
                  .backgroundColor(Color.Transparent)
                  .fontColor($r('app.color.text_secondary'))
                  .onClick(() => {})
              }
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 14, bottom: 14 })
            .borderRadius(16)
            .backgroundColor($r('app.color.input_bg'))
            .shadow({ radius: 8, color: 'rgba(0,0,0,0.08)', offsetY: 1 })

            // 连接电脑模式页脚
            if (this.sideTab === 1) {
              Text('内容由 AI 生成')
                .fontSize(12)
                .fontColor($r('app.color.text_tertiary'))
                .width('100%')
                .textAlign(TextAlign.Center)
            }
          }
          .width('100%')
          .padding({ left: 16, right: 16, bottom: 24 })
        }
        .width('100%')
        .height('100%')
        .translate({ x: this.sidebarOpen ? '76%' : 0 })
        .animation({ duration: 320, curve: Curve.EaseOut })

        // 侧边栏
        Sidebar({
          pathStack: this.pathStack,
          open: this.sidebarOpen,
          sideTab: this.sideTab,
          tasks: this.tasks,
          onOpenSettings: () => {
            this.sidebarOpen = false
            this.pathStack.pushPathByName('accountSettings', null)
          },
          onOpenSystemSettings: () => {
            this.sidebarOpen = false
            this.pathStack.pushPathByName('settings', null)
          },
        })

        // 工作空间选择器(bindSheet)
        TaskSheet({
          workspaces: this.workspaces,
          selectedId: chatStore.selectedWorkspace.id,
          onSelect: (ws: Workspace) => {
            chatStore.selectedWorkspace = ws
            this.sheetVisible = false
          },
        })
        .bindSheet(this.sheetVisible, this.sheetBuilder, {
          height: 420,
          dragBar: true,
          showClose: false,
          backgroundColor: $r('app.color.card'),
        })
      }
      .width('100%')
      .height('100%')
    }
    .backgroundColor($r('app.color.bg'))
    .hideTitleBar(true)
  }

  @Builder
  sheetBuilder() {
    TaskSheet({
      workspaces: this.workspaces,
      selectedId: chatStore.selectedWorkspace.id,
      onSelect: (ws: Workspace) => {
        chatStore.selectedWorkspace = ws
        this.sheetVisible = false
      },
    })
  }
}
```

注意:TaskSheet 用 bindSheet 呈现,页面内不再直接 Stack 平铺;构建时删除 Stack 中直接放置的 TaskSheet 实例,仅保留 `bindSheet` 挂载(挂载在任意组件上,建议挂载主 Column)。以实际编译为准调整挂载位置。

- [ ] **Step 3: 编译验证 + 提交**

Run: `hvigorw assembleHap --mode module -p module=entry@default -p buildMode=debug`
Expected: BUILD SUCCESSFUL(手动验证:预览/模拟器打开首页,检查侧边栏抽屉动画、双 Tab 切换、输入发送跳转)。

```bash
git add entry/src/main/ets/pages/HomePage.ets entry/src/main/ets/components/Sidebar.ets
git commit -m "feat: 首页与侧边栏抽屉"
```

---

### Task 13: 聊天页

**Files:**
- Create(替换占位): `entry/src/main/ets/pages/ChatPage.ets`

- [ ] **Step 1: ChatPage 完整实现**

创建(覆写)`entry/src/main/ets/pages/ChatPage.ets`:

```ts
import { NavPathStack, promptAction } from '@kit.ArkUI'
import { ChatBubble } from '../components/ChatBubble'
import { MarkdownBlock } from '../components/MarkdownBlock'
import { chatStore } from '../store/ChatStore'
import { ChatMode } from '../common/types/Models'

export interface ChatPageParams {
  query: string
  workspaceId: string
}

/** 聊天页:cloud/desktop 双模式,AI 回复 thinking -> done */
@Component
export struct ChatPage {
  pathStack: NavPathStack = new NavPathStack()
  params: ChatPageParams = { query: '', workspaceId: '' }
  @State input: string = ''
  @State thinkExpanded: boolean = false
  @State scrollToBottom: boolean = false
  private scroller: Scroller = new Scroller()

  aboutToAppear(): void {
    if (this.params.query && chatStore.messages.length === 0) {
      chatStore.send(this.params.query)
    }
  }

  /** 返回首页,保留会话 */
  goBack(): void {
    this.pathStack.pop()
  }

  @Builder
  ThinkingDots() {
    Row({ space: 6 }) {
      ForEach([0, 1, 2], (i: number) => {
        Circle()
          .width(8)
          .height(8)
          .fill($r('app.color.text_tertiary'))
          .opacity(0.6)
          .animation({ duration: 500, delay: i * 120, iterations: -1, curve: Curve.Sharp })
      }, (i: number) => `${i}`)
    }
    .padding({ top: 8, bottom: 8 })
  }

  @Builder
  StatusRow() {
    Row({ space: 8 }) {
      Text('◉').fontSize(16).fontColor($r('app.color.text_tertiary'))
      Text('已完成').fontSize(14).fontColor($r('app.color.text_tertiary'))
      Text('⌄').fontSize(14).fontColor($r('app.color.text_tertiary'))
    }
    .margin({ bottom: 8 })
  }

  @Builder
  ThinkToggle() {
    Row({ space: 8 }) {
      Text('◔').fontSize(16).fontColor($r('app.color.text_tertiary'))
      Text('深度思考').fontSize(14).fontColor($r('app.color.text_tertiary'))
      Text(this.thinkExpanded ? '›' : '›')
        .fontSize(14)
        .fontColor($r('app.color.text_tertiary'))
        .rotate({ angle: this.thinkExpanded ? 90 : 0 })
        .animation({ duration: 200 })
    }
    .margin({ bottom: 8 })
    .onClick(() => {
      this.thinkExpanded = !this.thinkExpanded
    })

    if (this.thinkExpanded) {
      Text('正在分析 WorkBuddy 云端架构…检索相关文档…整理回答结构…')
        .fontSize(12)
        .fontColor($r('app.color.text_tertiary'))
        .lineHeight(18)
        .padding(12)
        .borderRadius(12)
        .backgroundColor($r('app.color.card_sub'))
        .margin({ bottom: 12 })
    }
  }

  build() {
    NavDestination() {
      Column() {
        // Header
        Row({ space: 12 }) {
          Button('≡')
            .type(ButtonType.Circle)
            .width(44)
            .height(44)
            .fontSize(16)
            .fontColor($r('app.color.text_primary'))
            .backgroundColor(chatStore.mode === 'cloud' ? $r('app.color.card') : $r('app.color.card_sub'))
            .shadow(chatStore.mode === 'cloud' ? { radius: 6, color: 'rgba(0,0,0,0.08)', offsetY: 1 } : { radius: 0 })
            .onClick(() => this.goBack())

          Column({ space: 2 }) {
            Text(this.title())
              .fontSize(16)
              .fontColor($r('app.color.text_primary'))
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            if (chatStore.mode === 'desktop') {
              Row({ space: 4 }) {
                Text('▣').fontSize(12).fontColor($r('app.color.text_tertiary'))
                Text(`${chatStore.selectedWorkspace.device ?? 'DESKTOP-S3R6IMC'} · 任务`)
                  .fontSize(12)
                  .fontColor($r('app.color.text_tertiary'))
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
            }
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Row({ space: 8 }) {
            Button('↻').fontSize(16).fontColor($r('app.color.text_primary')).type(ButtonType.Circle).width(36).height(36).backgroundColor($r('app.color.card_sub'))
            Text('·').fontSize(18).fontColor($r('app.color.text_tertiary'))
            Button('⋯').fontSize(16).fontColor($r('app.color.text_primary')).type(ButtonType.Circle).width(36).height(36).backgroundColor($r('app.color.card_sub'))
          }
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .borderRadius(16)
          .backgroundColor($r('app.color.card_sub'))
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 24, bottom: 12 })
        .backgroundColor($r('app.color.bg'))

        // 消息列表
        List({ space: 16, scroller: this.scroller }) {
          ForEach(chatStore.messages, (msg: import('../common/types/Models').ChatMessage) => {
            ListItem() {
              if (msg.role === 'user') {
                ChatBubble({ text: msg.content })
              } else {
                Column({ space: 12 }) {
                  this.StatusRow()
                  this.ThinkToggle()
                  if (msg.status === 'thinking') {
                    this.ThinkingDots()
                  } else {
                    MarkdownBlock({ blocks: msg.blocks ?? [] })
                  }
                }
                .width('100%')
                .alignItems(HorizontalAlign.Start)
              }
            }
          }, (msg: import('../common/types/Models').ChatMessage) => msg.id)
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 16, right: 16 })
        .onScrollIndex((start: number, end: number) => {
          // 未到底时显示回底按钮(简化:始终显示,由页面状态控制)
        })

        // 输入栏
        Row({ space: 12 }) {
          Text('·').fontSize(20).fontColor($r('app.color.text_tertiary'))
          TextInput({ placeholder: '发消息或按住说话', text: this.input })
            .fontSize(15)
            .backgroundColor(Color.Transparent)
            .layoutWeight(1)
            .onChange((v: string) => {
              this.input = v
            })
            .onSubmit(() => this.handleSend())
          Button('＋')
            .type(ButtonType.Circle)
            .width(32)
            .height(32)
            .fontSize(14)
            .backgroundColor(Color.Transparent)
            .fontColor($r('app.color.text_secondary'))
            .onClick(() => {})
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 14, bottom: 14 })
        .borderRadius(16)
        .backgroundColor($r('app.color.input_bg'))
        .shadow({ radius: 8, color: 'rgba(0,0,0,0.08)', offsetY: 1 })
        .margin({ left: 16, right: 16, bottom: 8 })

        if (chatStore.mode === 'desktop') {
          Text('内容由 AI 生成')
            .fontSize(12)
            .fontColor($r('app.color.text_tertiary'))
            .width('100%')
            .textAlign(TextAlign.Center)
            .margin({ bottom: 8 })
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor(chatStore.mode === 'cloud' ? $r('app.color.bg') : $r('app.color.card'))
    }
    .hideTitleBar(true)
    .transition(TransitionEffect.OPACITY.combine(TransitionEffect.translate({ y: 30 })))
  }

  title(): string {
    return this.params.query.length > 12 ? `${this.params.query.slice(0, 12)}…` : this.params.query
  }

  async handleSend(): Promise<void> {
    const q = this.input.trim()
    if (!q) {
      return
    }
    this.input = ''
    await chatStore.send(q)
    this.scroller.scrollEdge(Edge.Bottom)
  }
}
```

注意:`import('../common/types/Models').ChatMessage` 写法若编译报错,改为文件顶部 `import { ChatMessage, ChatMode } from '../common/types/Models'` 后直接使用 `ChatMessage`。以编译结果为准。

- [ ] **Step 2: 编译验证 + 提交**

Run: `hvigorw assembleHap --mode module -p module=entry@default -p buildMode=debug`
Expected: BUILD SUCCESSFUL。手动验证:发送消息 → user 气泡 → thinking 动画 1.8s → 表格/列表渲染;desktop 模式设备行与页脚;返回首页会话保留。

```bash
git add entry/src/main/ets/pages/ChatPage.ets
git commit -m "feat: 聊天页(双模式/思考动画/富文本回复)"
```

---

### Task 14: 设置页与账号设置页

**Files:**
- Create(替换占位): `entry/src/main/ets/pages/SettingsPage.ets`
- Create(替换占位): `entry/src/main/ets/pages/AccountSettingsPage.ets`

- [ ] **Step 1: SettingsPage(积分卡 + 主题切换)**

创建(覆写)`entry/src/main/ets/pages/SettingsPage.ets`:

```ts
import { NavPathStack } from '@kit.ArkUI'
import { sessionStore } from '../store/SessionStore'
import { settingsStore, ThemeMode } from '../store/SettingsStore'
import { ThemeManager } from '../common/theme/ThemeManager'
import { formatNumber, progressPercent } from '../common/utils/Formatter'

/** 设置页:用户卡/积分卡/记忆库分享/显示设置/帮助 */
@Component
export struct SettingsPage {
  pathStack: NavPathStack = new NavPathStack()
  @State pointsLoaded: boolean = false

  aboutToAppear(): void {
    sessionStore.refreshPoints().then(() => {
      this.pointsLoaded = true
    })
  }

  /** 主题切换:更新 Store + 应用 colorMode + 持久化 */
  selectTheme(mode: ThemeMode): void {
    settingsStore.setTheme(mode)
    const ctx = this.getUIContext().getHostContext()
    if (ctx) {
      ThemeManager.apply(ctx, mode)
      ThemeManager.save(ctx, mode)
    }
  }

  @Builder
  ThemeSegment() {
    Row({ space: 4 }) {
      ForEach(['系统', '浅色', '深色'], (label: string, i: number) => {
        const mode: ThemeMode = ['system', 'light', 'dark'][i] as ThemeMode
        Text(label)
          .fontSize(14)
          .fontWeight(settingsStore.theme === mode ? FontWeight.Medium : FontWeight.Normal)
          .fontColor(settingsStore.theme === mode ? $r('app.color.card') : $r('app.color.text_secondary'))
          .textAlign(TextAlign.Center)
          .height(36)
          .layoutWeight(1)
          .backgroundColor(settingsStore.theme === mode ? $r('app.color.primary') : Color.Transparent)
          .borderRadius(10)
          .onClick(() => this.selectTheme(mode))
      }, (label: string) => label)
    }
    .padding(4)
    .borderRadius(14)
    .backgroundColor($r('app.color.card_sub'))
    .width(180)
  }

  @Builder
  NavRow(label: string, value?: string) {
    Row({ space: 8 }) {
      Text(label)
        .fontSize(16)
        .fontColor($r('app.color.text_primary'))
        .layoutWeight(1)
      if (value) {
        Text(value).fontSize(14).fontColor($r('app.color.text_tertiary'))
      }
      Text('›').fontSize(16).fontColor($r('app.color.text_tertiary'))
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 16, bottom: 16 })
  }

  @Builder
  DividerRow() {
    Divider().color($r('app.color.divider')).margin({ left: 16, right: 16 })
  }

  build() {
    NavDestination() {
      Column() {
        // 顶栏
        Row() {
          Button('‹')
            .type(ButtonType.Circle)
            .width(36)
            .height(36)
            .fontSize(16)
            .fontColor($r('app.color.text_primary'))
            .backgroundColor(Color.Transparent)
            .onClick(() => this.pathStack.pop())
          Text('设置')
            .fontSize(16)
            .fontWeight(FontWeight.Semibold)
            .fontColor($r('app.color.text_primary'))
            .layoutWeight(1)
            .textAlign(TextAlign.Center)
          Blank().width(36)
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 40, bottom: 16 })

        Scroll() {
          Column({ space: 12 }) {
            // 用户卡
            Column() {
              Row({ space: 12 }) {
                Stack() {
                  Text('首').fontSize(20).fontWeight(FontWeight.Bold).fontColor($r('app.color.accent'))
                }
                .width(48)
                .height(48)
                .borderRadius(24)
                .backgroundColor($r('app.color.card_sub'))
                .clip(true)

                Column({ space: 4 }) {
                  Text(sessionStore.profile?.nickname ?? '')
                    .fontSize(16)
                    .fontWeight(FontWeight.Semibold)
                    .fontColor($r('app.color.text_primary'))
                  Text(sessionStore.profile?.level ?? '')
                    .fontSize(12)
                    .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                    .borderRadius(10)
                    .backgroundColor($r('app.color.accent_soft'))
                    .fontColor($r('app.color.accent'))
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                Text('›').fontSize(16).fontColor($r('app.color.text_tertiary'))
              }
              .width('100%')
              .padding(16)
              .onClick(() => this.pathStack.pushPathByName('accountSettings', null))

              this.DividerRow()

              Row() {
                Text('账号信息已同步至云端')
                  .fontSize(14)
                  .fontColor($r('app.color.text_secondary'))
                  .layoutWeight(1)
                Text('✓ 已同步').fontSize(14).fontColor($r('app.color.accent'))
              }
              .width('100%')
              .padding({ left: 16, right: 16, top: 12, bottom: 12 })
            }
            .width('100%')
            .borderRadius(16)
            .backgroundColor($r('app.color.card'))

            // 积分卡
            Column() {
              Row() {
                Row({ space: 8 }) {
                  Text('我的积分').fontSize(16).fontWeight(FontWeight.Semibold).fontColor($r('app.color.text_primary'))
                  Text('↻').fontSize(14).fontColor($r('app.color.text_tertiary'))
                }
                .layoutWeight(1)
                Button('升级')
                  .height(32)
                  .fontSize(14)
                  .fontWeight(FontWeight.Semibold)
                  .backgroundColor($r('app.color.primary'))
                  .fontColor($r('app.color.card'))
                  .borderRadius(16)
                  .padding({ left: 16, right: 16 })
                  .onClick(() => {})
              }
              .width('100%')
              .margin({ bottom: 12 })

              Text(formatNumber(sessionStore.points?.balance ?? 0))
                .fontSize(36)
                .fontWeight(FontWeight.Bold)
                .fontColor($r('app.color.text_primary'))
                .margin({ bottom: 12 })
                .width('100%')

              // 进度条
              Progress({
                value: progressPercent(
                  (sessionStore.points?.nextMilestone ?? 3800) - (sessionStore.points?.balance ?? 0),
                  sessionStore.points?.nextMilestone ?? 3800,
                ),
                total: 100,
                type: ProgressType.Linear,
              })
                .width('100%')
                .height(6)
                .color($r('app.color.accent'))
                .backgroundColor($r('app.color.card_sub'))
                .margin({ bottom: 8 })

              Row() {
                Text(`${formatNumber((sessionStore.points?.nextMilestone ?? 3800) - (sessionStore.points?.balance ?? 0))} / ${formatNumber(sessionStore.points?.nextMilestone ?? 3800)}`)
                  .fontSize(12)
                  .fontColor($r('app.color.text_tertiary'))
                Text(`${formatNumber(sessionStore.points?.balance ?? 0)} 剩余`)
                  .fontSize(12)
                  .fontColor($r('app.color.text_tertiary'))
              }
              .width('100%')
              .justifyContent(FlexAlign.SpaceBetween)
              .margin({ bottom: 16 })

              Row({ space: 24 }) {
                Column({ space: 4 }) {
                  Text('基础体验包').fontSize(12).fontColor($r('app.color.text_tertiary'))
                  Row({ space: 4 }) {
                    Text(`${sessionStore.points?.basic.used ?? 0}`).fontSize(14).fontWeight(FontWeight.Bold).fontColor($r('app.color.text_primary'))
                    Text(`/ ${sessionStore.points?.basic.total ?? 500}`).fontSize(14).fontColor($r('app.color.text_tertiary'))
                  }
                }
                .alignItems(HorizontalAlign.Start)
                Column({ space: 4 }) {
                  Text('权益赠送包').fontSize(12).fontColor($r('app.color.text_tertiary'))
                  Row({ space: 4 }) {
                    Text(formatNumber(sessionStore.points?.gifted.used ?? 0)).fontSize(14).fontWeight(FontWeight.Bold).fontColor($r('app.color.text_primary'))
                    Text(`/ ${formatNumber(sessionStore.points?.gifted.total ?? 3300)}`).fontSize(14).fontColor($r('app.color.text_tertiary'))
                  }
                }
                .alignItems(HorizontalAlign.Start)
              }
              .width('100%')
            }
            .width('100%')
            .padding(16)
            .borderRadius(16)
            .backgroundColor($r('app.color.card'))

            // 记忆库/我的分享
            Column() {
              this.NavRow('记忆库')
              this.DividerRow()
              this.NavRow('我的分享')
            }
            .width('100%')
            .borderRadius(16)
            .backgroundColor($r('app.color.card'))

            // 显示设置
            Column() {
              Row({ space: 8 }) {
                Text('主题')
                  .fontSize(16)
                  .fontColor($r('app.color.text_primary'))
                  .layoutWeight(1)
                this.ThemeSegment()
              }
              .width('100%')
              .padding({ left: 16, right: 16, top: 14, bottom: 14 })

              this.DividerRow()
              this.NavRow('语言', '跟随系统')
              this.DividerRow()
              this.NavRow('字体大小')
            }
            .width('100%')
            .borderRadius(16)
            .backgroundColor($r('app.color.card'))

            // 帮助
            Column() {
              this.NavRow('使用帮助')
            }
            .width('100%')
            .borderRadius(16)
            .backgroundColor($r('app.color.card'))
            .margin({ bottom: 40 })
          }
          .width('100%')
          .padding({ left: 16, right: 16 })
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      }
      .width('100%')
      .height('100%')
      .backgroundColor($r('app.color.bg_secondary'))
    }
    .hideTitleBar(true)
  }
}
```

- [ ] **Step 2: AccountSettingsPage**

创建(覆写)`entry/src/main/ets/pages/AccountSettingsPage.ets`:

```ts
import { NavPathStack, promptAction } from '@kit.ArkUI'
import { sessionStore } from '../store/SessionStore'
import { chatStore } from '../store/ChatStore'
import { ServiceFactory } from '../services/ServiceFactory'

/** 账号设置页:头像/昵称/手机号/退出登录/注销 */
@Component
export struct AccountSettingsPage {
  pathStack: NavPathStack = new NavPathStack()

  async handleLogout(): Promise<void> {
    await ServiceFactory.getAuth().logout()
    sessionStore.logout()
    chatStore.reset()
    this.pathStack.clear()
    this.pathStack.pushPathByName('login', null)
  }

  build() {
    NavDestination() {
      Column() {
        // 顶栏
        Row() {
          Button('‹')
            .type(ButtonType.Circle)
            .width(36)
            .height(36)
            .fontSize(16)
            .fontColor($r('app.color.text_primary'))
            .backgroundColor(Color.Transparent)
            .onClick(() => this.pathStack.pop())
          Text('账号设置')
            .fontSize(16)
            .fontWeight(FontWeight.Semibold)
            .fontColor($r('app.color.text_primary'))
            .layoutWeight(1)
            .textAlign(TextAlign.Center)
          Blank().width(36)
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 40, bottom: 16 })

        // 头像
        Stack() {
          Text('首').fontSize(48).fontWeight(FontWeight.Bold).fontColor($r('app.color.accent'))
        }
        .width(120)
        .height(120)
        .borderRadius(60)
        .backgroundColor($r('app.color.card_sub'))
        .clip(true)
        .margin({ top: 32 })

        // 信息卡
        Column() {
          Row({ space: 12 }) {
            Text('昵称')
              .fontSize(16)
              .fontColor($r('app.color.text_primary'))
              .layoutWeight(1)
            Text(sessionStore.profile?.nickname ?? '')
              .fontSize(16)
              .fontColor($r('app.color.text_tertiary'))
            Text('›').fontSize(16).fontColor($r('app.color.text_tertiary'))
          }
          .width('100%')
          .padding(16)

          Divider().color($r('app.color.divider')).margin({ left: 16, right: 16 })

          Row({ space: 12 }) {
            Text('手机号')
              .fontSize(16)
              .fontColor($r('app.color.text_primary'))
              .layoutWeight(1)
            Text(sessionStore.profile?.phone ?? '')
              .fontSize(16)
              .fontColor($r('app.color.text_tertiary'))
          }
          .width('100%')
          .padding(16)
        }
        .width('100%')
        .borderRadius(16)
        .backgroundColor($r('app.color.card'))
        .margin({ top: 32 })

        // 退出登录
        Button('退出登录')
          .width('100%')
          .height(52)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .backgroundColor($r('app.color.card'))
          .fontColor($r('app.color.text_primary'))
          .borderRadius(16)
          .margin({ top: 16 })
          .onClick(() => this.handleLogout())

        Blank()

        Text('注销账号')
          .fontSize(16)
          .fontColor($r('app.color.danger'))
          .padding(12)
          .margin({ bottom: 40 })
          .onClick(() => {
            promptAction.showToast({ message: '注销功能暂未开放' })
          })
      }
      .width('100%')
      .height('100%')
      .padding({ left: 16, right: 16 })
      .backgroundColor($r('app.color.bg_secondary'))
      .alignItems(HorizontalAlign.Center)
    }
    .hideTitleBar(true)
  }
}
```

- [ ] **Step 3: 编译验证 + 提交**

Run: `hvigorw assembleHap --mode module -p module=entry@default -p buildMode=debug`
Expected: BUILD SUCCESSFUL。手动验证:设置页主题三段切换即时生效(浅/深/系统)、积分数据与设计一致(3,262.62/进度 14.1%)、退出登录回登录页。

```bash
git add entry/src/main/ets/pages/SettingsPage.ets entry/src/main/ets/pages/AccountSettingsPage.ets
git commit -m "feat: 设置页与账号设置页(主题切换/积分卡/退出登录)"
```

---

### Task 15: 收尾验证(全量走查 + 冒烟测试)

**Files:**
- Modify: `entry/src/ohosTest/ets/test/Ability.test.ets`
- Modify: `entry/src/ohosTest/ets/test/List.test.ets`

- [ ] **Step 1: UI 冒烟测试(ohosTest)**

修改 `entry/src/ohosTest/ets/test/Ability.test.ets`(在现有能力测试基础上追加):

```ts
import { describe, it, expect } from '@ohos/hypium'
import { driver, Component } from '@kit.TestKit'

export default function abilityTest() {
  describe('SmokeTest', () => {
    it('welcome_login_home_flow', 0, async () => {
      const d = driver.createDriver()
      // 欢迎页出现 -> 跳过
      await d.delayMs(500)
      const skip = await d.findComponent(d.getKey(Text).id('welcome_skip'))
      if (skip != null) {
        await skip.click()
      }
      await d.delayMs(600)
      // 登录页 -> 勾选协议 -> 手机号登录 -> 一键登录
      const agree = await d.findComponent(d.getKey(Text).id('login_agree_check'))
      if (agree != null) {
        await agree.click()
      }
      const loginBtn = await d.findComponent(d.getKey(Text).id('login_phone'))
      if (loginBtn != null) {
        await loginBtn.click()
      }
      await d.delayMs(1000)
      const oneClick = await d.findComponent(d.getKey(Text).id('oneclick_button'))
      if (oneClick != null) {
        await oneClick.click()
      }
      await d.delayMs(2000)
      // 首页断言:主标题
      const title = await d.findComponent(d.getKey(Text).id('home_title'))
      expect(title != null).assertTrue()
    })
  })
}
```

注意:TestKit 组件 id 断言需要页面组件设置 `.id('home_title')` 等 id。执行前为以下组件补 id:登录页勾选圈(`login_agree_check`)、手机号登录按钮(`login_phone`)、一键登录按钮(`oneclick_button`)、欢迎页跳过(`welcome_skip`)、首页主标题(`home_title`)。若 TestKit 环境不可用(模拟器缺失),跳过本步并在提交说明注明,以手动冒烟为准。

- [ ] **Step 2: 深色模式全量走查**

在模拟器/真机手动执行(每项确认后勾选):

- [ ] 设置页切"深色":所有页面背景/卡片/文字随 dark 资源切换,无刺眼白底残留
- [ ] 深色下聊天页表格、输入栏、弹窗、侧边栏可读性
- [ ] 重启 App 主题选择保持(持久化生效)
- [ ] "跟随系统":系统切深色,App 跟随
- [ ] 吉祥物/社交图标在深色下清晰(灰阶色系,应为天然适配)

- [ ] **Step 3: 全量单元测试 + 构建**

Run: `hvigorw test --mode module -p module=entry@default`
Expected: 26 个用例全部 PASS(Formatter 7 + Models 3 + MockService 7 + MarkdownParser 6 + Store 5 = 28,以实际注册数为准,全部通过)。

Run: `hvigorw assembleHap --mode module -p module=entry@default -p buildMode=release`
Expected: BUILD SUCCESSFUL。

- [ ] **Step 4: 提交**

```bash
git add entry/src/ohosTest entry/src/main/ets
git commit -m "test: 冒烟测试与收尾验证"
```

---

## 实施后检查清单(与设计稿逐项对照)

- [ ] 欢迎页:2.6s 进度条、跳过、三条亮点滑入
- [ ] 登录页:轮播副标题、协议弹窗(同意/不同意)、4 个社交入口
- [ ] 一键登录:脱敏号码、登录中 1.4s、条款勾选、中国移动认证说明
- [ ] 首页:双 Tab 切换、快捷指令胶囊、输入栏发送、任务选择器(连接电脑模式)
- [ ] 侧边栏:76% 抽屉 + 遮罩 + 主内容右移圆角、菜单/任务空态/积分余额
- [ ] 聊天页:cloud/desktop 双模式、thinking 动画 1.8s、深度思考折叠、表格/列表渲染、desktop 前提条件列表、返回保留会话
- [ ] 设置页:用户卡(已同步)、积分卡(3,262.62/14.1%/双子卡)、记忆库分享、主题三段切换、语言/字体入口
- [ ] 账号设置:昵称/手机号/退出登录/注销(红字提示)
- [ ] 深浅色全量切换无残留
- [ ] 空状态:侧边栏"暂无云端任务"

## 后端就绪后的切换步骤(非本期)

1. `Constants.USE_MOCK` 改为 `false`
2. `Constants.BASE_URL` 改为真实网关地址
3. 移动认证/微信/QQ SDK 接入:在 `OneClickLoginPage.handleLogin` 与 `SocialLoginIcons.onTap` 处换取 providerToken 后调用对应契约方法
