# AGENTS.md — 给在这个仓库里工作的 agent

本仓库给 Rex（macOS App）做多语言界面：把翻译表注入 App 包的副本并 ad-hoc 重签，**不改 Rex 的程序代码**。原理、覆盖范围和注意事项见 `README.md`，这里只写干活时必须遵守的规则。

## 仓库结构

```
install.sh                一键安装：构建副本 + 安装 Rex 动作；--uninstall 卸载
locales/<lang>.lproj/Localizable.strings   翻译表：key 是 SwiftUI 字面量的英文原文，value 是译文
locales/<lang>.lproj/InfoPlist.strings     App 显示名（"Rex zh-CN" 等）
bin/localize.sh   构建副本：复制 → 注入全部语言 → 改 Info.plist → 重签 → 可选启动（--lang 选语言）
bin/launch.sh     以指定语言启动已构建的副本（--restart 先结束该副本的全部实例；--quit 退出全部实例；--list 列出语言）
bin/install-rex-actions.sh  把插件装到 ~/.config/rex/plugins/rex-i18n.lua，并在 ~/.config/rex/init.lua 里加一行 dofile 加载（幂等，只替换标记区块）
plugin-rex-i18n/rex-i18n.lua  Rex 集成插件：命令面板动作 rex_i18n_launch / rex_i18n_rebuild / rex_i18n_quit 及快捷键
tools/find-untranslated.py       找出还没翻译的界面文字：默认精确解析设置搜索索引，--all 宽泛模式，--lang 指定语言
tools/zh-hant-from-zh-hans.py    从 zh-Hans 生成 zh-Hant（OpenCC + 术语表）
```

现有语言：`zh-Hans`、`zh-Hant`、`ja`、`ko`、`fr`、`de`、`es`、`it`、`pt-BR`、`ru`。

`REX-VERSION` 记录翻译表适配的 Rex 版本（当前 1.0.2，构建 2522）。`bin/localize.sh` 发现源 App 版本不同会提示；在新版本下确认各语言显示正常后，更新这个文件和两份 README 顶部的适配版本表。

文档有两种语言，内容必须同步更新：`README.md` 是英文，`README-zh_CN.md` 是简体中文；顶部有互相链接的语言切换行。改了其中一份就要改另一份。

## 常用命令

```sh
bin/localize.sh                      # 构建副本 ~/Applications/Rex-i18n.app（含全部语言）
bin/localize.sh --lang ja --launch   # 构建并以某语言启动
bin/launch.sh --lang ko              # 不重新构建，再启动一个某语言的实例
tools/find-untranslated.py --lang ja # 检查某语言还有哪些设置项没翻译
tools/find-untranslated.py --all     # 列出二进制里所有像界面文字的英文（维护用，噪声较多）
/tmp/opencc-venv/bin/python tools/zh-hant-from-zh-hans.py   # 重新生成繁体（需要 OpenCC，见脚本头部）
plutil -lint locales/zh-Hans.lproj/Localizable.strings       # 校验 .strings 语法
```

Rex 更新后的流程：`bin/localize.sh --lang <语言> --launch` 重建 → `tools/find-untranslated.py --all` 找新增文字 → 翻译并追加 → 再重建。

## 硬性规则

1. **翻译表的 key 不能改。** key 必须与英文原文逐字一致，包括 `…`、`’`、句末标点；带占位符的条目保留 `%@`、`%lld`。只改 value。
2. **所有语言的 key 集合保持一致。** 新增条目时所有语言都要加（繁体可通过脚本重新生成）；删除时同样。核对：`for l in locales/*.lproj; do echo "$l $(grep -c ' = "' $l/Localizable.strings)"; done`
3. **`zh-Hant.lproj` 是生成文件，不要手改。** 改了 zh-Hans 之后运行 `tools/zh-hant-from-zh-hans.py` 重新生成；要调整台湾用语就改该脚本里的 `TERMS` 术语表。
4. **`.strings` 格式**：UTF-8，每行一条 `"key" = "value";`，不要把两条写在一行，文件以换行结尾。改完用 `plutil -lint` 校验。查重复 key 只能用 `bin/localize.sh` 里的 Python 检查，**不要用 `sort | uniq -d`**（macOS 的排序规则忽略标点，会把 `"Settings"` 和 `"Settings…"` 误判为重复）。
5. **改了翻译表必须重新运行 `bin/localize.sh`**：资源改动会让签名失效，副本要重签才能启动。
6. **不要动正式版。** 不修改 `/Applications/Rex.app`，不结束它的进程（用 `pgrep -f 'Rex.app/Contents/MacOS/Rex'` 可以看到它）。只操作 `~/Applications/Rex-i18n.app` 和它自己的进程（`pgrep -f 'Rex-i18n.app/Contents/MacOS/Rex'`）。
7. **不要在副本的界面里改设置。** 副本与正式版共用同一个 bundle ID 和同一份 UserDefaults（`~/Library/Preferences/com.superlogical.rex.plist`），在副本里改选项会直接写进正式版配置。副本只用来查看界面。
8. **语言只通过启动参数选择。** `-AppleLanguages "(<lang>)"` 写在 `open --args` 里，只影响该进程；不要改系统语言或正式版的 per-app 语言设置。

