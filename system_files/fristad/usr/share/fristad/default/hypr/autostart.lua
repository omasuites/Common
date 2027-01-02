hl.on("hyprland.start", function()
  -- Slow app launch fix -- set systemd and D-Bus activation vars before
  -- starting session services.
  hl.exec_cmd("dbus-update-activation-environment --systemd --all")

  hl.exec_cmd("fristad-launch-shell")
  hl.exec_cmd("fristad-provision-first-run")
  -- The hidden browser keeps the environment it starts with all session, and a
  -- queued command may need the browser closed, so it starts after both and
  -- out of the way of the first frame.
  hl.exec_cmd("dbus-update-activation-environment --systemd --all; fristad-provision-next-boot; sleep 2; systemctl --user start fristad-browser-prewarm.service")
  hl.exec_cmd("fristad-powerprofiles-init")
  hl.exec_cmd("fristad-nightlight-schedule apply")
  hl.exec_cmd("fristad-reduced-motion apply")
  hl.exec_cmd("fristad-hyprland-software-rendering")
  hl.exec_cmd(o.launch("fristad-hyprland-monitor-watch"))

  -- Defer background daemons that aren't needed for the first frame so
  -- fristad-shell brings up the desktop without competing for CPU and I/O.
  -- Encrypted drives unlock with their keyfile or ask for their password in the shell (fristad-drive-unlock).
  hl.exec_cmd("sleep 2 && " .. o.launch("fristad-drive-automount"))

  -- Run post-boot hooks after startup config has loaded.
  hl.exec_cmd("sleep 2 && " .. o.launch("fristad-hook post-boot"))
end)
