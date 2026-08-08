# KE-WORK(WorkBuddy)HarmonyOS 实现设计

日期:2026-08-08
状态:已评审,待实现

## 1. 背景与目标

KE-WORK("我帮你")是一个 AI 工作助手手机 App。参考 Figma 设计稿(`EZZyiwWLcY797ed69JGeyO`,React 原型),在 HarmonyOS(ArkTS + Stage 模型,compatibleSdkVersion 6.0.0(20)、targetSdkVersion 6.1.0(23))上全量还原实现。

**已确认的规划要求:**

1. **按设计全量还原** —— 所有页面与交互(欢迎/登录/一键登录/首页/聊天/侧边栏/设置/账号设置/工作空间选择)均纳入本期。
2. **前端先行 + 接口契约** —— 定义接口契约(URL/请求响应模型/鉴权),实现阶段先用本地 Mock 驱动 UI,后端就绪后无缝切换。
3. **登录 UI 全做 + SDK 留契约** —— 中国移动一键登录、微信/QQ/企业版登录的页面与流程完整实现;真实 SDK(移动认证、微信开放平台鸿蒙版)不在本期,通过接口契约预留。
4. **支持深色适配** —— 主题切换(系统/浅色/深色)完整实现,深色配色由浅色设计稿推导,资源按 `dark/` 目录组织。

**本期不做:** 真实后端联调、真实 SDK 接入、iOS/Android 端、设计稿中未绘制的页面(自动化/项目/专家详情、积分明细等仅保留入口与空状态)。

## 2. 技术栈与架构决策

| 项 | 决策 | 理由 |
|---|---|---|
| 工程形态 | 单 `entry` 模块,内部分层 | 空白脚手架起步,无并行开发需求;零三方依赖保证 API 20–23 兼容性 |
| 语言/框架 | ArkTS + ArkUI(声明式) | 现状技术栈 |
| 导航 | 系统 `Navigation` + `NavDestination`,路由表集中注册 | 官方推荐,转场动画对齐设计稿 |
| 状态管理 | `@ObservedV2`/`@Trace` 新状态管理 V2(API 12+) | 官方推荐,替代 V1;`AppStorageV2` 全局共享 |
| 网络 | `@ohos.net.http` 自封装 `HttpClient` | 零依赖;统一超时/Token/错误码 |
| Mock | 契约接口的本地实现,`ServiceFactory` 注入切换 | 前端先行节奏;后端就绪改一处配置 |
| Markdown 渲染 | 自研轻量解析器,输出 `ContentBlock[]` 结构化渲染 | 设计仅用 4 种语法,不值得引入三方库 |
| 半模态弹层 | 系统 `bindSheet` | 工作空间选择器,自带下滑关闭手势 |
| 主题 | `applicationContext.setColorMode()` + `resources/dark/` | 系统级深浅色切换,免自绘主题系统 |

## 3. 工程结构

```
entry/src/main/ets/
├── entryability/EntryAbility.ets
├── pages/                  # 页面层(仅状态编排,无业务逻辑)
│   ├── WelcomePage.ets         # 欢迎页(启动闪屏)
│   ├── LoginPage.ets           # 登录页
│   ├── OneClickLoginPage.ets   # 一键登录页
│   ├── HomePage.ets            # 首页
│   ├── ChatPage.ets            # 聊天页(cloud/desktop 双模式)
│   ├── SettingsPage.ets        # 设置页
│   └── AccountSettingsPage.ets # 账号设置页
├── components/             # 可复用组件层(无状态或受控)
│   ├── RobotMascot.ets         # 机器人吉祥物(Canvas/Path,3 尺寸)
│   ├── SocialLoginIcons.ets    # 微信/QQ/企业版/其他图标
│   ├── SegmentedControl.ets    # 云端工作/连接电脑分段控件
│   ├── ChatBubble.ets          # 用户/助手气泡
│   ├── MarkdownBlock.ets       # AI 回复 4 种 block 渲染 + 深度思考折叠
│   ├── DataTable.ets           # 表格卡片(复制/下载工具条)
│   ├── TaskSheet.ets           # 工作空间选择器(bindSheet)
│   ├── AgreementModal.ets      # 协议弹窗
│   └── LoadingOverlay.ets      # 验证中遮罩
├── store/                  # @ObservedV2 全局状态
│   ├── SessionStore.ets        # 登录态、用户信息、积分
│   ├── ChatStore.ets           # 当前会话(mode/消息/工作空间)
│   └── SettingsStore.ets       # 主题/语言/字体
├── services/
│   ├── contracts/              # 接口契约(interface + 数据模型)
│   │   ├── AuthService.ets     #   登录/验证码/一键登录
│   │   ├── UserService.ets     #   用户信息/积分
│   │   ├── ChatService.ets     #   AI 对话
│   │   └── TaskService.ets     #   任务/工作空间
│   ├── mock/                   # 各 Service 的 Mock 实现(500~1500ms 延迟)
│   ├── real/                   # Real 实现(HttpClient 封装)
│   └── http/HttpClient.ets     # 统一超时/Token 注入/401 处理
├── common/
│   ├── theme/                  # 设计令牌(颜色/圆角/间距)
│   ├── constants/              # 常量
│   ├── types/                  # 通用类型
│   └── utils/                  # 工具函数
└── resources/
    ├── base/                   # 浅色资源
    └── dark/                   # 深色资源
```

