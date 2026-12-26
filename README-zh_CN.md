[English](README.md) | **简体中文**

# rex-i18n — Rex 的多语言界面（非官方）

给 [Rex](https://superlogical.com)（macOS 版）加上多种界面语言。**不修改 Rex 的程序代码**，只往 App 包里注入本地化资源，再用 ad-hoc 方式重新签名，做成一个独立的副本 `Rex-i18n.app`。原始的 `/Applications/Rex.app` 不受影响。

## 快速开始（一键安装）

前提：macOS 15 及以上、Rex 已安装在 `/Applications/Rex.app`，以及 `curl`（macOS 自带）。`rex` 命令行是可选的（只影响命令面板动作的安装）。

```sh
curl -fsSL https://raw.githubusercontent.com/elonnzhang/rex-i18n/main/install.sh | bash -s -- --launch
```

这条命令会把仓库下载到 `~/.rex-i18n`，构建包含全部十种语言（简体中文、繁体中文、日语、韩语、法语、德语、西班牙语、意大利语、巴西葡萄牙语、俄语）的 `~/Applications/Rex-i18n.app`，并以简体中文启动一个副本实例。请保留 `~/.rex-i18n` 目录：安装的 Rex Action 会引用其中的脚本。

换一种启动语言，或者只构建不启动：

```sh
curl -fsSL https://raw.githubusercontent.com/elonnzhang/rex-i18n/main/install.sh | bash -s -- --lang ja --launch   # 以日语启动
curl -fsSL https://raw.githubusercontent.com/elonnzhang/rex-i18n/main/install.sh | bash -s --                      # 只构建，不启动
curl -fsSL https://raw.githubusercontent.com/elonnzhang/rex-i18n/main/install.sh | bash -s -- --uninstall          # 删除副本和 Rex 动作（不影响正式版）
```

首次安装后也可以直接运行 `~/.rex-i18n/install.sh`（参数相同）。此后随时可以用 `~/.rex-i18n/bin/launch.sh --lang <zh-Hans|zh-Hant|ja|ko|fr|de|es|it|pt-BR|ru>` 以任意语言启动，几种语言可以同时运行。如果 PATH 里有 `rex` 命令，还会同时安装三个命令面板动作（见下文「作为 Rex 动作使用」）。详细说明、Rex 更新后的重建方法以及手动用法见下文各节。

<details>
<summary>备选方式：从 git clone 安装</summary>

```sh
git clone https://github.com/elonnzhang/rex-i18n.git ~/rex-i18n && ~/rex-i18n/install.sh --launch
```

</details>

## 界面截图

简体中文和韩语的设置窗口：

<table>
<tr>
<td><img src="imgs/settings.png" width="480" alt="简体中文设置窗口"></td>
<td><img src="imgs/settings-ko.png" width="480" alt="韩语设置窗口"></td>
</tr>
<tr>
<td align="center">简体中文</td>
<td align="center">韩语</td>
</tr>
</table>

命令面板里的 Rex 动作：

<img src="imgs/rex-plugin.png" width="480" alt="命令面板里的 Rex i18n 动作">

## 当前适配版本

| | |
|---|---|
| Rex App 版本 | **1.0.2**（`CFBundleVersion` 2522，arm64，`LSMinimumSystemVersion` 15.0） |
| 适配 / 验证日期 | 2026-12-26，在 macOS 27.4 上验证 |
| 翻译覆盖 | 设置搜索索引 90 / 90 项全部覆盖；简体 670 条、繁体 670 条、日语 671 条、韩语 671 条、法语 670 条、德语 670 条、西班牙语 670 条、意大利语 670 条、巴西葡萄牙语 670 条、俄语 670 条 |
| 版本标记文件 | `REX-VERSION`（内容为 `1.0.2`） |

查看本机安装的 Rex 版本：

```sh
/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' /Applications/Rex.app/Contents/Info.plist
```

`bin/localize.sh` 构建时会比对源 App 的版本和 `REX-VERSION`：一致则继续；不一致会提示"可能有新增或改动的文字"，并建议运行 `tools/find-untranslated.py --all` 检查。Rex 是自动更新的，更新后界面文字可能增减，翻译表需要跟着维护（见「维护：Rex 更新后」）。

## 提供的语言

| 语言 | 目录 | 显示名 | 说明 |
|---|---|---|---|
| 简体中文 | `locales/zh-Hans.lproj` | Rex zh-CN | 670 条，人工翻译 |
| 繁体中文（台湾） | `locales/zh-Hant.lproj` | Rex zh-TW | 由 zh-Hans 经 OpenCC 转换 + 术语表校正生成 |
| 日语 | `locales/ja.lproj` | Rex ja | 671 条，人工翻译 |
| 韩语 | `locales/ko.lproj` | Rex ko | 671 条，人工翻译 |
| 法语 | `locales/fr.lproj` | Rex fr | 670 条，AI 辅助翻译（欢迎母语者校对） |
| 德语 | `locales/de.lproj` | Rex de | 670 条，AI 辅助翻译（欢迎母语者校对） |
| 西班牙语 | `locales/es.lproj` | Rex es | 670 条，AI 辅助翻译（欢迎母语者校对） |
| 意大利语 | `locales/it.lproj` | Rex it | 670 条，AI 辅助翻译（欢迎母语者校对） |
| 巴西葡萄牙语 | `locales/pt-BR.lproj` | Rex pt-BR | 670 条，AI 辅助翻译（欢迎母语者校对） |
| 俄语 | `locales/ru.lproj` | Rex ru | 670 条，AI 辅助翻译（欢迎母语者校对） |

> 非官方做法。Rex 每次自动更新都会覆盖掉改动，需要重新运行一次 `bin/localize.sh`。

## 原理

Rex 的界面用 SwiftUI 写，`Text("…")`、`Toggle("…")`、`Label("…")`、`.help("…")` 这类字面量在运行时会以**英文原文为 key** 去 `Bundle.main` 的 `Localizable.strings` 里查找翻译。Rex 本身没有带任何 `.lproj`（`Info.plist` 里只有 `CFBundleDevelopmentRegion = en`），所以查不到就显示英文。

因此只要：

1. 在 `Contents/Resources/` 里放入 `<语言>.lproj/Localizable.strings`（key = 英文原文，value = 译文）；
2. 在 `Info.plist` 里用 `CFBundleLocalizations` 声明这些语言，并打开 `CFBundleAllowMixedLocalizations`；
3. 让进程以相应语言运行（启动参数 `-AppleLanguages`）。

界面就会显示该语言。`InfoPlist.strings` 同理，用来本地化 App 的显示名（菜单栏里的 "Rex zh-CN"、"Rex ja" 等）。

改动 App 包会让原有签名失效，所以要用 ad-hoc 方式重签。Rex 的 entitlements 只有 `com.apple.security.*`（摄像头、麦克风、通讯录、日历、定位、照片、Apple Events），没有 keychain access group 和 `com.apple.developer.*`，ad-hoc 重签后可以正常启动。

## 仓库内容

```
install.sh                一键安装：构建副本 + 安装 Rex 动作（--uninstall 卸载）
REX-VERSION               翻译表适配的 Rex 版本（localize.sh 用于比对）
locales/
  zh-Hans.lproj/          简体中文：Localizable.strings + InfoPlist.strings
  zh-Hant.lproj/          繁体中文（生成文件，勿手改）
  ja.lproj/  ko.lproj/    日语、韩语
  fr.lproj/  de.lproj/    法语、德语
  es.lproj/  it.lproj/    西班牙语、意大利语
  pt-BR.lproj/  ru.lproj/ 巴西葡萄牙语、俄语
bin/localize.sh           构建副本：复制 → 注入全部语言 → 改 Info.plist → 重签 → 可选启动
bin/launch.sh             以指定语言启动已构建的副本（不重新构建，可多语言同时运行）；--quit 退出全部实例，--list 列出语言
bin/install-rex-actions.sh  把插件装到 ~/.config/rex/plugins/rex-i18n.lua，并在 ~/.config/rex/init.lua 里加载它：命令面板动作和快捷键
plugin-rex-i18n/rex-i18n.lua          Rex 集成插件：3 个 Rex 动作（启动 / 重建 / 退出多语言副本）
tools/find-untranslated.py      找出某语言还没翻译的界面文字（维护用）
tools/zh-hant-from-zh-hans.py   从 zh-Hans 生成 zh-Hant
imgs/                     文档中使用的截图
AGENTS.md                 给 agent 的仓库规则
```

`bin/localize.sh` 做的事：

| 步骤 | 命令 / 改动 |
|---|---|
| 版本检查 | 比对源 App 的 `CFBundleShortVersionString` 与 `REX-VERSION`，不一致时提示 |
| 复制 | `ditto --clone /Applications/Rex.app ~/Applications/Rex-i18n.app`（APFS clone，未改动的文件与原包共享数据块，副本几乎不占额外空间） |
| 注入 | `ditto locales/<lang>.lproj <副本>/Contents/Resources/<lang>.lproj`（所有语言） |
| Info.plist | `CFBundleLocalizations = [en, locales/ 下的每个 .lproj]`、`CFBundleAllowMixedLocalizations = true` |
| 重签 | `codesign --force --deep --sign - --preserve-metadata=entitlements,flags <副本>` |
| 启动（可选） | `open -n -a <副本> --args -AppleLanguages "(<lang>)" -SUEnableAutomaticChecks NO` |

`-AppleLanguages` 写在启动参数里，只对该进程生效，**不会改动系统语言，也不会影响正式版**。`-SUEnableAutomaticChecks NO` 关闭该进程的 Sparkle 自动更新检查。

## 一键安装

```sh
./install.sh                      # 构建副本 + 安装 Rex 命令面板动作
./install.sh --launch             # 同上，并以简体中文启动一个副本实例
./install.sh --lang ja --launch   # 指定启动语言
./install.sh --uninstall          # 退出并删除副本、移除 Rex 动作（不影响正式版）
```

`install.sh` 依次做：预检（macOS、Rex 版本与 `REX-VERSION` 比对）→ 构建 `~/Applications/Rex-i18n.app` → 把 Rex 插件装到 `~/.config/rex/plugins/rex-i18n.lua` 并在 `~/.config/rex/init.lua` 里加载它（找不到 `rex` 命令时自动跳过）→ 打印使用说明。只想重建副本时用下面的 `bin/localize.sh`。

## 使用

```sh
# 只构建副本（包含全部语言），不启动
bin/localize.sh

# 构建并以简体中文启动
bin/localize.sh --launch

# 构建并指定启动语言
bin/localize.sh --lang ja --launch

# 副本已构建好时，直接以某种语言再启动一个实例（几种语言可以同时运行）
bin/launch.sh --lang ko
bin/launch.sh --lang zh-Hant

# 重启副本（结束该副本的全部实例后以指定语言启动）
bin/launch.sh --lang zh-Hans --restart
```

启动后菜单栏显示对应语言的 App 名（**Rex zh-CN / Rex zh-TW / Rex ja / Rex ko / Rex fr / …**），和正式版同时运行、互不干扰。退出某个实例：在它里面按 ⌘Q。删除副本：把 `~/Applications/Rex-i18n.app` 拖到废纸篓。

## 作为 Rex Action 使用（命令面板 / 快捷键）

Rex 没有"App 插件"接口——它的扩展机制是从 `init.lua`（以及它加载的文件，比如 `~/.config/rex/plugins` 里的插件）加载的 Lua 动作和快捷键、`rex do` 脚本，以及 `rex.ui.pick` 这类命令面板提示，这些都运行在服务端，碰不到 App 包里的 `Localizable.strings`。所以**翻译本身不能做成 Rex 插件**，但可以把使用流程做成 Rex 动作：

```sh
bin/install-rex-actions.sh   # 写入 ~/.config/rex/plugins/rex-i18n.lua，在 init.lua 里加载它，并执行 rex config reload
```

安装后命令面板（⇧⌘P）里多出三个动作（脚本和动作标题只用英文）：

| 动作 | 作用 | 快捷键 |
|---|---|---|
| `rex_i18n_launch`（Rex i18n: Launch Multilingual Copy…） | 弹出语言选择，启动一个副本实例（不重新构建，约 3 秒） | ⌥⌘I |
| `rex_i18n_rebuild`（Rex i18n: Rebuild Multilingual Copy…） | 弹出语言选择，基于当前 `/Applications/Rex.app` 重新构建并重启（约 10–20 秒） | ⇧⌥⌘I |
| `rex_i18n_quit`（Rex i18n: Quit All Multilingual Copies） | 结束副本的全部实例，不影响正式版 | — |

语言列表来自副本里的 `InfoPlist.strings`（通过 `launch.sh --list`），所以新增语言后不需要改 Lua。动作也接受 `lang` 参数以便脚本调用：`rex do rex_i18n_launch lang=ja`。

安装脚本是幂等的：把渲染好的插件复制到 `~/.config/rex/plugins/rex-i18n.lua`，在 `init.lua` 里只保留一个标记为 `rex-i18n` 的小区块（一行 `dofile`）；如果 `init.lua` 里还有你自己的配置，会原样保留。Rex 不会自动扫描 plugins 目录，所以需要这一行来加载。要改快捷键，改 `plugin-rex-i18n/rex-i18n.lua` 末尾的 `rex.bind` 两行后重新安装。`plugin-rex-i18n/rex-i18n.lua` 是模板，`@REPO@` 占位符在安装时填成仓库的实际路径。

## 新增一种语言

1. 复制一份翻译表：`cp -r locales/zh-Hans.lproj locales/<语言ID>.lproj`（语言 ID 用 [BCP 47](https://developer.apple.com/library/archive/documentation/MacOSX/Conceptual/BPInternational/LanguageandLocaleIDs/LanguageandLocaleIDs.html)，如 `fr`、`de`、`zh-HK`）。
2. 翻译 `Localizable.strings` 的 value，**key 必须与英文原文逐字一致**（含 `…`、`’`、句末标点；占位符 `%@`、`%lld` 保留）。
3. 编辑 `InfoPlist.strings`，把显示名改成如 `"Rex fr"`。
4. `bin/localize.sh --lang <语言ID> --launch` 重建并启动。

繁体中文不用手翻：修改 zh-Hans 后运行 `tools/zh-hant-from-zh-hans.py` 重新生成（需要 OpenCC，见脚本头部说明）。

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
- 同一个英文 key 在不同语境下含义不同时只能取其一（例如 `Light` 既是"浅色"也是字重"细体"）。zh-Hans/zh-Hant 以及 fr、de、es、it、pt-BR、ru 里删掉了这类歧义 key；日语「ライト」、韩语「라이트」两种语境都成立，所以保留。

## 维护：Rex 更新后

1. 正式版更新到新版本后，运行 `bin/localize.sh --lang <语言> --launch`，副本会基于新版本重建；脚本会提示版本与 `REX-VERSION` 不一致。
2. 运行 `tools/find-untranslated.py --lang <语言>`：默认解析二进制里的设置搜索索引，精确列出该语言还没翻译的设置项；加 `--all` 则列出所有像界面文字的英文，人工筛选后翻译，追加到对应的 `Localizable.strings`。
3. 不超过 15 字节的短标签（如 `Back`、`General`）提取不到，需要在运行中的副本里看哪里还是英文，直接把英文原文加进翻译表。
4. 确认新版本下各语言显示正常后，把新版本号写入 `REX-VERSION`，并更新本文件顶部的「当前适配版本」。
5. 修改翻译表后重新运行 `bin/localize.sh`（资源文件改动后必须重签）。改了 zh-Hans 记得重新生成 zh-Hant。
6. 各种语言的 key 集合应保持一致，可以用下面的命令核对：
   ```sh
   for l in locales/*.lproj; do echo "$l $(grep -c ' = "' $l/Localizable.strings)"; done
   ```

## 翻译规范（简体中文）

- 术语：pane = 面板，tab = 标签，session = 会话，host = 主机，split = 分屏，padding = 留白，Quick Terminal = 快速终端，floating window = 浮动窗口，pane header = 面板标题栏。
- 保留英文：Agent、skill、shell、Tailscale、Dock、Display P3、Insert Path、Go to Anything，以及 App 图标的备选名（Rexie、Bright、Twilight、Vibe、Shell、Spookie）。
- Apple 惯用译法：Copy = 拷贝（Duplicate 才是"复制"）、Paste = 粘贴、Save = 存储、Full Screen = 全屏幕、Home Folder = 个人文件夹、Reveal in Finder = 在 Finder 中显示、Reduce Motion = 减弱动态效果。
- 不要用 `sort | uniq -d` 查重复 key：macOS 的排序规则会忽略标点，把 `"Settings"` 和 `"Settings…"` 误判为重复。`bin/localize.sh` 里的 Python 检查是精确的。
