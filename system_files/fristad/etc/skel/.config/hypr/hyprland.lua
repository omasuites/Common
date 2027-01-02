-- Learn how to configure Hyprland: https://wiki.hypr.land/Configuring/Start/

-- Fristad's bootstrap keeps path setup out of this user config.
dofile((os.getenv("FRISTAD_PATH") or "/usr/share/fristad") .. "/default/hypr/bootstrap.lua")

-- Disable all Fristad default bindings. Add your own in hypr/bindings.lua.
-- fristad_default_bindings = false
--
-- Or disable only bindings for Fristad's preinstalled apps/web apps while
-- keeping core window-manager bindings:
-- fristad_preinstalled_bindings = false
--
-- Disable Fristad's default touchpad gestures. Add your own in hypr/input.lua.
-- fristad_default_gestures = false

-- Load Fristad defaults.
require("default.hypr.fristad")

-- Put your personal overrides in these files. They're loaded after Fristad's
-- defaults so package updates can improve the defaults without rewriting your
-- ~/.config/hypr files.
require("hypr.monitors")
require("hypr.input")
require("hypr.bindings")
require("hypr.looknfeel")
require("hypr.autostart")

-- Toggle config flags dynamically.
require("default.hypr.toggles")

-- Add any other personal Hyprland configuration below.
-- o.window("qemu", { workspace = "5" })