## 4. 页面与导航

### 启动流程

EntryAbility 首屏加载 `WelcomePage`:机器人吉祥物 + "WorkBuddy" + 三条功能亮点(幻灯片一键生成 / AI 视频创作 / 深度研究助手)依次滑入,底部 2.6s 进度条(可"跳过")→ 淡出放大离场。随后按登录态分流:`LoginPage` 或直达 `HomePage`。

### 路由表

| NavDestination | 进入方式 | 转场 |
|---|---|---|
| WelcomePage | 冷启动 | 进度条 + 淡出 |
| LoginPage | 未登录进入 | 右滑入 |
| OneClickLoginPage | LoginPage 点击"手机号登录" | push 右滑入 |
| HomePage | 登录成功 | 右滑入 |
| ChatPage | 首页发送消息 | 淡入上移(自定义过渡) |
| SettingsPage | 侧边栏点用户卡 | push 右滑入 |
| AccountSettingsPage | 设置页点用户卡 | push 右滑入 |

### 登录与侧边栏

- **登录页**:吉祥物 + "WorkBuddy,我帮你" + 轮播副标题(做幻灯片/生成视频/深度研究/写代码/做报告,2.2s 切换)。"手机号登录"与四个社交入口(微信/QQ/企业版/其他)均触发协议弹窗(`AgreementModal`,同意/不同意)。勾选协议后流程放行。
- **一键登录页**:展示脱敏手机号(150\*\*\*\*5831)+ "本机号码一键登录"(中国移动认证服务说明 + 服务条款勾选)+ "切换其他手机号登录"。点击 → 1.4s 登录中状态 → 进首页。真实移动认证 SDK 调用点通过 `AuthService.oneClickLogin` 契约预留。
- **侧边栏**:首页汉堡按钮打开,76% 宽抽屉 + 半透明遮罩;内容:头像(苜蓿/体验版)→ 设置入口(用户卡→账号设置,齿轮→设置页)→ 云端工作/连接电脑 Tab → 菜单(自动化/项目/专家)→ 任务区(新建任务 + "暂无云端任务"空状态)→ 积分余额(3,262.62)。抽屉开合时首页主体右移 76% 并圆角,与设计一致。

### 首页

"KE-WORK 我帮你" + 吉祥物 + 云端工作/连接电脑分段控件 + 底部输入区:

- **云端工作模式**:快捷指令胶囊(幻灯片/视频生成/深度研究/更多)。
- **连接电脑模式**:任务选择器(打开 `TaskSheet` 底部弹层,选项:任务 / WorkBuddySpace / 我的工作空间)+ 输入区下"内容由 AI 生成"提示。
- 输入框:占位"发消息或按住说话",有内容时显示发送圆钮(深色),回车/点击发送 → 进入 ChatPage,会话 mode 取当前 Tab。

### 聊天页(ChatPage,双模式)

- **header**:返回(首页汉堡图标样式)、标题(截断 12 字)、右侧操作胶囊(重试/更多)。
- **cloud 模式**:用户气泡(右对齐,灰底圆角)→ AI 侧"已完成"状态行 + "深度思考"折叠条(展开显示灰色思考摘要,默认收起)→ 回复正文由 `MarkdownBlock` 渲染(text/heading/table 三种,示例为"WorkBuddy 云端架构"表格)。回复先展示 1.8s 三点加载动画再进入 done 态。
- **desktop 模式**:额外渲染设备行(`DESKTOP-S3R6IMC · 任务`)+ 回复含"运行前提条件"圆点列表 + "云端沙箱模式"对比段落 + 底部操作栏(复制/上/下/播放/更多)。
- 输入区常驻(发消息或按住说话),滚动到底部按钮(青色圆钮)在未到底时出现。
- 返回:回首页,会话保留在 ChatStore。

### 设置页与账号设置页

