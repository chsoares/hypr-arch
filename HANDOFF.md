# Handoff — v2 sprint

Read this after `AGENTS.md` and `STYLE_GUIDELINES.md`. The repository is clean
and synced to `origin/main` (Dec 31 2026). This is the single status/roadmap
document: `AGENTS.md` holds workflow instructions, `STYLE_GUIDELINES.md` holds
visual rules, and the former `TODO.md` roadmap lives below.

## Current state

- Arch Linux + Hyprland 0.56.2 (Lua config) + QuickShell 0.3.1.
- Three monitors: `DP-3` center/primary, `DP-2` left, `DP-1` right (layout in
  `config/.config/hypr/hyprland/monitors.lua`).
- Always commit and push every finished task to `origin/main` unless the user
  explicitly says it is a test/exploration and not to commit yet.
- Existing personal state lives in `~/.local/state/quickshell/user/` (`todo.json`,
  `reminders.json`, `countdown-timer.json`, `stopwatch.json`, `pomodoro.json`)
  and `~/.cache/quickshell/notifications/notifications.json`. Back up/restore
  before mutating while testing. Warning: `NotificationGroup.qml:56`
  (`Cannot read property 'parent' of null`) is a pre-existing warning when
  notifications are dismissed.

## What shipped in the v2 sprint

- **Design system / palette**: matugen-driven palette source of truth;
  analogous triad `primary` / `accent` (+60° hue) / `tertiary` (−45° hue);
  warning/danger roles; audio, battery, network, weather color token changes;
  global **no-tooltip** rule; `StyledToolTip.qml` removed.
