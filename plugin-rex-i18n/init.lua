-- >>> rex-i18n begin (managed by rex-i18n/bin/install-rex-actions.sh; do not edit this block by hand)
-- rex-i18n integration for Rex: launch, rebuild and quit the multilingual copy from the command palette or shortcuts.
--
-- Install: bin/install-rex-actions.sh (fills in the repository path, writes ~/.config/rex/init.lua, runs rex config reload)
-- This file is a template: @REPO@ is replaced with the repository's actual path at install time.
--            Edit this file and reinstall rather than editing the installed copy.
-- Prerequisite: the copy has been built with bin/localize.sh (~/Applications/Rex-i18n.app)

local repo = "@REPO@"

-- Read the language list from the copy: one "ID<Tab>display name" line per language.
local function languages()
  local items = {}
  local r = rex.exec{ "/bin/bash", repo .. "/bin/launch.sh", "--list" }
  if r ~= nil and r.ok then
    for id, title in r.stdout:gmatch("([^\t\n]+)\t([^\n]+)") do
      items[#items + 1] = { id = id, title = title, subtitle = id, icon = "globe" }
    end
  end
  if #items == 0 then
    error("No built copy found; run " .. repo .. "/bin/localize.sh first", 0)
  end
  return items
end

-- Without a lang argument, let the user pick a language in the command palette.
local function pick_language(args)
  if args.lang ~= nil then return args.lang end
  return rex.ui.pick{
    title       = "Rex i18n",
    placeholder = "Choose a language",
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

-- Launch an instance of the copy in a chosen language (no rebuild; takes about 3 seconds).
rex.action{
  name  = "rex_i18n_launch",
  title = "Rex i18n: Launch Multilingual Copy…",
  args  = { lang = "string?" },
  run   = function(ctx, args)
    local lang = pick_language(args)
    if lang == nil then return end
    run({ "/bin/bash", repo .. "/bin/launch.sh", "--lang", lang })
  end,
}

-- Rebuild the copy from the current /Applications/Rex.app and relaunch it (10 to 20 seconds).
rex.action{
  name  = "rex_i18n_rebuild",
  title = "Rex i18n: Rebuild Multilingual Copy…",
  args  = { lang = "string?" },
  run   = function(ctx, args)
    local lang = pick_language(args)
    if lang == nil then return end
    run({ "/bin/bash", repo .. "/bin/localize.sh", "--lang", lang, "--launch" }, 600)
  end,
}

-- Quit every instance of the copy (the official app is unaffected).
rex.action{
  name  = "rex_i18n_quit",
  title = "Rex i18n: Quit All Multilingual Copies",
  run   = function(ctx, args)
    run({ "/bin/bash", repo .. "/bin/launch.sh", "--quit" })
  end,
}

-- Shortcuts: Option-Command-I launches, Shift-Option-Command-I rebuilds. Delete or change these two lines as you like.
rex.bind("alt+cmd+i", "rex_i18n_launch")
rex.bind("alt+cmd+shift+i", "rex_i18n_rebuild")
-- <<< rex-i18n end
