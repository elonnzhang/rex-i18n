**English** | [简体中文](README-zh_CN.md)

# rex-i18n — Unofficial multilingual UI for Rex

Adds interface languages to [Rex](https://superlogical.com) for macOS. **No program code is modified**: localization resources are injected into a copy of the app bundle, which is then re-signed ad hoc and saved as a separate `Rex-i18n.app`. The original `/Applications/Rex.app` is untouched.

## Quick start (one-step install)

Requirements: macOS 15+, [Rex](https://superlogical.com) installed at `/Applications/Rex.app`, and `curl` (built into macOS). The `rex` CLI is optional (needed only for the command-palette actions).

```sh
curl -fsSL https://raw.githubusercontent.com/elonnzhang/rex-i18n/main/install.sh | bash -s -- --launch
```

This downloads the repository into `~/.rex-i18n`, builds `~/Applications/Rex-i18n.app` with all ten languages (Simplified Chinese, Traditional Chinese, Japanese, Korean, French, German, Spanish, Italian, Brazilian Portuguese, Russian), and launches an instance in Simplified Chinese. Keep the `~/.rex-i18n` directory: the Rex actions point to the scripts inside it.

Choose another launch language or skip launching:

```sh
curl -fsSL https://raw.githubusercontent.com/elonnzhang/rex-i18n/main/install.sh | bash -s -- --lang ja --launch   # launch in Japanese
curl -fsSL https://raw.githubusercontent.com/elonnzhang/rex-i18n/main/install.sh | bash -s --                      # build only, do not launch
curl -fsSL https://raw.githubusercontent.com/elonnzhang/rex-i18n/main/install.sh | bash -s -- --uninstall          # remove the copy and the Rex actions (official app untouched)
```

After the first install you can also run `~/.rex-i18n/install.sh` directly (with the same options). Launch any language at any time with `~/.rex-i18n/bin/launch.sh --lang <zh-Hans|zh-Hant|ja|ko|fr|de|es|it|pt-BR|ru>`; several languages can run side by side. If `rex` is on your PATH, three command-palette actions are also installed (see "Rex actions" below). For details, rebuilds after a Rex update, and manual usage, see the sections below.

<details>
<summary>Alternative: install from a git clone</summary>

```sh
git clone https://github.com/elonnzhang/rex-i18n.git ~/rex-i18n && ~/rex-i18n/install.sh --launch
```

</details>

## Screenshots

Settings window in Simplified Chinese and Korean:

<table>
<tr>
<td><img src="imgs/settings.png" width="480" alt="Rex settings in Simplified Chinese"></td>
<td><img src="imgs/settings-ko.png" width="480" alt="Rex settings in Korean"></td>
</tr>
<tr>
<td align="center">Simplified Chinese</td>
<td align="center">Korean</td>
</tr>
</table>

The Rex actions in the command palette:

<img src="imgs/rex-plugin.png" width="480" alt="Rex i18n actions in the command palette">

## Currently adapted version

| | |
|---|---|
| Rex app version | **1.0.2** (`CFBundleVersion` 2522, arm64, `LSMinimumSystemVersion` 15.0) |
| Adapted / verified | 2026-12-26, verified on macOS 27.4 |
| Coverage | All 90 / 90 items of the Settings search index; zh-Hans 670 strings, zh-Hant 670, ja 671, ko 671, fr 670, de 670, es 670, it 670, pt-BR 670, ru 670 |
| Version marker | `REX-VERSION` (contains `1.0.2`) |

Check the Rex version installed on your Mac:

```sh
/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' /Applications/Rex.app/Contents/Info.plist
```

`bin/localize.sh` compares the source app's version with `REX-VERSION` when building. If they differ it warns that strings may have been added or changed and suggests running `tools/find-untranslated.py --all`. Rex updates itself automatically, and interface strings can change between versions, so the translation tables need maintaining after updates (see "Maintenance: after a Rex update").

## Available languages

| Language | Directory | Display name | Notes |
|---|---|---|---|
| Simplified Chinese | `locales/zh-Hans.lproj` | Rex zh-CN | 670 strings, translated by hand |
| Traditional Chinese (Taiwan) | `locales/zh-Hant.lproj` | Rex zh-TW | Generated from zh-Hans via OpenCC plus a Taiwan-terminology correction table |
| Japanese | `locales/ja.lproj` | Rex ja | 671 strings, translated by hand |
| Korean | `locales/ko.lproj` | Rex ko | 671 strings, translated by hand |
| French | `locales/fr.lproj` | Rex fr | 670 strings, AI-assisted translation (native review welcome) |
| German | `locales/de.lproj` | Rex de | 670 strings, AI-assisted translation (native review welcome) |
| Spanish | `locales/es.lproj` | Rex es | 670 strings, AI-assisted translation (native review welcome) |
| Italian | `locales/it.lproj` | Rex it | 670 strings, AI-assisted translation (native review welcome) |
| Brazilian Portuguese | `locales/pt-BR.lproj` | Rex pt-BR | 670 strings, AI-assisted translation (native review welcome) |
| Russian | `locales/ru.lproj` | Rex ru | 670 strings, AI-assisted translation (native review welcome) |

> Unofficial approach. Every Rex auto-update overwrites the changes; run `bin/localize.sh` again afterwards.

## How it works

Rex's UI is written in SwiftUI. String literals such as `Text("…")`, `Toggle("…")`, `Label("…")` and `.help("…")` are looked up at runtime in `Bundle.main`'s `Localizable.strings`, **using the English text itself as the key**. Rex ships without any `.lproj` (`Info.plist` only has `CFBundleDevelopmentRegion = en`), so nothing is found and English is shown.

So all it takes is:

1. Put `<language>.lproj/Localizable.strings` under `Contents/Resources/` (key = English text, value = translation);
2. Declare those languages in `Info.plist` via `CFBundleLocalizations` and turn on `CFBundleAllowMixedLocalizations`;
3. Run the process in that language (launch argument `-AppleLanguages`).

`InfoPlist.strings` works the same way and localizes the app's display name ("Rex zh-CN", "Rex ja", … in the menu bar).

Modifying the bundle invalidates the original signature, hence the ad-hoc re-sign. Rex's entitlements are only `com.apple.security.*` (camera, microphone, address book, calendars, location, photos, Apple Events) — no keychain access groups and no `com.apple.developer.*` — so an ad-hoc-signed copy launches normally.

## Repository layout

```
install.sh                One-step install: build the copy + install the Rex actions (--uninstall to remove)
REX-VERSION               Rex version the translation tables are adapted to (compared by localize.sh)
locales/
  zh-Hans.lproj/          Simplified Chinese: Localizable.strings + InfoPlist.strings
  zh-Hant.lproj/          Traditional Chinese (generated file, do not edit by hand)
  ja.lproj/  ko.lproj/    Japanese, Korean
  fr.lproj/  de.lproj/    French, German
  es.lproj/  it.lproj/    Spanish, Italian
  pt-BR.lproj/  ru.lproj/ Brazilian Portuguese, Russian
bin/localize.sh           Build the copy: copy → inject all languages → edit Info.plist → re-sign → optional launch
bin/launch.sh             Launch the built copy in a given language (no rebuild; several languages can run side by side); --quit quits all instances, --list lists languages
bin/install-rex-actions.sh  Install the plugin into ~/.config/rex/plugins/rex-i18n.lua and load it from ~/.config/rex/init.lua: command-palette actions and shortcuts
plugin-rex-i18n/rex-i18n.lua  Rex integration plugin: 3 Rex actions (launch / rebuild / quit the multilingual copy)
tools/find-untranslated.py      Find UI strings not yet translated for a language (maintenance)
tools/zh-hant-from-zh-hans.py   Generate zh-Hant from zh-Hans
imgs/                     Screenshots used in the READMEs
AGENTS.md                 Rules for coding agents working in this repo (in Chinese)
```

What `bin/localize.sh` does:

| Step | Command / change |
|---|---|
| Version check | Compare the source app's `CFBundleShortVersionString` with `REX-VERSION`, warn on mismatch |
| Copy | `ditto --clone /Applications/Rex.app ~/Applications/Rex-i18n.app` (APFS clone: unchanged files share blocks with the original, so the copy takes almost no extra disk space) |
| Inject | `ditto locales/<lang>.lproj <copy>/Contents/Resources/<lang>.lproj` (all languages) |
| Info.plist | `CFBundleLocalizations = [en, <every .lproj under locales/>]`, `CFBundleAllowMixedLocalizations = true` |
| Re-sign | `codesign --force --deep --sign - --preserve-metadata=entitlements,flags <copy>` |
| Launch (optional) | `open -n -a <copy> --args -AppleLanguages "(<lang>)" -SUEnableAutomaticChecks NO` |

`-AppleLanguages` is a launch argument that applies to that process only — **it does not change the system language and does not affect the official app**. `-SUEnableAutomaticChecks NO` disables Sparkle's automatic update checks for that process.

## One-step install

```sh
./install.sh                      # Build the copy + install the command-palette actions
./install.sh --launch             # Same, then launch an instance in Simplified Chinese
./install.sh --lang ja --launch   # Choose the launch language
./install.sh --uninstall          # Quit and delete the copy, remove the Rex actions (the official app is untouched)
```

`install.sh` runs a preflight check (macOS, Rex version vs. `REX-VERSION`), builds `~/Applications/Rex-i18n.app`, installs the Rex plugin into `~/.config/rex/plugins/rex-i18n.lua` and loads it from `~/.config/rex/init.lua` (skipped automatically if the `rex` command is not found), and prints usage notes. To rebuild the copy only, use `bin/localize.sh` below.

## Usage

```sh
# Build the copy (all languages included) without launching
bin/localize.sh

# Build and launch in Simplified Chinese
bin/localize.sh --launch

# Build and launch in a specific language
bin/localize.sh --lang ja --launch

# Once the copy is built, launch another instance in any language (several can run side by side)
bin/launch.sh --lang ko
bin/launch.sh --lang zh-Hant

# Restart the copy (quit all of its instances, then launch in the given language)
bin/launch.sh --lang zh-Hans --restart
```

The menu bar shows the localized app name (**Rex zh-CN / Rex zh-TW / Rex ja / Rex ko / Rex fr / …**); the copies run alongside the official app without interfering with it. Quit an instance with ⌘Q inside it. Delete the copy by moving `~/Applications/Rex-i18n.app` to the Trash.

## Rex actions (command palette / shortcuts)

Rex has no "app plugin" interface. Its extension mechanisms are Lua actions and shortcuts loaded from `init.lua` (and files it loads, such as plugins in `~/.config/rex/plugins`), `rex do` scripts, and command-palette prompts such as `rex.ui.pick` — all of which run on the server and cannot reach `Localizable.strings` inside the app bundle. So **the translations themselves cannot be a Rex plugin**, but the workflow can be exposed as Rex actions:

```sh
bin/install-rex-actions.sh   # Write ~/.config/rex/plugins/rex-i18n.lua, load it from init.lua, run rex config reload
```

After installing, three actions appear in the command palette (⇧⌘P):

| Action | What it does | Shortcut |
|---|---|---|
| `rex_i18n_launch` ("Rex i18n: Launch Multilingual Copy…") | Prompts for a language and launches an instance of the copy (no rebuild, about 3 seconds) | ⌥⌘I |
| `rex_i18n_rebuild` ("Rex i18n: Rebuild Multilingual Copy…") | Prompts for a language, rebuilds the copy from the current `/Applications/Rex.app` and relaunches it (10–20 seconds) | ⇧⌥⌘I |
| `rex_i18n_quit` ("Rex i18n: Quit All Multilingual Copies") | Quits every instance of the copy; the official app is unaffected | — |

The language list is read from the copy's `InfoPlist.strings` (via `launch.sh --list`), so adding a language requires no Lua changes. The actions also accept a `lang` argument for scripting: `rex do rex_i18n_launch lang=ja`.

The installer is idempotent: it copies the rendered plugin to `~/.config/rex/plugins/rex-i18n.lua` and keeps only a small block marked `rex-i18n` (a `dofile` line) in `init.lua`; any other configuration of your own in that file is preserved. Rex does not scan the plugins directory on its own, which is why that line is needed. To change the shortcuts, edit the two `rex.bind` lines at the end of `plugin-rex-i18n/rex-i18n.lua` and reinstall. `plugin-rex-i18n/rex-i18n.lua` is a template — the `@REPO@` placeholder is filled in with the repository's actual path at install time.

## Adding a language

1. Copy a translation table: `cp -r locales/zh-Hans.lproj locales/<language-id>.lproj` (use a [BCP 47](https://developer.apple.com/library/archive/documentation/MacOSX/Conceptual/BPInternational/LanguageandLocaleIDs/LanguageandLocaleIDs.html) ID such as `fr`, `de`, `zh-HK`).
2. Translate the values in `Localizable.strings`. **Keys must match the English source text exactly** (including `…`, `’` and trailing punctuation; keep placeholders such as `%@` and `%lld`).
3. Edit `InfoPlist.strings` and set the display name, e.g. `"Rex fr"`.
4. Rebuild and launch with `bin/localize.sh --lang <language-id> --launch`.

Traditional Chinese needs no manual translation: after changing zh-Hans, run `tools/zh-hant-from-zh-hans.py` to regenerate it (requires OpenCC; see the header of the script).

## Coverage

**Translatable**: Settings window section headings, labels and help text of toggles / sliders / pop-ups, buttons, window titles, the Settings search field, and the app display name.

**Not translatable** (plain `String` values in the code, bypassing the localization lookup):

- **Option values** of pop-up menus and segmented controls: Always, Normal, Block / Bar / Underline, Stable / Preview / Snapshot, …
- **Main window** sidebar and pane-header text: New Session, New Tab, Command Palette, Hide Sidebar, Close Pane, …
- The File / Edit / View / Window / Help menu titles (from a nib);
- Settings search descriptions and keywords;
- The `rex` command line, Rex Server output, and onboarding.

These can only be fixed by the developers switching to localizable strings.

## Caveats

- **The copy shares its settings with the official app** (same bundle ID `com.superlogical.rex`, same `~/Library/Preferences/com.superlogical.rex.plist`). Changing a setting in the copy writes straight into the official app's preferences — use the copy to look at the UI only.
- "Open Rex at login" shows as off in the copy because login items are registered per app path; do not turn it on in the copy.
- The copy is ad-hoc signed. If Gatekeeper blocks the first launch, right-click the app and choose "Open".
- Sparkle auto-updates replace the whole app with the new version, wiping the localization; updates of the official app (`/Applications/Rex.app`) are unaffected.
- Unverified risk: passkey / Tailscale sign-in state depends on keychain items authorized by code signature, which an ad-hoc-signed copy may not be able to read. If the copy appears signed out, that is expected — sign in with the official app.
- When one English key has different meanings in different contexts, only one translation is possible (e.g. `Light` means both the light color scheme and the light font weight). zh-Hans/zh-Hant and the tables for fr, de, es, it, pt-BR and ru drop such ambiguous keys; Japanese 「ライト」 and Korean 「라이트」 work in both contexts, so they are kept.

## Maintenance: after a Rex update

1. Once the official app has updated, run `bin/localize.sh --lang <language> --launch` to rebuild the copy from the new version; the script warns when the version differs from `REX-VERSION`.
2. Run `tools/find-untranslated.py --lang <language>`: by default it parses the Settings search index in the binary and lists exactly which settings are still untranslated in that language; `--all` lists every English string that looks like UI text for manual review. Translate and append them to the matching `Localizable.strings`.
3. Labels of 15 bytes or less (e.g. `Back`, `General`) cannot be extracted; look at the running copy to see what is still English and add the exact English text to the table.
4. After confirming that every language displays correctly on the new version, write the new version number into `REX-VERSION` and update "Currently adapted version" at the top of this file.
5. After editing a translation table, run `bin/localize.sh` again (resource changes require re-signing). After changing zh-Hans, regenerate zh-Hant.
6. Keep the key sets of all languages in sync; check with:
   ```sh
   for l in locales/*.lproj; do echo "$l $(grep -c ' = "' $l/Localizable.strings)"; done
   ```

## Translation guidelines (Simplified Chinese)

- Terminology: pane = 面板, tab = 标签, session = 会话, host = 主机, split = 分屏, padding = 留白, Quick Terminal = 快速终端, floating window = 浮动窗口, pane header = 面板标题栏.
- Keep in English: Agent, skill, shell, Tailscale, Dock, Display P3, Insert Path, Go to Anything, and the alternate app-icon names (Rexie, Bright, Twilight, Vibe, Shell, Spookie).
- Apple's Simplified Chinese conventions: Copy = 拷贝 (Duplicate is 复制), Paste = 粘贴, Save = 存储, Full Screen = 全屏幕, Home Folder = 个人文件夹, Reveal in Finder = 在 Finder 中显示, Reduce Motion = 减弱动态效果.
- Do not use `sort | uniq -d` to find duplicate keys: macOS collation ignores punctuation and reports `"Settings"` and `"Settings…"` as duplicates. The Python check in `bin/localize.sh` is exact.