- **QuickShell panels (all share `SidebarPanel.qml`)**:
  - inner borders (`PanelBorder.qml`, 2px, `m3outlineVariant` @ 67% alpha like
    Hyprland's inactive window border), except bar and internal/time
    notifications;
  - panel `dim_around`; media controls also dim;
  - panel stacking: sidebars/mediaControls `Top`, Overview `Top`, Bar `Overlay`,
    Cheatsheet `Overlay` (covers bar), Session full overlay;
  - highlight of bar buttons/clock only on the panel's monitor; detection uses
    actual layer output from `hyprctl layers -j` into
    `GlobalStates.panelScreenName`;
  - close-on-outside-click only when clicked on the panel monitor; clicking
    another monitor keeps panel open (first click is consumed by Hyprland focus
    grab, then grab re-arms when pointer returns);
  - `SUPER+N` / right toggle closes any open right sidebar, opens main only
    when none is open; `SUPER+SHIFT+N` toggles left sidebar;
  - passwordless sudo quick toggle closes the right sidebar before launching
    `pkexec` so the GTK password dialog gets focus.
- **Left sidebar / productivity**:
  - Weather/City/Calendar layout; weather icon colors; TOD forecast
    precipitation semantics (Open-Meteo `daily.precipitation_sum`, wttr hourly
    sum); trace values show `<0.1 mm` / `<0.01 in`;
  - Productivity panel tabs To Do / Alarms / Timers; Todo rows have leading
    bullet/check icon, `colLayer1Hover` hover, left click toggles done, right
    click opens rename in the full-tab cover (`Todo.renameTask`); done items
    stay until boot id changes;
  - Reminders support Time / Timer (duration) / Unlock / Restart triggers,
    repeat where applicable, snoozes as separate tertiary rows with live
    countdown/toggle/delete, live countdowns, keyboard-drivable editor,
    hover background; notifications are internal accent cards with actions and
    no auto-timeout;
  - Timers tabs aligned via shared vertical slots (header 24 / number 60 /
    dots 20 / controls 44); play centered accent, reset gray/disabled when
    nothing to reset, eye always last; Pomodoro real cycle with Focus / Short
    break / Long break, persistence in `pomodoro.json`; bar counters only while
    running; media/resource/bar priorities and monospace counters.
- **Right sidebar**:
  - main hero + quick toggles + Notifications card + bottom tabs
    System / Resources / Updates (icon-only horizontal tabs);
  - scoped sudo grants hidden from UI; housekeeping colors kept;
  - Audio panel, Network panel (Ookla speedtest CLI, throttled results),
    Bluetooth panel, Battery panel; shared card/list patterns; empty optional
    cards hidden;
  - `Audio`: media player rows; browser/Electron MPRIS stubs with no
    title/artist filtered out; display titles normalized (X/Twitter page title
    reduced to tweet text, URLs stripped, whitespace collapsed, max 80 chars
    with ellipsis); empty artist hidden.
- **Notifications**: normal notification popup aligned to right sidebar card
  geometry; internal notifications rendered as persistent accent cards with
  source icon, `×` then snooze actions; single-action cards invoked by left
  click; `--transient` notifications are not persisted and are dismissed on
  timeout (used by screenshot copy toast).
- **Bar/media**: media title marquee only scrolls when overflow > 0 and loops
  through duplicated copy with 32px gap; only one loop behavior; left widget
  slot priority counters > media > resources.
- **Hyprland / system integration**:
  - `GDK_WAYLAND_DISABLE=ext_background_effect_manager_v1` in `env.lua` for
    GTK4 blur after GTK 4.24 behavior change;
  - `GTK_IM_MODULE=simple` in `env.lua` for GTK4 dead keys/accents (GNOME Text
    Editor bug); stale fcitx env vars and `fcitx5` autostart removed. `ibus`
    package may exist as dependency; no input-method daemon runs. CJK IM setup
    was explicitly declined as too much work; installed fcitx packages were
    removed again;
  - Lua keybind fixes: `get_keybinds.py` parses `--#/#` summary rows and
    `[hidden]`, canonicalizes `SUPER`/`CTRL`/`ALT`/`SHIFT` and `SUPER_L`;
    keybind descriptions in `keybinds.lua` are the cheatsheet source; empty
    sections pruned; `workspace_action.sh` uses Lua `hl.dsp.focus` /
    `hl.dsp.window.move`; `execs.lua` workspace init and `hypridle.conf` DPMS
    use Lua dispatchers;
  - Screenshot: `hypr-snip.sh --copy` captures region to clipboard + transient
    notification with `Open editor` action -> `satty --from-clipboard`;
    `SUPER+Print` is `Screen snip`; hidden `SUPER+SHIFT+Print` alias opens the
    editor directly (`satty --filename -`); redundant alias rows
    `SUPER+SHIFT Page_↑/↓` and `SUPER Scroll ↑/↓` are hidden in the cheatsheet;
  - `gnome-text-editor` added to `dependencies.txt` for fresh installs.

## Important invariants / pitfalls

- **Layout delegates**: delegates inside `ColumnLayout` must use
  `Layout.fillWidth: true`, never `width: listColumn.width`. After model updates
  a binding width collapsed to 0, making rendered rows unclickable (fixed in
  TodoTab/RemindersTab, `7494f7d`).
- **Panel monitor**: `PanelWindow.screen` / `root.screen` is unreliable when
  screen is unset (compositor picks output). Use `hyprctl layers -j` lookup as
  in `SidebarPanel.qml`; cursor monitor check uses `Hyprland.monitors.values`
  geometry.
- **Overlay stacking**: bar is `WlrLayer.Overlay`, panels and overview are
  `Top` (overview dims background but bar stays visible), cheatsheet is
  `Overlay` and covers bar. Session is full overlay. Keep this hierarchy when
  adding/altering surfaces. Sidebar/media controls dim in `rules.lua`.
- **Focus grab**: `HyprlandFocusGrab` clears on any click outside whitelisted
  surfaces globally; `SidebarPanel` handles this with `hyprctl cursorpos -j`
  and re-arms via a 150ms timer when pointer returns to panel monitor.
- **Hyprland Lua API**: legacy `hyprctl dispatch <name> <args>` is parsed as
  Lua and fails. Use `hyprctl dispatch 'hl.dsp...'` or `hl.dispatch(hl.dsp...)`;
  scripts use `hyprctl dispatch "hl.dsp.focus({ workspace = ... })"`.
  `hyprctl reload config-only` may keep removed `env.lua` values in the running
  session's spawn environment until Hyprland restarts/login; live updates also
  need `dbus-update-activation-environment --systemd VAR=value` and restarting
  `qs` with the env for shell-launched apps.
- **QuickShell restart** during testing:
  `GDK_WAYLAND_DISABLE=ext_background_effect_manager_v1 GTK_IM_MODULE=simple setsid qs >/tmp/quickshell_log.txt 2>&1 < /dev/null &`
  then grep `ERROR|TypeError|ReferenceError|SyntaxError|Unable|WARN scene: @modules`.
  Use `qs ipc call sidebarLeft open|close`, `sidebarPanels open|closeAll|toggle <panel>`,
  `overview open|close`, `cheatsheet toggle|close`, `mediaControls open|close`,
  `osk open|close`, `osdBrightness trigger|hide`, `osdVolume trigger|hide`.
- **Screenshots/tests**: panels are on one monitor (find via
  `hyprctl layers -j`); capture with `grim -o DP-X`. `hyprctl cursorpos -j` is
  global logical coords. `ydotool click 0xC0` is needed for a left click with
  `YDOTOOL_SOCKET=/run/user/1000/.ydotool_socket` (0x00 did nothing); avoid
  intrusive mouse automation and restore personal state. `notify-send` action
  tests: transient notifications auto-dismiss and don't persist; clean cache
  entry from `~/.cache/quickshell/notifications/notifications.json` if needed.
- **Stow**: after adding a file under `config/`, copy into `~/.config/` and
  `stow --adopt -t "$HOME" config` (existing live files are symlinks back into
  the repo). `PanelBorder.qml` was added this way and is tracked.
- **Local-state files** (monitor layout, generated colors, kitty, fuzzel,
  hyprlock, Kvantum, illogical config) are `skip-worktree`; use
  `./bin/git-local-config status|hide|show` and never commit local changes.
- **No ALL CAPS**; use named `Appearance` tokens; no tooltips; dashed borders
  only where guidelines say; inner borders radius match panel background.
- Known limitation: opening overview with a sidebar already open briefly
  overlaps two layer surfaces/animations; a single-surface unification would be
  a larger refactor (user accepted leaving it).

## Next steps / roadmap

### 1. GTK / libadwaita theming and folder icons (high priority)

**Symptom**: in an orange/primary theme (e.g. primary `#ffb4a5`), Nautilus and
the `xdg-desktop-portal-gtk` file chooser still render default dark/blue accent
colors (buttons, selections, focus highlights) and blue Adwaita folder icons.
The matugen GTK CSS does not reach libadwaita/GTK4 file UI.

**Current facts to start from**:
- `config/.config/matugen/templates/gtk/gtk-colors.css` generates
  `~/.config/gtk-3.0/gtk.css` and `~/.config/gtk-4.0/gtk.css` with legacy
  `@define-color accent_color/accent_bg_color/accent_fg_color/...` entries.
- `gsettings get org.gnome.desktop.interface gtk-theme` is currently
  `'adw-gtk3-dark'`; `accent-color` is `'blue'`; `icon-theme` is `'Adwaita'`;
  `color-scheme` is `'prefer-dark'`.
- `/usr/share/themes/adw-gtk3-dark/gtk-4.0/libadwaita-tweaks.css` defines
  `@define-color accent_bg_color @blue_3` and a `:root` block with
  `--accent-bg-color: var(--accent-blue)` (plus hardcoded `--accent-*` presets),
  `--accent-fg-color: @accent_fg_color`, `--window-bg-color`,
  `--headerbar-bg-color`. Modern libadwaita CSS uses CSS custom properties
  (`--accent-bg-color`, `--accent-fg-color`, `--accent-color`,
  `--window-bg-color`, `--view-bg-color`, `--headerbar-bg-color`,
  `--sidebar-bg-color`, `--card-bg-color`, etc.), not only named colors. Matugen
  currently only emits `@define-color` names and does not override those
  variables or the GNOME accent preset. `switchwall.sh` only toggles
  `gtk-theme` dark/light (`adw-gtk3-dark` / `adw-gtk3`).
- `applycolor.sh` updates kitty/Hyprland/Kvantum/fish/SDDM/OpenRGB, but does not
  touch GTK settings or `gtk-update-icon-cache`; GTK apps are updated only when
  matugen rewrites `gtk.css`.
- GTK3 file chooser/portal (`xdg-desktop-portal-gtk`) likely has the same
  hardcoded accent issue via `adw-gtk3-dark`'s GTK3 CSS tokens; inspect
  `/usr/share/themes/adw-gtk3-dark/gtk-3.0/` and test with `GTK_THEME`.
- Folder icons are full-color SVGs from the Adwaita icon theme (`icon-theme =
  Adwaita`); changing a CSS named color does not recolor them. Check whether
  GNOME's `accent-color` setting recolors folders in this icon theme (test
  before designing a custom icon override).