- **设置页**(`SettingsPage`):用户卡(苜蓿/体验版/账号信息已同步至云端)+ 我的积分卡(余额 3,262.62、进度条 14%、537.38/3,800、基础体验包 0/500、权益赠送包 537.38/3,300、升级按钮)+ 记忆库/我的分享 + 显示设置(主题三段开关:系统/浅色/深色;语言:跟随系统;字体大小)+ 使用帮助。
- **账号设置页**(`AccountSettingsPage`):大头像 + 昵称(苜蓿)/手机号(+86 150\*\*\*\*5831)可编辑行 + 退出登录 + 底部注销账号(红字)。

## 5. 状态管理

三个 `@ObservedV2` 单例,`@Trace` 字段驱动页面刷新:

**SessionStore** —— 登录态与用户数据

```ts
isLoggedIn: boolean
profile: UserProfile          // nickname: '苜蓿', phone: '150****5831', level: '体验版'
token: string | null
points: PointsSummary         // 见 6.2 契约
```

**ChatStore** —— 当前会话

```ts
mode: 'cloud' | 'desktop'
messages: ChatMessage[]       // { id, role: 'user'|'assistant', content, blocks?, status: 'thinking'|'done' }
selectedWorkspace: Workspace  // 默认 { id: 'task', name: '任务' }
sending: boolean
```

**SettingsStore** —— 显示偏好

```ts
theme: 'system' | 'light' | 'dark'   // setTheme() → applicationContext.setColorMode()
language: string                     // 本期仅 '跟随系统' 展示,切换留接口
fontScale: number                    // 本期仅入口,切换留接口
```

### 数据流(单向)

```
页面组件 ──调用──▶ Service(契约接口)
                    │ Real 实现 ──▶ HttpClient ──▶ 后端(本期无)
                    │ Mock 实现 ──▶ 内置假数据(500~1500ms 延迟)
                    ▼
                 返回 Result<T> ──▶ 写 Store(@Trace) ──▶ 页面自动刷新
```

`ServiceFactory` 依据构建配置(`BuildProfile` 或常量开关)返回 Mock/Real 实例;页面只依赖契约 interface,后端就绪后零改动切换。

## 6. 接口契约

### 6.1 统一响应与错误

```ts
interface ApiResponse<T> {
  code: number        // 0 = 成功;401 = 未登录;其他 = 业务错误
  message: string
  data: T | null
}
type Result<T> = { ok: true; value: T } | { ok: false; code: number; message: string }
```

401 处理:清 SessionStore → 路由回 LoginPage → 轻提示"登录已过期"。

### 6.2 端点清单

| 方法/路径 | 请求 | 响应 data | 页面 |
|---|---|---|---|
| `POST /api/v1/auth/login` | `{ phone, code }` | `{ token, profile }` | 登录页(验证码留接口) |
| `POST /api/v1/auth/one-click-login` | `{ providerToken }`(移动认证 SDK 换取) | `{ token, profile }` | 一键登录页 |
| `GET /api/v1/user/profile` | — | `UserProfile` | 侧边栏/设置/账号设置 |
| `GET /api/v1/user/points` | — | `PointsSummary` | 设置页积分卡、侧边栏 |
| `POST /api/v1/chat` | `{ mode, workspaceId?, message, history[] }` | `{ reply: ContentBlock[] }` | 聊天页 |
| `GET /api/v1/workspaces` | — | `Workspace[]` | TaskSheet |
| `GET /api/v1/tasks` | — | `CloudTask[]` | 侧边栏任务区 |

### 6.3 数据模型

```ts
interface UserProfile { nickname: string; phone: string; level: string; avatarColor: string }
interface PointsSummary {
  balance: number            // 3262.62
  nextMilestone: number      // 3800
  basic: { used: number; total: number }      // 0 / 500
  gifted: { used: number; total: number }     // 537.38 / 3300
}
interface Workspace { id: string; name: string; device?: string }
interface CloudTask { id: string; title: string; status: 'running'|'done'|'failed' }
interface ChatMessage {
  id: string
  role: 'user' | 'assistant'
  content: string            // 用户原文 / 助手的 blocks 来源
  blocks?: ContentBlock[]
  status: 'thinking' | 'done'
  createdAt: number
}
// AI 回复结构化内容(4 种 block 与设计稿语法一一对应)
type ContentBlock =
  | { type: 'text';    content: string }                  // 支持 **加粗** 内联标记
  | { type: 'heading'; content: string }
  | { type: 'table';   headers: string[]; rows: string[][] }
  | { type: 'list';    items: string[] }                  // 圆点列表
```

## 7. 设计令牌与主题

### 7.1 色彩令牌(common/theme/)

