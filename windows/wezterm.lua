local wezterm = require("wezterm")
local config = wezterm.config_builder()

-- ===== BASIC APPEARANCE =====
config.font = wezterm.font("JetBrains Mono", { weight = "Regular" }) -- Cascadia Mono
config.font_size = 11.0
-- Disable ligatures (only calt as requested)
config.harfbuzz_features = { "calt=0", "clig=0", "liga=0" }
-- Window appearance
config.window_padding = {
  left = 8,
  right = 9,
  top = 8,
  bottom = 8,
}

config.window_decorations = "TITLE|RESIZE"
config.use_fancy_tab_bar = true
config.tab_bar_at_bottom = false
-- One tab is the normal case (flat tmux: projects and ssh are tmux windows, Ctrl-A f / Ctrl-A h), so
-- no tab bar then. It comes back while a second tab is open (Ctrl+Shift+@ PowerShell, Ctrl+Shift+# menu).
config.hide_tab_bar_if_only_one_tab = true
config.enable_kitty_graphics = true
-- ===== SHELL CONFIGURATION =====
-- Default to WSL
config.default_prog = { "wsl.exe", "~" }

-- Define different shell programs (Windows)
config.launch_menu = {
  {
    label = "WSL",
    args = { "wsl.exe" },
  },
  {
    label = "PowerShell",
    args = { "powershell.exe" },
  },
  {
    label = "PowerShell (Admin)",
    args = { "powershell.exe", "-Command", "Start-Process", "powershell.exe", "-Verb", "RunAs" },
  },
  {
    label = "Command Prompt",
    args = { "cmd.exe" },
  },
}

wezterm.on("new-tab-button-click", function(window, pane, button, default_action)
  if default_action then
    window:perform_action(wezterm.action.ShowLauncher, pane)
  end
  return false -- Prevent default action
end)

-- ===== KEY BINDINGS =====
config.keys = {
  -- Ctrl+V pastes text. Dictation (Wispr Flow) puts its text on the clipboard and simulates Ctrl+V;
  -- passed through, Claude Code would take it as "paste image". Images: Alt+V. Nvim block select: Ctrl+Q.
  {
    key = "v",
    mods = "CTRL",
    action = wezterm.action.PasteFrom("Clipboard"),
  },
  -- Shell switching
  {
    key = "!",
    mods = "CTRL|SHIFT",
    action = wezterm.action.SpawnCommandInNewTab({
      args = { "wsl.exe", "~" },
    }),
  },
  {
    key = "@",
    mods = "CTRL|SHIFT",
    action = wezterm.action.SpawnCommandInNewTab({
      args = { "powershell.exe" },
    }),
  },
  {
    key = "#",
    mods = "CTRL|SHIFT",
    action = wezterm.action.ShowLauncher,
  },
  {
    key = "$",
    mods = "CTRL|SHIFT",
    action = wezterm.action.SpawnCommandInNewTab({
      args = { "cmd.exe" },
    }),
  },
  {
    key = "+", -- Shift+= is usually the '+' key
    mods = "CTRL|SHIFT",
    action = wezterm.action.IncreaseFontSize,
  },

  -- Font size decrease
  {
    key = "_", -- Shift+- is usually the '_' key
    mods = "CTRL|SHIFT",
    action = wezterm.action.DecreaseFontSize,
  },

  -- Optional: Reset font size
  {
    key = "0",
    mods = "CTRL",
    action = wezterm.action.ResetFontSize,
  },

  -- Utilities
  {
    key = "h",
    mods = "CTRL|ALT",
    action = wezterm.action.ActivateCommandPalette,
  },
  {
    key = "l",
    mods = "CTRL|ALT",
    action = wezterm.action.ShowLauncher,
  },
}

-- ===== MOUSE CONFIGURATION =====
-- Ctrl+click opens a link, with WezTerm's own link rules and opener.
config.mouse_bindings = {
  {
    event = { Up = { streak = 1, button = "Left" } },
    mods = "CTRL",
    action = wezterm.action.OpenLinkAtMouseCursor,
  },
  -- The same with a program that takes the mouse (tmux with mouse on, Claude Code): Ctrl+click still
  -- opens the link, and the press is kept from the program so it doesn't see half a click.
  {
    event = { Up = { streak = 1, button = "Left" } },
    mods = "CTRL",
    mouse_reporting = true,
    action = wezterm.action.OpenLinkAtMouseCursor,
  },
  {
    event = { Down = { streak = 1, button = "Left" } },
    mods = "CTRL",
    mouse_reporting = true,
    action = wezterm.action.Nop,
  },
}

-- ===== PERFORMANCE =====
config.max_fps = 60
config.animation_fps = 1
config.cursor_blink_rate = 500

-- ===== ADVANCED FEATURES =====
--config.term = 'wezterm'
config.scrollback_lines = 10000

-- Bell settings
config.audible_bell = "Disabled"
config.visual_bell = {
  fade_in_function = "EaseIn",
  fade_in_duration_ms = 150,
  fade_out_function = "EaseOut",
  fade_out_duration_ms = 150,
}

-- Atom Dark
config.colors = {
  foreground = "#c5c8c6",
  background = "#1d1f21",
  cursor_bg = "#c5c8c6",
  cursor_border = "#c5c8c6",
  cursor_fg = "#1d1f21",
  selection_bg = "#373b41",
  selection_fg = "#c5c8c6",

  ansi = {
    "#1d1f21", -- black
    "#cc6666", -- red
    "#b5bd68", -- green
    "#f0c674", -- yellow
    "#81a2be", -- blue
    "#b294bb", -- magenta
    "#8abeb7", -- cyan
    "#c5c8c6", -- white
  },

  brights = {
    "#969896", -- bright black
    "#cc6666", -- bright red
    "#b5bd68", -- bright green
    "#f0c674", -- bright yellow
    "#81a2be", -- bright blue
    "#b294bb", -- bright magenta
    "#8abeb7", -- bright cyan
    "#ffffff", -- bright white
  },

  tab_bar = {
    background = "#1d1f21",
    active_tab = {
      bg_color = "#81a2be",
      fg_color = "#1d1f21",
      intensity = "Bold",
    },
    inactive_tab = {
      bg_color = "#282a2e",
      fg_color = "#c5c8c6",
    },
    inactive_tab_hover = {
      bg_color = "#373b41",
      fg_color = "#ffffff",
    },
  },

  scrollbar_thumb = "#969896",
  split = "#282a2e",
}

return config