**Suggested research / implementation path**:
1. Extend the matugen GTK template with a `:root` CSS block defining libadwaita
   custom properties from `colors.json` (`--accent-bg-color`, `--accent-fg-color`,
   `--accent-color`, `--window-bg-color`, `--window-fg-color`, `--view-bg-color`,
   `--view-fg-color`, `--headerbar-bg-color`, `--sidebar-bg-color`,
   `--card-bg-color`, `--popover-bg-color`, plus destructive/error/success/warning
   roles as needed) while keeping legacy `@define-color` entries for GTK3.
2. Verify load priority against `adw-gtk3-dark`'s `libadwaita-tweaks.css`; if the
   theme wins, either override in `~/.config/gtk-4.0/gtk.css` with `:root` and/или
   adjust `gtk-theme` handling (libadwaita apps can use native Adwaita while
   `adw-gtk3-dark` remains for GTK3), or supply a user theme override. Test with
   Nautilus and an actual GTK file picker (e.g. via wallpaper/editor dialog),
   including dark and light modes.
3. Hydrate `applycolor.sh` and/or `switchwall.sh` to refresh GTK state after
   matugen runs: optionally set the nearest GNOME accent preset
   (`gsettings set org.gnome.desktop.interface accent-color ...`) as a fallback,
   and restart only the relevant portal/theme caches if needed. Avoid requiring
   app restarts if CSS property updates already trigger redraw.