## Rex 集成

翻译本身不能做成 Rex 插件（Rex 的扩展机制都在服务端，碰不到 App 包）。`plugin-rex-i18n/rex-i18n.lua` 只是把使用流程做成 Rex 动作：通过 `rex.exec` 调用 `bin/launch.sh` / `bin/localize.sh`，用 `rex.ui.pick` 选语言。改了它之后运行 `bin/install-rex-actions.sh` 重新安装，并用 `rex actions | grep rex_i18n`、`rex keymap | grep rex_i18n` 确认。结束副本进程只用 `bin/launch.sh --quit`（锚定可执行文件路径匹配），不要在 Lua 里用 `pkill -f` 做子串匹配——会误杀命令行里恰好含有该路径的 shell。Rex 不会自动扫描 `~/.config/rex/plugins`，所以 `init.lua` 里必须保留 `dofile` 那一行。

## 语言约定

脚本（`install.sh`、`bin/*.sh`、`tools/*.py`）和 `plugin-rex-i18n/rex-i18n.lua` 的注释、输出信息、命令面板动作标题**只用英文**，不要出现中文。中文只出现在翻译表（`locales/`）、繁体术语表的数据部分和中文文档里。

## 翻译规范

- 简体中文术语：pane = 面板，tab = 标签，session = 会话，host = 主机，split = 分屏，padding = 留白，Quick Terminal = 快速终端，floating window = 浮动窗口，pane header = 面板标题栏。Copy = 拷贝（Duplicate 才是"复制"）。
- 保留英文：Agent、skill、shell、Tailscale、Dock、Display P3、Insert Path、Go to Anything，以及 App 图标备选名（Rexie、Bright、Twilight、Vibe、Shell、Spookie）。
- 一个 key 在不同语境下含义不同、无法两全时，宁可不译（例如 `Light` 既是"浅色"也是字重"细体"，中文版没有这一条）。
- 日语、韩语按 macOS 系统术语（コピー/ペースト/ウインドウ，복사/붙여넣기/윈도우 等）；法语、德语、西班牙语、意大利语、葡萄牙语（巴西）、俄语也按各自语言的 macOS 系统术语。

## 已知的覆盖盲区

以下文字在 Rex 代码里是普通 `String`，不会走 `Localizable.strings`，翻译表里有没有都不会生效，不必花时间：下拉/分段控件的选项值（Always、Normal、Block/Bar/Underline 等）、主窗口侧栏和面板头的文字（New Session、New Tab、Hide Sidebar、Close Pane 等）、File/Edit/View/Window/Help 菜单名、设置搜索的说明和关键词、`rex` 命令行和服务器输出。

另外，Swift 把不超过 15 字节的字符串内联在代码里，`strings` 提取不到（如 `Back`、`General`、`Cursor style`）。要发现这类漏翻，只能在运行中的副本里查看界面，然后把英文原文直接加进翻译表。

## 验证方式

- 构建后 `codesign --verify --deep --strict ~/Applications/Rex-i18n.app` 应通过（脚本已包含）。
- 启动后用辅助功能读取副本的设置窗口（或 `lsappinfo info -only pid,name <PID>` 看显示名，如 "Rex ja"）确认语言生效。同一 bundle 的多个实例按 PID 区分：`ps -o args= -p <PID>` 能看到各自的 `-AppleLanguages`。

## 提交

提交信息用英文，第一行一句话说明改动（参考 `git log`）。
