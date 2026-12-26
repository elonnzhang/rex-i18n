# rex-i18n — Rex 的简体中文界面（非官方）

给 [Rex](https://superlogical.com)（macOS 版）加一份简体中文界面。**不修改 Rex 的程序代码**，只往 App 包里注入一份本地化资源，再用 ad-hoc 方式重新签名，做成一个独立的副本 `Rex zh-CN`。原始的 `/Applications/Rex.app` 不受影响。

> 非官方做法。Rex 每次自动更新都会覆盖掉改动，需要重新运行一次 `bin/localize.sh`。

## 原理

Rex 的界面用 SwiftUI 写，`Text("…")`、`Toggle("…")`、`Label("…")`、`.help("…")` 这类字面量在运行时会以**英文原文为 key** 去 `Bundle.main` 的 `Localizable.strings` 里查找翻译。Rex 本身没有带任何 `.lproj`（`Info.plist` 里只有 `CFBundleDevelopmentRegion = en`），所以查不到就显示英文。

因此只要：

1. 在 `Contents/Resources/` 里放入 `zh-Hans.lproj/Localizable.strings`（key = 英文原文，value = 中文）；
2. 在 `Info.plist` 里声明 `CFBundleLocalizations` 含 `zh-Hans`，并打开 `CFBundleAllowMixedLocalizations`；
3. 让这个进程以简体中文运行。

界面就会显示中文。`InfoPlist.strings` 同理，用来本地化 App 的显示名。

改动 App 包会让原有签名失效，所以要用 ad-hoc 方式重签。Rex 的 entitlements 只有 `com.apple.security.*`（摄像头、麦克风、通讯录、日历、定位、照片、Apple Events），没有 keychain access group 和 `com.apple.developer.*`，ad-hoc 重签后可以正常启动。

## 仓库内容

```
zh-Hans.lproj/
  Localizable.strings     翻译表：648 条，key 为英文原文
  InfoPlist.strings       App 显示名："Rex zh-CN"
bin/localize.sh           构建副本：复制 → 注入 → 改 Info.plist → 重签 → 可选启动
tools/find-untranslated.py  从 Rex 二进制里找出尚未翻译的界面字面量（维护用）
```

`bin/localize.sh` 做的事：

| 步骤 | 命令 / 改动 |
|---|---|
| 复制 | `ditto /Applications/Rex.app ~/Applications/Rex-zh.app` |
| 注入 | `ditto zh-Hans.lproj  <副本>/Contents/Resources/zh-Hans.lproj` |
| Info.plist | 新增 `CFBundleLocalizations = [en, zh-Hans]`、`CFBundleAllowMixedLocalizations = true` |
| 重签 | `codesign --force --deep --sign - --preserve-metadata=entitlements,flags <副本>` |
| 启动（可选） | `open -n -a <副本> --args -AppleLanguages "(zh-Hans)" -SUEnableAutomaticChecks NO` |

`-AppleLanguages` 写在启动参数里，只对副本这个进程生效，**不会改动系统语言，也不会影响正式版**。`-SUEnableAutomaticChecks NO` 关闭该进程的 Sparkle 自动更新检查。

## 使用

```sh
# 构建副本（不启动）
bin/localize.sh

# 构建并启动
bin/localize.sh --launch

# 指定来源和输出位置
bin/localize.sh --source /Applications/Rex.app --dest ~/Applications/Rex-zh.app --launch
```

启动后菜单栏会显示 **Rex zh-CN**，和正式版同时运行、互不干扰。退出副本：在它里面按 ⌘Q。删除副本：把 `~/Applications/Rex-zh.app` 拖到废纸篓。

## 覆盖范围

**能翻译**：设置窗口的分区标题、开关 / 滑块 / 弹出菜单的标签和说明文字、按钮、窗口标题、设置搜索框、App 显示名。

**翻不到**（代码里是普通 `String`，不走本地化查找）：

- 下拉框、分段控件的**选项值**：Always、Normal、Block / Bar / Underline、Stable / Preview / Snapshot 等；
- **主窗口**侧栏和面板头的文字：New Session、New Tab、Command Palette、Hide Sidebar、Close Pane 等；
- 菜单栏的 File / Edit / View / Window / Help（来自 nib）；
- 设置搜索的说明和关键词；
- `rex` 命令行、Rex Server 的输出、引导流程。

这些只能由开发者在代码里改用可本地化的字符串。

## 注意事项

- **副本和正式版共用同一份设置**（相同的 bundle ID `com.superlogical.rex`，同一个 `~/Library/Preferences/com.superlogical.rex.plist`）。在副本里改设置会直接写到正式版的配置里——副本只用来看界面，不要在里面改选项。
- 副本的「登录时打开 Rex」会显示为关，因为登录项是按 App 路径注册的；不要在副本里打开它。
- 副本是 ad-hoc 签名，首次启动如果被 Gatekeeper 拦下，右键 App →「打开」即可。
- Sparkle 自动更新会用新版本整个替换 App，汉化随之丢失；正式版（`/Applications/Rex.app`）的更新不受影响。
- 未验证的风险：passkey / Tailscale 登录状态依赖钥匙串里按签名授权的条目，ad-hoc 签名的副本可能读不到。副本里如果显示未登录，属正常现象，用正式版登录即可。
- 同一个英文 key 在不同语境下含义不同时（例如 `Light` 既是"浅色"也是字重"细体"），只能取其一或干脆不译；翻译表里已删掉这类歧义 key。

## 维护：Rex 更新后

1. 正式版更新到新版本后，重新运行 `bin/localize.sh --launch`，副本就会基于新版本重建。
2. 新版本可能新增界面文字。运行 `tools/find-untranslated.py`，它会从二进制里列出"像界面文字、但翻译表里还没有"的英文，人工筛选后翻译，追加到 `zh-Hans.lproj/Localizable.strings`。
3. 不超过 15 字节的短标签（如 `Back`、`General`）提取不到，需要在运行中的副本里看哪里还是英文，直接把英文原文加进翻译表。
4. 修改翻译表后重新运行 `bin/localize.sh`（资源文件改动后必须重签）。

## 翻译规范

- 术语：pane = 面板，tab = 标签，session = 会话，host = 主机，split = 分屏，padding = 留白，Quick Terminal = 快速终端，floating window = 浮动窗口，pane header = 面板标题栏。
- 保留英文：Agent、skill、shell、Tailscale、Dock、Display P3、Insert Path、Go to Anything，以及 App 图标的备选名（Rexie、Bright、Twilight、Vibe、Shell、Spookie）。
- Apple 惯用译法：Copy = 拷贝（Duplicate 才是"复制"）、Paste = 粘贴、Save = 存储、Full Screen = 全屏幕、Home Folder = 个人文件夹、Reveal in Finder = 在 Finder 中显示、Reduce Motion = 减弱动态效果。
- key 必须和英文原文逐字一致（包括 `…`、`’`、句末标点），带占位符的保留 `%@`、`%lld`。
- 不要用 `sort | uniq -d` 查重复 key：macOS 的排序规则会忽略标点，把 `"Settings"` 和 `"Settings…"` 误判为重复。`bin/localize.sh` 里的 Python 检查是精确的。
