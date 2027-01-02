local keyboard = require("default.hypr.keyboard")

-- Essential application bindings.
o.bind("SUPER + RETURN", "Terminal", o.launch_terminal())
o.bind("SUPER + SHIFT + RETURN", "Browser", { fristad = "browser" })
o.bind("SUPER + SHIFT + F", "File manager", { fristad = "files" })
o.bind("SUPER + ALT + SHIFT + F", "File manager (cwd)", { fristad = "files-cwd" })
o.bind("SUPER + SHIFT + B", "Browser", { fristad = "browser" })
o.bind("SUPER + SHIFT + ALT + B", "Browser (private)", { fristad = "browser --private" })
o.bind("SUPER + SHIFT + N", "Editor", { fristad = "editor" })

if o.preinstalled_bindings_enabled() then
  -- Bindings for preinstalled Fristad applications, TUIs, and web apps.
  o.bind("SUPER + ALT + RETURN", "Tmux", { fristad = "terminal-tmux" })
  o.bind("SUPER + CTRL + RETURN", "Herdr", { fristad = "terminal-herdr" })
  o.bind("SUPER + SHIFT + Q", "Calculator", "gnome-calculator")
  o.bind("XF86Calculator", "Calculator", "gnome-calculator")
  o.bind("SUPER + SHIFT + ALT + M", "Music TUI", { tui = "cliamp", focus = true })
  if o.cmd_present("lazydocker") then
    o.bind("SUPER + SHIFT + D", "Docker", { tui = "fristad-launch-docker-tui" })
  end
  o.bind("SUPER + SHIFT + O", "Obsidian", { launch = "obsidian", focus = "^obsidian$" })
  o.bind("SUPER + SHIFT + " .. keyboard.key("SLASH"), "Passwords", { fristad = "1password" })

  -- Hotkeys for preinstalled apps and web apps.
  require("default.hypr.require_optional").module("default.hypr.bindings.regions." .. o.region())
end
