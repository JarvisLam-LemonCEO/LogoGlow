<p align="center">
  <img src="docs/app-icon.png" width="120" alt="LogoGlow 应用程序图标">
</p>
<h1 align="center">LogoGlow</h1>
<p align="center"><strong>让 MacBook Pro 的发光 Apple 标志展现更多可能。</strong></p>
<p align="center">原生 macOS 菜单栏灯光控制工具，提供可自订的灯光效果、音频感应及手动亮度控制。</p>
<p align="center"><a href="README.md">English</a> · <a href="README.zh-TW.md">繁體中文</a> · <strong>简体中文</strong></p>
<p align="center"><a href="https://github.com/JarvisLam-LemonCEO/LogoGlow/releases/latest">下载</a> · <a href="#functions">功能</a> · <a href="#gallery">画面截图</a> · <a href="#personalize">个人化</a> · <a href="#updates">更新</a> · <a href="#troubleshooting">故障排除</a></p>
<p align="center"><strong>v2.3.1</strong> · macOS 14.2+ · Apple Silicon／相容的发光标志硬件 · 免费，无订阅</p>

> **候选发行版本：** LogoGlow 使用未公开的 CoreBrightness 与上盖控制介面。截图为实际 v2.3.0 界面，并不代表所有实体灯光模式都能在每部 Mac 上运作。音乐权限、LED 行为、无外接屏幕的合盖操作及 DMG 安装仍需硬件验证。LogoGlow 为独立专案，与 Apple 或 Backglow 无隶属关系。

## v2.3.1 修复

- 新增合盖与睡眠的临时硬件关灯保护。两项合盖灯光功能均关闭时，后台唤醒不会授权亮灯。
- 移除合盖清理时的增亮指令，保留已选模式，确认开盖及内置屏幕唤醒后才恢复。
- 新增上盖及睡眠诊断与回归测试；普通灯光模式不会新增保持唤醒的请求。仍需在实体 Mac 上验证。

## v2.3.0 新功能

新增 12 种动画图案：极光（Aurora）、萤火虫（Firefly）、彗星（Comet）、海浪（Ocean）、三重脉冲（Triple Beat）、禅意（Zen）、阶梯（Staircase）、余晖（Afterglow）、雨滴（Raindrop）、余烬（Ember）、钟摆（Pendulum）及瀑流（Cascade）。共有 25 种动画图案，适用时另有恒亮选项。

| 图案 | 效果 |
| --- | --- |
| Aurora | 极光：柔和交叠的波浪 |
| Firefly | 萤火虫：短促的亮光 |
| Comet | 彗星：明亮脉冲与渐弱尾光 |
| Ocean | 海浪：有节奏的起伏 |
| Triple Beat | 三重脉冲：三次脉冲后停顿 |
| Zen | 禅意：缓慢柔和的呼吸 |
| Staircase | 阶梯：逐级增加亮度 |
| Afterglow | 余晖：快速亮起后缓慢淡出 |
| Raindrop | 雨滴：重复柔和脉冲 |
| Ember | 余烬：细微闪烁光芒 |
| Pendulum | 钟摆：对称三角波周期 |
| Cascade | 瀑流：逐次减弱的脉冲 |

| 功能 | 新设置 |
| --- | --- |
| Music 5.0 | 512 点 FFT、16 频带实时频谱、以频谱变化辅助节拍检测。 |
| 麦克风 2.0 | 噪声门限、灵敏度及响应时间。 |
| 心跳 2.0 | BPM、脉冲强度、单／双／三重节奏。 |
| 呼吸 2.0 | 吸气、屏息、呼气时间。 |
| 电池 2.0 | 自定义电量 0%、50%、100% 的亮度及插值曲线。 |
| 充电 2.0 | 充电中与充电完成的不同图案，暂停充电时恒亮。 |
| 睡眠灯 2.0 | 自定义亮度及呼吸周期，维持既有安全限制。 |
| 专注 2.0 | 单次计时或番茄钟专注、短休息及长休息时段。 |
| 倒数计时 2.0 | 暂停、继续、重新开始及具名计时器预设。 |
| 迎宾灯 2.0 | 分别设置启动、解锁及开盖图案，共用持续时间。 |

使用主菜单的滑块图标打开设置。新设置会自动保存并包含于偏好备份。新版本仍须在 Mac 上验证实体 LED 响应及音频权限。下方截图展示 v2.3.0 的实际界面。


## 安装

### 使用 DMG 安装