| 令牌 | 浅色 | 深色 | 用途 |
|---|---|---|---|
| `color.bg` | `#f2f2f2` / `#edf1f5` | `#111111` / `#171717` | 页面背景/分区背景 |
| `color.card` | `#ffffff` | `#1e1e1e` | 卡片 |
| `color.primary` | `#111827` | `#f3f4f6` | 主按钮/输入栏/选中分段 |
| `color.accent` | `#14b8a6` | `#2dd4bf` | 强调:选中态/进度条/链接/青色钮 |
| `color.text.primary` | `#111827` | `#f3f4f6` | 主文字 |
| `color.text.secondary` | `#6b7280` | `#9ca3af` | 次级文字 |
| `color.text.tertiary` | `#9ca3af` | `#6b7280` | 占位/说明 |
| 圆角 | 12(胶囊)/ 16(卡片)/ 20(弹层)/ 24(弹窗) | 同左 | — |
| 间距 | 4 基准单位(4/8/12/16/24) | 同左 | — |

落地方式:卡片类组件用 `resources/base|dark/element/color.json` 的 `$color:` 资源(自动随主题切换);动态纯色(选中态、深浅色推导色)用 ETS 令牌常量,深浅两套值按 `SettingsStore.theme` 切换时同步重算。

### 7.2 主题切换

`SettingsStore.theme` 三态 → `applicationContext.setColorMode(ColorMode.COLOR_MODE_LIGHT/DARK/NOT_SET)`;`dark/` 资源目录随系统生效。启动时从持久化(`@ohos.data.preferences`)恢复上次选择,默认"跟随系统"。

### 7.3 字体与图标

- 全部内置图标(SVG path)以 ArkUI `Path`/`SymbolGlyph` 或矢量资源实现,不引入图标库。
- 吉祥物 `RobotMascot` 按设计稿 SVG 转为 ArkUI 绘制,提供 2 种尺寸(登录页 208 / 其余页面 176)。

## 8. 组件清单

| 组件 | 说明 | 使用处 |
|---|---|---|
| `RobotMascot` | 吉祥物,2 尺寸(208/176) | 欢迎/登录/首页/一键登录 |
| `SocialLoginIcons` | 微信/QQ/企业版/其他 | 登录页 |
| `SegmentedControl` | 双段分段控件 | 首页/侧边栏 |
| `ChatBubble` | 用户/助手气泡 | 聊天页 |
| `MarkdownBlock` | 4 种 block 渲染 + **加粗**内联 + 深度思考折叠 | 聊天页 |
| `DataTable` | 表格卡片 + 工具条(复制/下载等 4 钮,本期留交互) | 聊天页 |
| `TaskSheet` | bindSheet 工作空间选择 | 首页(连接电脑模式) |
| `AgreementModal` | 协议弹窗(同意并登录/不同意) | 登录页 |
| `LoadingOverlay` | 白色毛玻璃遮罩 + 转圈 + "正在验证…" | 登录流程 |

## 9. 错误处理

- **网络层**:统一 `Result<T>`;超时 10s;401 → 清会话回登录页;其余错误码透传给页面。
- **页面层**:请求期间 loading(按钮禁用/遮罩/三点动画);失败 `promptAction.showToast` + 可重试;不阻塞已渲染内容。
- **空状态**:侧边栏任务区"暂无云端任务"、聊天空会话,按设计稿呈现。
- **离线场景**:Mock 模式无网络依赖;Real 模式网络失败提示"网络异常,请稍后重试",本地 Store 数据不回退。

## 10. 测试策略

- **单元测试**(`src/test`,hypium 本地执行):
  - `MarkdownBlock` 解析:加粗/标题/表格/列表,含边界(空输入、嵌套加粗、超长文本)。
  - `Store` 流转:登录成功/失败、401 登出、主题切换后 colorMode 值、会话 mode 切换。
  - 契约模型序列化:`ApiResponse` 解析合法/非法载荷。
  - `MockService` 返回结构与延迟行为。
- **UI 测试**(`src/ohosTest`,设备执行):
  - 冒烟链路:启动 → 欢迎页(跳过)→ 登录(勾选协议→手机号登录→一键登录)→ 首页 → 发送消息 → 聊天页渲染 → 返回 → 侧边栏 → 设置页主题切换(深浅断言)→ 账号设置。
  - 空状态断言:侧边栏任务区空态文本。

## 11. 实施顺序(建议)

1. 工程基础:分层目录、设计令牌、`resources/dark/`、路由骨架、HttpClient + `Result<T>`。
2. 契约与 Mock:4 个 Service 契约 + Mock 实现 + `ServiceFactory`。
3. Store 三件套 + 主题切换(含持久化)。
4. 组件库:吉祥物/分段控件/弹窗/遮罩/表格/气泡/MarkdownBlock。
5. 页面组装:欢迎 → 登录 → 一键登录 → 首页 → 聊天 → 侧边栏 → 设置 → 账号设置。
6. 测试补齐与深色全量走查。
