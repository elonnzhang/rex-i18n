-- >>> rex-i18n begin（由 rex-i18n/bin/install-rex-actions.sh 管理，请勿手改此区块）
-- rex-i18n 的 Rex 集成：在命令面板 / 快捷键里启动、重建、退出多语言版 Rex 副本。
--
-- 安装：bin/install-rex-actions.sh（把本文件填好仓库路径后写入 ~/.config/plugin-rex-i18n/init.lua，并执行 rex config reload）
-- 这是一个模板：@REPO@ 会在安装时被替换为仓库的实际路径，不要手改安装后的文件，改这里再重新安装。
-- 前提：本机已用 bin/localize.sh 构建过 ~/Applications/Rex-i18n.app

local repo = "@REPO@"

-- 从副本里读取语言列表：每行 "ID<Tab>显示名"
local function languages()
  local items = {}
  local r = rex.exec{ "/bin/bash", repo .. "/bin/launch.sh", "--list" }
  if r ~= nil and r.ok then
    for id, title in r.stdout:gmatch("([^\t\n]+)\t([^\n]+)") do
      items[#items + 1] = { id = id, title = title, subtitle = id, icon = "globe" }
    end
  end
  if #items == 0 then
    error("找不到已构建的副本，先运行 " .. repo .. "/bin/localize.sh", 0)
  end
  return items
end

-- 没有传入 lang 参数时，在命令面板里让用户选语言
local function pick_language(args)
  if args.lang ~= nil then return args.lang end
  return rex.ui.pick{
    title       = "Rex i18n",
    placeholder = "选择语言",
    items       = languages(),
  }
end

local function run(cmd, timeout)
  local r, err = rex.exec(cmd, { timeout = timeout or 60 })
  if r == nil then error(err, 0) end
  if not r.ok then
    error((r.stderr ~= "" and r.stderr or r.stdout), 0)
  end
  return r.stdout
end

-- 启动一个某种语言的副本实例（不重新构建，1 秒内完成）
rex.action{
  name  = "rex_i18n_launch",
  title = "Rex i18n: 启动多语言副本…",
  args  = { lang = "string?" },
  run   = function(ctx, args)
    local lang = pick_language(args)
    if lang == nil then return end
    run({ "/bin/bash", repo .. "/bin/launch.sh", "--lang", lang })
  end,
}

-- 基于当前的 /Applications/Rex.app 重新构建副本并重启（约 10–20 秒）
rex.action{
  name  = "rex_i18n_rebuild",
  title = "Rex i18n: 重建多语言副本…",
  args  = { lang = "string?" },
  run   = function(ctx, args)
    local lang = pick_language(args)
    if lang == nil then return end
    run({ "/bin/bash", repo .. "/bin/localize.sh", "--lang", lang, "--launch" }, 600)
  end,
}

-- 退出所有副本实例（不影响正式版）
rex.action{
  name  = "rex_i18n_quit",
  title = "Rex i18n: 退出所有多语言副本",
  run   = function(ctx, args)
    run({ "/bin/bash", repo .. "/bin/launch.sh", "--quit" })
  end,
}

-- 快捷键：⌥⌘I 启动，⇧⌥⌘I 重建。不需要就删掉这两行，或改成别的键。
rex.bind("alt+cmd+i", "rex_i18n_launch")
rex.bind("alt+cmd+shift+i", "rex_i18n_rebuild")
-- <<< rex-i18n end
