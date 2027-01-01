-- Define terminal tag so themes and bindings can single terminals out. Fristad
-- launches TUIs and its own terminal windows under dedicated app-ids
-- (org.fristad.btop, org.fristad.terminal, TUI.float, ...), so match those too.
-- The class is matched in full, so foot's other app-id needs spelling out.
o.window(
  "(Alacritty|kitty|com.mitchellh.ghostty|foot|org\\.codeberg\\.dnkl\\.foot|wezterm|org\\.fristad\\..*|TUI\\..*)",
  { tag = "+terminal" }
)