4. Folder color: determine if `accent-color` or a CSS variable changes Adwaita
   folder icons. If not, generate a minimal user icon theme overlay extending
   Adwaita with folder/folder-open/places SVG templates tinted from primary (use
   matugen template or applycolor script), set `icon-theme`, and run
   `gtk-update-icon-cache`; verify in Nautilus and the file picker. Keep it
   maintainable (don't fork the whole icon theme).
5. Persist the setup for fresh installs: update `matugen/config.toml` templates,
   `switchwall.sh`/`applycolor.sh`, `install.sh`/`dependencies.txt` if needed
   (icon theme or dconf/gsettings defaults), and document the chosen color
   mapping in `STYLE_GUIDELINES.md` / `HANDOFF.md`. No solution was implemented
   yet; this is intentionally a research-first task.

### 2. Phase 2 — Tailscale + Agents panel (not started)

- Add a right-side panel following `SidebarPanel.qml` /
  `GlobalStates.activeRightSidebar` and existing card/list patterns; define the
  Tailscale/agent status data model first. Mentioned as the next planned phase in
  the original roadmap.

### 3. Wi-Fi mock in Network panel

- Add mock/combined wired + Wi-Fi scenarios for testing `services/Network.qml` /
  `NetworkPanel.qml` without real hardware changes (config-driven).

### 4. Matugen cleanup

- Explore matugen more deeply and build original palettes/schemes instead of
  reusing inherited end-4 presets; several palette options in Super+I → Services
  currently produce nearly identical palettes.
- Move remaining generated colors (`term*` palette and `success*`) onto the same
  matugen-driven source of truth; today `colors.json` is authoritative for
  Material tokens and `accent`, while the Python generator still provides the
  terminal palette.

### 5. Validation / follow-ups

- Quick post-relogin validation: verify `GTK_IM_MODULE=simple` accents in GNOME
  Text Editor after a real re-login, confirm old fcitx env has not persisted in
  Hyprland spawn env, and test the passwordless sudo enable flow once no active
  grant exists (dialog should appear focused with sidebar closed; active grant
  currently is `mode: reboot`, so revoking to test was avoided).
- Check `hypridle` if DPMS still fails: config command updated to
  `hyprctl dispatch 'hl.dsp.dpms("off"|"on")'`, but a running `hypridle` needs a
  restart to pick it up.