1. 前往 [**Releases 发行页面**](https://github.com/JarvisLam-LemonCEO/LogoGlow/releases)，如已发布，下载 `LogoGlow-2.3.1-arm64.dmg`。
2. 先结束旧版 LogoGlow，再开启磁碟映像文件，将 LogoGlow 拖动至「应用程序」文件夹。
3. 启动 LogoGlow，点选菜单栏中的实心灯泡图标。
4. 开启主电源开关并选择灯光模式。按 **?** 开启内建模式指南。

本机构建采用临时签署（ad-hoc），未经 Apple 公证。请勿停用 Gatekeeper 或 SIP，只安装来自可信来源的软件。如果发行版本没有 DMG，请参考[从源代码构建](#build)。

<a id="functions"></a>

## 应用程序功能

LogoGlow 提供一个主电源开关、独立亮度滑块，以及简洁的互斥效果开关。关闭效果后回到恒亮模式。可调整的功能旁有滑块图标，可开启专属设定页。主电源开关仅显示于主菜单。以鼠标右键点选菜单栏图标可使用电源及暂停操作。

| 分类 | 功能 | 说明 |
| --- | --- | --- |
| 基本 | **恒亮／关闭（Steady / Off）** | 保持固定亮度或持续关闭标志灯光。 |
| 基本 | **跟随屏幕亮度** | 同步内建屏幕亮度，包括 F1/F2 亮度键；关闭后恢复手动控制。 |
| 基本 | **电池** | 自定义三点电量与亮度曲线。 |
| 基本 | **充电** | 充电中及充电完成图案可分别设置；暂停充电恒亮，拔除电源时变暗。 |
| 合盖灯光 | **合盖亮灯** | Mac 合盖且维持唤醒时保持恒亮，支援电源或电池，受安全限制。实验性功能。 |
| 合盖灯光 | **睡眠灯** | 合盖但仍唤醒时柔和呼吸。实验性功能，并非真正睡眠中的灯光。 |
| 效果 | **呼吸** | 可调吸气、屏息及呼气时间。 |
| 效果 | **心跳** | 自定义 BPM、强度及节奏。 |
| 效果 | **音乐** | 随系统音频、节拍、渐强及高潮反应；五种响应风格、频段增益、估算 BPM、延迟、静音行为及音频预设。 |
| 效果 | **麦克风** | 依环境声音反应，需麦克风权限。 |
| 效果 | **图案** | 25 种动画波形、时间与亮度设定、具名预设和 JSON 导入／导出。 |
| 摩尔斯电码 | **摩尔斯电码播放器** | 输入消息，按播放／停止，或选择重复播放；可从滑块图标调整时间。 |
| 灯光选项 | **夜间模式** | 依时段限制最高亮度，保留目前效果。 |
| 灯光选项 | **迎宾灯** | 启动、解锁或开盖时播放短暂可自订动画。 |
| 灯光选项 | **锁定灯** | 锁定且唤醒时播放可自订效果，不阻止睡眠。 |
| 活动 | **倒数计时** | 小时、分钟、秒钟及可选完成动画。 |
| 活动 | **性能** | 反映 CPU 使用率。 |
| 活动 | **专注** | 专注计时期间逐渐变暗，完成时脉冲提示。 |
| 活动 | **进度** | 显示可信的本机脚本或快捷指令所回报的进度。 |
| 活动 | **会议** | 本机整合回报会议进行中时亮灯。 |
| 活动 | **通知** | 为本机通知信号自订灯光风格、时间及亮度，包含测试灯光按钮。 |

**其他控制：** 登录时启动、可自订 Option–Command 快捷键、菜单栏图标、跟随系统浅色／深色外观、英文／繁体中文／简体中文、灯光设定档、偏好设定导入／导出、暂停、可搜寻的模式指南及硬件诊断。音频分析在本机执行，不录音或传输。进度、会议及通知功能需要明确的本机信号，不会自动监控其他应用程序或通知中心。

<a id="gallery"></a>

## 画面截图

以下 23 张不重复的原始截图展示 LogoGlow **v2.3.0** 在 macOS 深色外观下的界面。点击缩略图可打开原始 844 × 1544 PNG 图片。完整菜单以三个滚动位置呈现。各语言版本共用英文界面截图，并附上本地化说明。截图仅供界面参考，不代表实体 LED 效果或硬件兼容性测试。

### 主菜单 — 完整模式

| 亮度与合盖灯光 | 灯光选项与效果 | 摩尔斯电码与活动 |
| :---: | :---: | :---: |
| <a href="docs/screenshots/v2.3.0/full-essentials.png"><img src="docs/screenshots/v2.3.0/full-essentials.png" width="230" alt="LogoGlow v2.3.0 — 亮度与合盖灯光"></a> | <a href="docs/screenshots/v2.3.0/full-effects.png"><img src="docs/screenshots/v2.3.0/full-effects.png" width="230" alt="LogoGlow v2.3.0 — 灯光选项与效果"></a> | <a href="docs/screenshots/v2.3.0/full-activity.png"><img src="docs/screenshots/v2.3.0/full-activity.png" width="230" alt="LogoGlow v2.3.0 — 摩尔斯电码与活动"></a> |

### 精简菜单与个性化

| 精简模式 | 自定义精简菜单 | 应用设置 |
| :---: | :---: | :---: |
| <a href="docs/screenshots/v2.3.0/compact-menu.png"><img src="docs/screenshots/v2.3.0/compact-menu.png" width="230" alt="LogoGlow v2.3.0 — 精简模式"></a> | <a href="docs/screenshots/v2.3.0/customize-compact-menu.png"><img src="docs/screenshots/v2.3.0/customize-compact-menu.png" width="230" alt="LogoGlow v2.3.0 — 自定义精简菜单"></a> | <a href="docs/screenshots/v2.3.0/app-settings.png"><img src="docs/screenshots/v2.3.0/app-settings.png" width="230" alt="LogoGlow v2.3.0 — 应用设置"></a> |

### 电源与合盖灯光

| 电池 2.0 — 亮度曲线 | 充电 2.0 — 独立效果 | 睡眠灯 2.0 |
| :---: | :---: | :---: |
| <a href="docs/screenshots/v2.3.0/battery.png"><img src="docs/screenshots/v2.3.0/battery.png" width="230" alt="LogoGlow v2.3.0 — 电池 2.0 — 亮度曲线"></a> | <a href="docs/screenshots/v2.3.0/charging.png"><img src="docs/screenshots/v2.3.0/charging.png" width="230" alt="LogoGlow v2.3.0 — 充电 2.0 — 独立效果"></a> | <a href="docs/screenshots/v2.3.0/sleep-light.png"><img src="docs/screenshots/v2.3.0/sleep-light.png" width="230" alt="LogoGlow v2.3.0 — 睡眠灯 2.0"></a> |

### 计划与事件灯光

| 夜间模式 | 迎宾灯 2.0 | 锁定灯 |
| :---: | :---: | :---: |
| <a href="docs/screenshots/v2.3.0/night-mode.png"><img src="docs/screenshots/v2.3.0/night-mode.png" width="230" alt="LogoGlow v2.3.0 — 夜间模式"></a> | <a href="docs/screenshots/v2.3.0/welcome-light.png"><img src="docs/screenshots/v2.3.0/welcome-light.png" width="230" alt="LogoGlow v2.3.0 — 迎宾灯 2.0"></a> | <a href="docs/screenshots/v2.3.0/lock-light.png"><img src="docs/screenshots/v2.3.0/lock-light.png" width="230" alt="LogoGlow v2.3.0 — 锁定灯"></a> |

### 呼吸与音频效果

| 呼吸 2.0 | 心跳 2.0 | Music 5.0 — FFT 频谱 |
| :---: | :---: | :---: |
| <a href="docs/screenshots/v2.3.0/breathe.png"><img src="docs/screenshots/v2.3.0/breathe.png" width="230" alt="LogoGlow v2.3.0 — 呼吸 2.0"></a> | <a href="docs/screenshots/v2.3.0/heartbeat.png"><img src="docs/screenshots/v2.3.0/heartbeat.png" width="230" alt="LogoGlow v2.3.0 — 心跳 2.0"></a> | <a href="docs/screenshots/v2.3.0/music.png"><img src="docs/screenshots/v2.3.0/music.png" width="230" alt="LogoGlow v2.3.0 — Music 5.0 — FFT 频谱"></a> |

### 麦克风、图案与摩尔斯电码

| 麦克风 2.0 | 图案 — 波形编辑器 | 摩尔斯电码 |
| :---: | :---: | :---: |
| <a href="docs/screenshots/v2.3.0/mic.png"><img src="docs/screenshots/v2.3.0/mic.png" width="230" alt="LogoGlow v2.3.0 — 麦克风 2.0"></a> | <a href="docs/screenshots/v2.3.0/pattern.png"><img src="docs/screenshots/v2.3.0/pattern.png" width="230" alt="LogoGlow v2.3.0 — 图案 — 波形编辑器"></a> | <a href="docs/screenshots/v2.3.0/morse-code.png"><img src="docs/screenshots/v2.3.0/morse-code.png" width="230" alt="LogoGlow v2.3.0 — 摩尔斯电码"></a> |

### 计时器与通知

| 专注 2.0 — 番茄钟选项 | 倒计时 2.0 — 计时器预设 | 通知（维持原有功能） |
| :---: | :---: | :---: |
| <a href="docs/screenshots/v2.3.0/focus.png"><img src="docs/screenshots/v2.3.0/focus.png" width="230" alt="LogoGlow v2.3.0 — 专注 2.0 — 番茄钟选项"></a> | <a href="docs/screenshots/v2.3.0/countdown.png"><img src="docs/screenshots/v2.3.0/countdown.png" width="230" alt="LogoGlow v2.3.0 — 倒计时 2.0 — 计时器预设"></a> | <a href="docs/screenshots/v2.3.0/notifications.png"><img src="docs/screenshots/v2.3.0/notifications.png" width="230" alt="LogoGlow v2.3.0 — 通知（维持原有功能）"></a> |

### 更新与模式指南

| 手动更新 | 可搜索的模式指南 |
| :---: | :---: |
| <a href="docs/screenshots/v2.3.0/updates.png"><img src="docs/screenshots/v2.3.0/updates.png" width="230" alt="LogoGlow v2.3.0 — 手动更新"></a> | <a href="docs/screenshots/v2.3.0/mode-guide.png"><img src="docs/screenshots/v2.3.0/mode-guide.png" width="230" alt="LogoGlow v2.3.0 — 可搜索的模式指南"></a> |

旧版截图保留于 `docs/screenshots/` 及 [`docs/screenshots/v2.2.7/`](docs/screenshots/v2.2.7/)，供历史参考。本次提供的精简菜单自定义截图有两张完全相同，因此仅展示一张。下方个性化章节仍说明完整菜单自定义方式，但本次未提供该页面的新版专属截图。


<a id="personalize"></a>

## 个人化主菜单

| 功能 | 使用方式 |
| --- | --- |
| 完整／精简（Full / Compact） | 在主标题下方切换。两者列高、间距、图标与标志预览相同，精简模式最多显示六项自选灯光功能。 |
| 自订完整菜单 | 齿轮 → 自订主菜单。拖动握把或名称移动功能，复选框控制显示或隐藏。 |
| 自订精简菜单 | 齿轮 → 自订精简菜单，或精简主画面的按钮。最多选六项；先取消一项才能加入另一项，可拖动排序。 |
| 动画排序 | 按住握把或名称并垂直移动，卡片随光标移动，其余列以动画重新排列，放开鼠标保存。支援减少动态效果。 |
| 即时预览 | 显示目前标志反馈；图案及通知另有独立画面模拟。 |
| 模式指南 | 按 **?**，以英文或所选中文搜寻功能名称或说明，点选整列展开内容。 |

完整与精简配置分开保存。隐藏功能不会停用其灯光。切换完整模式可操作精简模式中未显示但仍启用的功能。主电源、亮度滑块及全域控制不计入六项限制。

<a id="updates"></a>

## 检查更新

开启 **齿轮 → 更新 → 立即检查（Check now）**。如有较新的稳定版本，LogoGlow 显示更新提示、发行说明及更新按钮，按下即可在浏览器开启对应的 GitHub 发行页面。请手动下载并安装 DMG。不需要背景检查、预览版本、自动安装或 GitHub 访问令牌。

更新程式优先读取小型[发行信息档](https://github.com/JarvisLam-LemonCEO/LogoGlow/releases/latest/download/LogoGlow-update.json)，必要时才使用 GitHub REST API。若 API 暂时受到限制，使用「开启发行页面」直接前往下载页。仅支援 API 的旧版本可能需要先手动升级一次。

### 发布版本（维护者）

在相容 Mac 构建及测试，执行 `bash package.sh && open dist`，将以下**三个文件**附加到同一个 GitHub Release：

- `LogoGlow-2.3.1-arm64.dmg` — Apple Silicon 安装档。
- `LogoGlow-2.3.1-arm64.dmg.sha256` — 校验和。
- `LogoGlow-update.json` — 版本、安装档信息及应用程序内发行说明；不可更改档名。

打包前编辑 `release-notes.md`。使用相符标签 `v2.3.1`，完成测试后才以正式版本发布，并选择 **Set as latest release**。信息档描述预定的安装档，并非加密签章或已上传的独立证明。预设构建已包含仓库地址，无需 GitHub CLI。

## 详细文件及版本沿革

以下保留现行功能、构建、隐私与安全说明；历史版本内容以摘要呈现，完整逐项历史纪录请参阅 [英文 README](README.md)。较新版本的行为优先于早期版本。

| 版本 | 主要变更 |
| --- | --- |
| 2.2.7 | 移除所有设定滑块的原生刻度点，保留范围、增量、数值及辅助功能标签。主亮度滑块维持连续且无刻度。 |
| 2.2.6 | 两个菜单编辑器改用原生 AppKit 鼠标追踪。拖动时预览排序，放开才保存，切换页面取消未完成预览。尝试边缘滚动；若无法自动滚动，可用滚轮或触控板。 |
| 2.2.5 | 精简与完整模式统一图标、列高、间距、预览及面板高度。拖动时列移动动画、蓝色外框和方向箭头；此版移动时即保存，2.2.6 改为放开时保存。减少动态效果设定保留排序及方向提示。 |
| 2.2.4 | 新增独立精简菜单配置，最多六项，预设跟随屏幕亮度、电池、充电、呼吸、音乐、图案。两种配置各自保存，包含于备份。主开关等不计入限制。 |
| 2.2.3 | 完整／精简切换移至主画面，设定及指南不受影响。整列可点选，六点握把、圆角卡片及可见性复选框。 |
| 2.2.2 | 优先使用公开 JSON 发行信息档，不消耗 REST API 配额；HTTP 403/429 依响应标头设定持久重试期限。仍可手动查信息档或开启发行页。 |
| 2.2.1 | 初版精简介面、拖放排序、可搜寻的模式指南及双中文翻译；后续已统一介面大小。 |
| 2.2.0 | 自订主菜单、即时动画预览、启动时恢复上次模式、扩充双中文翻译、应用程序内发行说明。 |
| 2.1.5 | 专属更新页与提示点，移除自动检查及预览版本选项，仅有实际设定的功能显示滑块图标。 |
| 2.1.4 | 主亮度滑块移除刻度点。 |
| 2.1.3 | 内嵌预设 GitHub 仓库，检查最多 100 个公开发行版本，显示版本、检查时间及网络错误。现行版本只接受有 DMG 的稳定发行。 |
| 2.1.2 | 模式指南仅提供说明；独立模式设定页，倒数支援 HH:MM:SS，旧分钟设定相容。 |
| 2.1.x | 夜间模式、迎宾灯、锁定灯、倒数、Music 4.0、新图案、个人化及快捷指令整合。 |
| 2.0.0 | 移除 Smart、Automatic 及其规则；旧模式迁移至恒亮，保留内部原生恢复。手动更新、CI 构建及选用签署公证流程。 |
| 1.1.5 | 安装至应用程序后首次启动尝试注册登录项目一次；保留现有注册及使用者停用选择。 |
| 1.1.4 | 登录项目实际状态、待批准及错误提示；可开启系统登录项目。 |
| 1.1.3 | 主电源仅在主画面显示。 |
| 1.1.2 | 实心灯泡菜单栏图标。 |
| 1.1.1 | 黑色 MacBook 发光标志图标，保留 PNG 及 ICNS 资源。 |
| 1.1.0 | 跟随屏幕亮度，保留独立滑块；整合先前的图案、通知、摩尔斯电码及音频权限修正。 |
| 1.0.8 | 改用仅音频的 Core Audio taps，显示输入音量与状态。 |

## 进阶灯光功能

- **夜间模式：** 指定时段（含跨午夜）的独立亮度上限；起讫小时相同时停用计划。由主菜单开启并使用滑块图标设定。
- **迎宾灯：** 启动、解锁或开盖时播放可设定短图案，结束后恢复所选效果。
- **锁定灯：** 锁定且系统与显示器仍唤醒时运作，不建立防止睡眠的 assertion。一般睡眠、手动关闭、屏幕全暗与安全限制优先。
- **倒数计时：** 可设定 1 秒至 23 小时 59 分 59 秒；零值可编辑但不能启动。时间经过时变暗，完成播放 12 秒动画，然后进入微亮闲置。切换模式本身不启动计时器，切换页面不停止计时。
- 不提供 Network Activity、Thermal Light、Camera Light、Disk Activity、Smart 或 Automatic 使用者模式；保留 CPU 性能及合盖温度防护。

### Music 5.0

音乐编辑器包含 Adaptive、Bass、Rhythm、Ambient、Drop 五种响应风格，全频／低频／中频／高频选择，灵敏度及独立频段增益（0–2×）、估算 BPM、节拍同步开关、正向延迟补偿（0–500 ms）、三频段即时音量及具名音频预设。三频段读数为近似包络；Music 5.0 另有 512 点 FFT 与 16 频带实时图表。节拍以启发式方法估算；延迟只能增加等待时间，无法预测未来音频。静音时可选恒亮、变暗或接近关闭（最低支援 PWM，非硬件断电，以便继续撷取）。音频在本机分析，不录音。Core Audio 权限及 LED 反应需装置测试。

### 灯光图案

原有十三种图案（另加上述 12 种新图案）：Breathe（呼吸）、Heartbeat（心跳）、Wave（波浪）、Double pulse（双脉冲）、Single pulse（单脉冲）、Slow rise（缓升）、Beacon（信标）、Lighthouse（灯塔）、Echo（回声）、Candlelight（烛光）、Ripple（涟漪）、Slow Fade（慢速淡出）、Twin Wave（双波浪）。

| 新图案 | 效果 |
| --- | --- |
| Lighthouse | 一次较长的平滑扫亮 |
| Echo | 逐渐减弱的脉冲 |
| Candlelight | 可重复循环中的柔和不规则变化 |
| Ripple | 渐强波浪 |
| Slow Fade | 由亮至暗，然后开始新循环 |
| Twin Wave | 两个不同亮度的波浪 |

原有图案仍可用于图案、通知、迎宾灯、锁定灯及倒数。v2.3.0 新增的十二种图案可用于图案、充电、迎宾灯、锁定灯及倒数；通知保持原有选项（含恒亮）。

### 个人化及偏好设定

开启 **应用程序设定 → 个人化 → 外观与语言**，选择英文、繁体中文、简体中文或系统语言。应用程序菜单、编辑器、指南、教学、辅助功能标签、偏好设定对话框及已知状态消息均已本地化。系统错误与发行说明保留原语言，原生对话框跟随 macOS。菜单栏可选实心灯泡、LED、Apple、太阳或月亮图标。全域切换键可选 Option–Command + L/G/B/P/K；快捷键冲突可能导致注册失败。设定档保存目前模式、亮度、屏幕同步、图案、摩尔斯电码与音乐；不会开启涉及权限的整合，也不会改变合盖、锁定、夜间安全政策。

导入／导出经验证且具版本的 JSON 偏好设定。导入及重设须确认并结束程式，重新开启生效。备份含设定档及调整值，不会自动恢复系统权限或登录注册；合盖保持唤醒与本机脚本控制须重新确认。重设不改变系统权限或登录项目。首次启动教学会显示至关闭为止。右键或 Control 点选菜单栏图标可开关、暂停 15／30 分钟、恢复及结束。暂停使用暂时硬件关闭并可恢复，不阻止睡眠。预览画面更新与硬件控制分离（早期版本约每秒八次画面更新）；未测量实际节能效果。

### macOS 快捷指令

先开启 **应用程序设定 → 本机整合**。在快捷指令 App 建立「开启 URL」动作，可使用以下网址（无需 Python）：

- `logoglow://toggle`
- `logoglow://brightness?value=50`
- `logoglow://mode?value=Pattern`
- `logoglow://pause?value=15`
- `logoglow://resume`

必须明确允许本机整合；URL 不选择音频撷取或摩尔斯电码。允许后，任何本机应用程序均可呼叫。CLI 亦可使用。

**原生 App Intents（实验性替代构建）：** 安装完整 Xcode 及 XcodeGen 后，执行 `LOGOGLOW_NATIVE_SHORTCUTS=1 bash package.sh` 产生 Xcode target、构建 Toggle 与 Brightness 动作、检查 App Intents 元数据及打包。请于安装后在快捷指令测试。Linux 验证环境未编译此构建。

<a id="build"></a>

## 在 Mac 上构建及安装

1. 结束旧版 LogoGlow 及其他标志控制工具。如果旧应用程序仍控制淡入淡出，可先使用其 Automatic 模式。避免同时运行两个控制器。
2. 解压缩 ZIP，在终端输入 `cd `，把 `LogoGlow-v2.3.1` 文件夹拖进终端，再按 Return。
3. 如未安装 Apple 命令行工具，执行 `xcode-select --install`。
4. 构建并开启：

```sh
bash build.sh && open build/LogoGlow.app
```

如需 DMG：

```sh
bash package.sh
open dist/LogoGlow-2.3.1-$(uname -m).dmg
```

结束旧版后拖动至应用程序文件夹取代。依 Mac 架构原生构建，采用本机 ad-hoc 签署，非 Developer ID 签署或公证。ZIP 不包含实际 macOS 执行档或 DMG。请勿停用 Gatekeeper 或 SIP。最低部署版本为 macOS 14.2，实体效果需要相容硬件与私有 API。如编译失败，保留完整终端输出。

### 设定更新来源

预设仓库为 `JarvisLam-LemonCEO/LogoGlow`，即使 ZIP 没有 Git 资料也适用。一般构建执行 `bash package.sh`。明确环境变数或 CI 仓库优先。选用覆盖：

```bash
LOGOGLOW_GITHUB_REPOSITORY=YOUR_USERNAME/LogoGlow bash package.sh
```

请用有效 `owner/repository` 取代预留字串；无效地址会停止构建。GitHub Actions 自动设定。JSON 使用指定最新正式版；无有效信息档时 API 会比较最近 100 个发行版本，选择具有上传 DMG 的最高合格数字版本。排除草稿及预览版本；标签使用 `vMAJOR.MINOR.PATCH`。使用 GitHub 网页上传 DMG、校验和、信息档并在适当时设定最新版本。手动下载安装，不需 Git 指令。不得仅为让更新程式找到版本而将未测试构建标为稳定版。

### Developer ID 发布（选用）

依 Apple 指引取得 Developer ID Application 证书，安装至钥匙串并设定 `notarytool` 钥匙串设定档：

```bash
export LOGOGLOW_GITHUB_REPOSITORY=YOUR_USERNAME/LogoGlow
export LOGOGLOW_SIGN_IDENTITY='Developer ID Application: YOUR NAME (TEAMID)'
export LOGOGLOW_NOTARY_PROFILE='YOUR_KEYCHAIN_PROFILE'
bash notarize.sh
```

脚本签署辅助程式、App、DMG，提交公证、附加及验证票证、检查 Gatekeeper 并重建校验和。不会内嵌机密；不要提交签署证书。请在自己的 Mac 测试签署版本，强化执行环境可能限制私有框架。一般 `bash package.sh` 仍可作本机临时签署测试。GitHub Actions 只构建及上传测试 artifacts，不自动发布公开版本，以免跳过硬件验收。

## 主菜单与模式设定（现行行为）

主标题包含 LogoGlow 主开关及 **? 模式指南**。主菜单有单列互斥效果开关、精简摩尔斯电码播放器、不显示百分比的标志预览、亮度滑块、登录时启动及结束按钮。活动区预设收合，旧 Advanced 区已移除。切换模式不会显示额外说明或展开控制。合盖状态图标及必要错误消息保留作安全与故障排除。

按 **?** 开启唯读模式指南，每个模式皆可展开说明，并自动展开目前模式。滑块按钮开启专属编辑器，齿轮开启全域偏好及更新。返回箭头回到主菜单。应用程序跟随系统浅色／深色外观。关闭效果回到恒亮；无法控制硬件时，内部恢复模式恢复 macOS 原生灯光，不强行覆盖。手动关闭及上次灯光模式会保留；Music 仅在先前成功撷取时恢复，Mic 仅在已有权限时恢复，否则手动重试。专注及倒数不会重新启动计时器，单次摩尔斯电码不会重播，重复消息则可能恢复播放。旧 Agents、Smart、Automatic 选择和预设迁移至恒亮。

| 模式 | 详细行为 |
| --- | --- |
| 恒亮 | 使用独立映射与淡入淡出系数调整亮度，可同步内建显示器。 |
| 关闭 | 持续手动关闭，结束程式后仍保持关闭。 |
| 呼吸 | 可调吸气、屏息及呼气时间，最低亮度非零。 |
| 电池 | 亮度随剩余电量。 |
| 麦克风 | 环境声音包络，需麦克风权限。 |
| 音乐 | 系统音频五种响应风格，可调强度及亮度上限。 |
| 摩尔斯电码 | 可编辑文字转为点与划，可调点长、重复或单次播放。 |
| 充电 | 充电时呼吸，接上电源但未充电时恒亮，拔除电源时变暗。 |
| 性能 | 由 Mach 计数器取得整体 CPU 使用率，不是 GPU。 |
| 心跳 | 柔和双脉冲曲线。 |
| 图案 | 25 种动画图案；设定周期、最低亮度占峰值比例、峰值占主亮度上限比例。 |
| 专注 | 1–120 分钟，时间经过时变暗，完成时短暂柔和脉冲。 |
| 进度 | 明确的本机整合回报 0–1 进度，等待时微亮。 |
| 会议 | 明确的本机整合回报会议状态，等待时微亮。 |
| 通知 | 25 种动画图案加恒亮，2–20 秒提醒时间；不监控通知中心。 |
| 倒数 | 1 秒至 23 小时 59 分 59 秒，倒数时变暗，完成播放指定效果。 |

所有动画都是硬件淡入淡出的近似效果。即时预览反映淡入淡出系数，而非校准的实体亮度。环境安全限制、受保护系统状态、屏幕零亮度或真正睡眠可覆盖标志亮度。没有 RGB 硬件控制；快速节拍可能因硬件延迟落后，不含快速频闪。

### 模式指南与专属设定

- **登录时启动：** 使用 Apple `SMAppService`。安装至应用程序文件夹后，若需批准，前往系统设定 → 一般 → 登录项目。首次安装启动尝试注册一次；停用后不会自动重新注册。DMG 或构建文件夹启动不消耗首次尝试。若注册失败，可手动重试；开关反映真实注册状态。待批准的项目需系统允许才会启动。
- **恒亮／全域快捷键：** 选用 Option–Command–L（或 G/B/P/K），在本次会话于关闭及上次模式间切换。快捷键可能冲突；不监控输入或要求辅助功能权限。
- **外观：** 自动跟随 macOS 系统外观，没有独立外观选择器。
- **图案／预设：** 最多 50 组具名图案／亮度设定，可套用、删除及 JSON 导入／导出；导入资料验证范围。旧有效预设（包含摩尔斯电码）仍可载入，不含脚本权限或登录项目。音乐响应风格为独立偏好。
- **合盖亮灯／睡眠灯：** 主菜单分开的选用开关，合盖就绪状态、睡眠灯预览编辑器及指南说明；限制见下方。
- **诊断：** 复制硬件映射、淡入淡出状态、所选模式及状态信息以排解问题。

## 独立亮度及恢复

控制器读取原始 `LEPWMBrightnessNitsMapping`，将其保存于应用程序偏好、安装平坦映射，再要求 DisplayServices 以原本的内建屏幕亮度写入，使 CoreBrightness 重新整理映射。目标 LED 亮度由硬件淡入淡出系数设定，不会刻意变更屏幕亮度。会检查映射反馈（`PWMNitsPreRestriction`）；若无法安装或确认映射，内部退回原生 macOS 灯光，而非宣称可独立控制。暂停、关闭、进入原生恢复或结束时恢恢复始映射。如已有未知平坦映射但无备份，不会猜测出厂校准。请先结束其他 LED 控制器并重新开机。

若亮度仍跟随屏幕，使用应用程序设定中的「复制诊断」。测试时保持环境光不变。可使用 `ioreg -r -n bklb-backlight@0 -w0`（唯读）检查实体 LED 信息。如当机或强制结束后卡住，重新开启 LogoGlow、正常结束，必要时重新开机。Apple 公开的手动指令为 `sudo defaults delete com.apple.CoreBrightness LEBacklightMode`（恢复预设）及 `sudo defaults write com.apple.CoreBrightness LEBacklightMode -int 0`（关闭）。这些会影响所有账户，LogoGlow 不会执行。仅在必要时依 Apple 指引使用。

## 合盖亮灯及睡眠灯

- **合盖亮灯：** 维持选定恒亮亮度。开盖时开启，程式在电源或电池下自动准备，不需额外电源开关或启动会话按钮。
- **睡眠灯：** 可调呼吸周期及亮度（最高 45%）；两者皆开启时优先使用睡眠灯，采相同电源政策。
- **首次升级：** 旧合盖偏好会重设为关闭一次，因早期版本不会自动覆盖合盖睡眠。重新开启所需开关；新偏好会保存，之后符合条件时可自动准备。
- **外接显示器：** 若 macOS 已在合盖显示模式维持唤醒，不需要特殊辅助程式。接受两种电源来源，仍受正常显示及睡眠限制。
- **无外接屏幕（实验性）：** 选择恒亮或效果，开启合盖开关，在上盖开启时等待 **Ready（就绪）**。如有需要手动锁定，再于桌面合盖。重新开盖后，如仍启用且符合条件，辅助程式为下一次合盖自动准备。关闭两个合盖开关或主电源即结束辅助程式。仅接上／拔除充电器不会结束。需已知电源来源、至少 20% 电量及安全温度状态。每次会话自准备起最多 30 分钟（不是自合盖起）。逾时或开盖时失败，须关闭再开启合盖灯光重试；不会无限续期。维持唤醒会消耗更多电量。

独立的 `LogoGlowLidGuard` 执行档使用两个 IOPM assertions 及未公开的 root-domain clamshell sleep switch，参考 [LogoLight](https://github.com/Ark0N/LogoLight/blob/main/docs/corebrightnessd.md) 与 [Apple XNU](https://github.com/apple-oss-distributions/xnu/blob/main/iokit/Kernel/RootDomainUserClient.cpp) 的逆向工程文件。这是暂时的全系统合盖睡眠覆盖，并非真正睡眠灯光。不需 sudo、持久 `pmset` 变更、特权辅助程式或 SIP 变更。Guard 需要 App 心跳信号；管道 EOF、心跳遗失、逾时、未知电源、低／未知电量、严重热压力或接上显示器时尝试清理。正常结束、真正睡眠、主电源关闭、重新开盖也结束暂时会话。辅助程式异常退出时，App 尝试紧急清理，清理失败会阻止再次准备。外接显示器上线时 Guard 避免清除共用睡眠位元，使正常合盖显示模式可继续。不要同时执行其他合盖睡眠工具。如两个程序都被强制终止，或清理失败，搬运前重新开机。**合盖灯光开启时绝不可将 Mac 合盖放入袋中。** 必要时手动锁定屏幕；覆盖睡眠可能改变正常锁定行为。

控制器在合盖时保留已套用的亮度映射，符合条件时重新套用标志专用合盖覆盖，并保持键盘背光关闭。两模式取决于私有 CoreBrightness 介面、电源管理及 LED 硬件限制。真正睡眠时 LED 关闭。实际 Mac 编译及测试仍待完成；自动准备并不代表先前的实体 LED 问题已修复。灯光失败时开盖、停用两个开关、复制诊断，再正常结束。若睡眠行为异常，重新开机。可在开盖时于睡眠灯编辑器预览十秒呼吸效果。

## 音频隐私及权限

Mic 使用 AVAudioEngine，需麦克风权限。Music 使用 Core Audio process taps（macOS 14.2 或以上），只需系统音频录制权限，不撷取屏幕。音频保留于记忆体，不录制或传输。切换模式、锁定屏幕或进入正常睡眠会停止撷取。响应风格采启发式：Bass 随低频能量、Rhythm 估算重复起音、Ambient 随整体能量、Drop 在渐强后强调大起音、Adaptive 结合特征。受保护媒体或不可访问音频路径可能无法撷取。同步受硬件淡入淡出影响，可增加正向延迟，未实作自动延迟校准。如被拒绝，在系统设定 → 隐私权与安全性授权，必要时重开。

<a id="troubleshooting"></a>

## 音乐权限故障排除

1. 结束所有旧版 LogoGlow。将新版安装至 `/Applications` 并固定从该处启动。
2. 开启 Music，在 macOS 询问时允许系统音频录制。Core Audio 自行要求权限，不使用屏幕撷取预检。
3. 播放歌曲，开启音乐编辑器。输入音量与状态区分无回呼、静音及正在接收音频；仅静音无法确定权限被拒绝。
4. 检查系统设定 → 隐私权与安全性 → 屏幕与系统音频录制，包括仅系统音频区（若有）。依 macOS 提示结束并重开、重新选择 Music 或按 Retry audio。请勿停用系统安全性或授予不相关的麦克风权限。
5. 若听到音乐但输入音量没有反应，复制诊断并记下输出装置及 macOS 版本。若音量有反应而标志不亮，测试恒亮与独立映射状态。更换 ad-hoc 构建后可能需要重新授权。

Apple 参考：https://developer.apple.com/documentation/coreaudio/capturing-system-audio-with-core-audio-taps

## 图案及通知编辑器

点选图案或通知旁的滑块图标（通知位于活动区）。选择波形，设定周期（2–15 秒）、最低亮度占峰值百分比及峰值占主滑块百分比。硬件淡入淡出下限约 2%；亮度并非校准实体亮度。图表展示一个正规化周期，标志预览显示即时淡入淡出系数。按 Play pattern 启用设定图案，选中时调整即时生效。以预设保存及载入图案。

通知有独立设定，另有恒亮风格及 2–20 秒提醒时间。Test light 选择通知并开始本机预览，Stop test 停止。提醒完成后回到微亮等待状态。真实信号依其到期时间与所选提醒时间较早者停止。自动保存设定；测试不会允许本机脚本或读取其他应用程序。实际信号须明确开启本机整合。

## 摩尔斯电码

1. 在主菜单效果区下方找到摩尔斯电码专区（自订排序可能不同）；不需要独立开关或编辑器。
2. 输入最多 80 个正规化字符。小写转大写，空白正规化。支援 A–Z、0–9、空格、`. , ? ! / - ( ) @ '`。编辑器显示即时点划预览。
3. 可用旁边滑块设定点长（0.60–1.50 秒，预设 0.75）。划长为三倍，字内间隔一单位、字母间三单位、单字间七单位、重复暂停七单位。
4. 按 **Play** 或 Return 验证、保存并立即播放当前文字。无效文字显示错误，不会取代上次有效播放。Stop 停止并返回恒亮。点选圆形 Repeat 按钮循环（启用时反白）；否则单次传送后返回恒亮。新安装预设单次，旧重复偏好保留。主亮度滑块设定峰值。

LED 间隔使用接近全暗（2% 淡入淡出系数），而非反覆改变持久电源模式。实体硬件播放近似，实际时间取决于私有介面。锁定／睡眠中断一般效果，再次符合条件时从头播放。合盖恒亮／呼吸优先。除了实体灯光，不使用音频、网络或消息传输。避免在光敏感人士附近使用闪烁效果。

## 移除旧代理程式 hooks（选用迁移）

Agents 不再是模式，App 不再安装或轮询 hooks，也不自动修改代码代理设定。若先前连接过代理，停止代理会话并于解压缩的源代码文件夹执行相符清理指令：

```sh
/usr/bin/python3 Migration/remove-legacy-agent-hooks.py claude
/usr/bin/python3 Migration/remove-legacy-agent-hooks.py codex
```

迁移仅移除旧 LogoGlow hook 指令，保留不相关设定并建立备份。检查变更后重启受影响代理。两者解除连接后可手动移除旧 `~/Library/Application Support/LogoGlow/Agents` 文件夹。新安装不需执行。

## 本机 CLI／macOS 快捷指令

在应用程序设定 → 本机整合开启 **Allow local scripts and Shortcuts**。执行 App。指令为本机单指令信箱消息，30 秒后到期；启用或启动时忽略旧指令。指令之间至少间隔 0.5 秒，避免轮询前覆盖。没有 localhost 伺服器、网络连接埠或验证服务。同一使用者账户下的任何程序均可写入这些文件，非必要请保持关闭。

从源代码文件夹执行：

```sh
/usr/bin/python3 Hooks/logoglowctl.py mode Steady
/usr/bin/python3 Hooks/logoglowctl.py mode "Morse Code"
/usr/bin/python3 Hooks/logoglowctl.py brightness 45
/usr/bin/python3 Hooks/logoglowctl.py toggle
/usr/bin/python3 Hooks/logoglowctl.py focus 25
```

已安装的 App 请使用 `/usr/bin/python3 /Applications/LogoGlow.app/Contents/Resources/logoglowctl.py` 加上相同参数。在 Apple 快捷指令建立「执行 Shell 脚本」动作并使用完整路径（如需要，在快捷指令中允许脚本）。预设构建没有原生 App Intents 或 AppleScript 字典；参考上述实验性替代构建。

使用进度、会议及通知模式时，先选对应模式，再由自己信任的脚本或快捷指令发送信号：

```sh
/usr/bin/python3 Hooks/logoglowctl.py signal progress 0.42 --ttl 60
/usr/bin/python3 Hooks/logoglowctl.py signal meeting 1 --ttl 300
/usr/bin/python3 Hooks/logoglowctl.py signal meeting 0 --ttl 1
/usr/bin/python3 Hooks/logoglowctl.py signal notification 1 --ttl 12
```

定期更新进度；会议进行中须于 TTL 到期前更新。通知维持设定的 2–20 秒，若信号较早到期则提前停止（范例 TTL 12 秒）。不自动侦测 Zoom、FaceTime、Teams、通知中心、下载或导出；这些都是明确整合点。信号值 0–1，TTL 1–3600 秒。本机 JSON 位于 `~/Library/Application Support/LogoGlow/Control`。停用脚本控制即忽略所有信号。

## 模拟及可携式测试

```sh
bash test.sh
# After building on macOS, quit the regular app before using simulation:
LOGOGLOW_SIMULATE=1 ./build/LogoGlow.app/Contents/MacOS/LogoGlow
```

模拟使用独立偏好，不载入／写入 CoreBrightness 或要求音频撷取；停用 CLI、登录及快捷键设定。合成亮度与电源状态，但不模拟真实合盖。可携式测试涵盖音频起音／静音、受限图案、旧模式迁移、版本比较、信号到期、预设编码及验证、Python 指令验证、摩尔斯电码编码与时间、旧 hooks 清理、合盖电源／显示条件、独立电源或电池资格、电量、温度及逾时防护。Objective-C 辅助程式、核心呼叫、watchdog 清理及真实睡眠转换不能在 Linux 执行。Swift 语法分析不等于 macOS 型别检查。在 macOS 执行 `bash build.sh` 测试编译及 `bash package.sh` 建立 DMG。硬件验收见 [RELEASE_CHECKLIST.md](RELEASE_CHECKLIST.md)（完整源代码包含此档）。

## 尚待验证及不包含的功能

- macOS SDK 型别检查、实体 PROLED 硬件验证、音频延迟测量、权限、登录项目、全域快捷键，以及 Mac 上的 DMG 验证。
- Developer ID 签署及公证需要 Apple Developer 证书。更新程式可提示但不自动安装；发行说明及系统错误保留原语言。没有 GPU 计量、自动会议／通知／下载侦测、真正睡眠 LED、预设构建的原生快捷指令 intents 或 AppleScript 字典，以及自动音频延迟校准。
- 候选版本使用私有 CoreBrightness 介面，无法保证未来 macOS 相容性。硬件效果失败时自动原生恢复；请正常结束以恢复保存的映射。完成验收清单前不可作为稳定版发布。

## 参考资料

- Apple Support 标志控制：https://support.apple.com/en-us/149248
- LogoLight（MIT）逆向工程：https://github.com/Ark0N/LogoLight/blob/main/docs/corebrightnessd.md
- Apple Core Audio taps：https://developer.apple.com/documentation/coreaudio/capturing-system-audio-with-core-audio-taps
- Apple SMAppService：https://developer.apple.com/documentation/servicemanagement/smappservice
- Backglow 功能比较：https://backglow.app/
