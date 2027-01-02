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
  - Left sidebar has a `Flickable` fallback and adaptive height rules based on
    effective (logical) monitor height: below 1080 the productivity panel is
    hidden entirely; if weather + full calendar still do not fit, trim in order
    Weather multi-day forecast strip, Calendar year-progress row, Weather city
    picker; if still not fitting, the Flickable scrolls. Horizontal geometry,
    fonts and calendar cell sizes never change; scaled laptop monitors fit full
    weather + full calendar without productivity or scroll;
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
    System / Resources / Updates (icon-only horizontal tabs); Resources tab
    shows Processor, Memory, Storage, GPU usage, VRAM, Temperature, Download,
    Upload (Memory/Storage/VRAM as `used / total GB (pct%)`; GPU/VRAM via
    nvidia-smi or AMD sysfs, hidden with no GPU); bar Resources advanced
    settings also expose GPU and VRAM always/threshold/off toggles;
  - scoped sudo grants hidden from UI; housekeeping colors kept;
  - Audio panel, Network panel (Ookla speedtest CLI, throttled results),
    Bluetooth panel, Battery panel; shared card/list patterns; empty optional
    cards hidden; audio main output/input volume sliders use `colPrimary`,
    level meters and per-app mixer sliders use `colAccent`;
  - Network panel Wi-Fi card has an on/off switch backed by `nmcli radio wifi`
    (with pending state); sidebar quick toggle reflects `wifiEnabled` (falls
    back to networking toggle when no Wi-Fi device); default network app
    commands use `nm-connection-editor`; install enables NetworkManager and
    ships `wpa_supplicant` + `linux-firmware`;
  - Network panel redesign: Wi-Fi rows use labeled `Forget` (saved/active) and
    `Disconnect` (active) pills with no hover-revealed actions, no layout
    jumps, and no strength percentage text; inline password prompt reports
    errors and stays open on failure; the `Wired` card has a title header +
    content rows like Wi-Fi (connection name + interface only in `colSubtext`,
    no IP; non-collapsible for one wired device; collapsible with
    connected-row preview/title-only fallback when multiple wired devices
    exist) and stays visible alongside Wi-Fi so wired and Wi-Fi can be chosen
    when both are connected; hero subtitle shows
    `Connected · Wired and Wi-Fi`; primary quick stats show public IP (`public`
    icon, curl lookup cached 5 min) then local IP (`lan` icon), then download/
    upload/ping in one row (that order); manually expanding Wi-Fi auto-collapses
    `Connection details` if needed to avoid a cramped scrolling list;
    `ListValueRow` values gained `minimumWidth: 0` so long values
    ellide inside the right rail instead of pushing the copy action out; the
    card is titled `Wi-Fi` with no
    Available networks label or Scan button (auto-scan on open + every 20 s);
    the network list has its own scroll capped to remaining panel height;
    Wi-Fi auto-collapses by default whenever a connection is active (manual
    chevron can expand it) and `Connection details`/Wi-Fi auto-collapse to keep
    the panel scroll-free with manual overrides; collapsed Wi-Fi shows the
    active Wi-Fi row when connected and header-only when on wired; the general
    networking toggle also turns the Wi-Fi radio off, restores it when turned
    back on if it was on, and hides the Wired/Wi-Fi cards while off; right
    sidebar mouse-wheel panel switching removed (arrows/keys only);
    `CollapsibleSectionCard` gained an optional `collapsedPreview` slot;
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
- **Overlay stacking**: bar is `WlrLayer.Overlay` so sidebar/overview
  `dim_around` never dims it; panels and overview are `Top` (overview dims
  background but bar stays visible); cheatsheet, notifications, OSD, session
  and screen corners are `Overlay`. Because `Overlay` stays above fullscreen
  windows, the bar and notification popup hide themselves when the active
  workspace on their monitor has a fullscreen window
  (`HyprlandData.isFullscreenOnMonitor`, fullscreen >= 2, also covers
  shell-restart while a fullscreen app already exists). Keep this hierarchy
  when adding/altering surfaces. Sidebar/media controls dim in `rules.lua`.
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
- **Wi-Fi radio**: `nmcli radio wifi off` / `rfkill block wifi` creates a
  persistent soft block that `systemd-rfkill` restores across reboots and USB
  replugs (`/var/lib/systemd/rfkill/...`). Clear it with `nmcli radio wifi on`
  or the Network panel switch; `nmcli radio all` distinguishes hardware vs
  software block.
- **No ALL CAPS**; use named `Appearance` tokens; no tooltips; dashed borders
  only where guidelines say; inner borders radius match panel background.
- Known limitation: opening overview with a sidebar already open briefly
  overlaps two layer surfaces/animations; a single-surface unification would be
  a larger refactor (user accepted leaving it).

## Next steps / roadmap

### 1. GTK / libadwaita theming and folder icons (done)

Shipped in `e3035e2`:
- GTK accent CSS already reached GTK3, GTK4/libadwaita and the
  `xdg-desktop-portal-gtk` chooser via the existing `@define-color` overrides
  (verified with screenshots; buttons/inputs/selections were primary-colored).
  The visibly broken piece was the Adwaita folder icon blue palette.
- `config/.config/matugen/templates/gtk/gtk4-colors.css` is the GTK4 template
  (named colors plus `:root` libadwaita custom properties and error/destructive
  roles); `gtk-colors.css` stays GTK3-only because GTK3 warns on `:root` and CSS
  custom properties. `matugen/config.toml` points `gtk4` at the new template.
- `scripts/colors/generate_gtk_icons.py` reads `colors.json` and generates
  `~/.local/share/icons/Adwaita-Matugen` inheriting `Adwaita`: rewrites the
  folder/folder-open/places/inode-directory SVGs (including 16px PNGs via
  `rsvg-convert`) using the Adwaita tone/chroma structure with the `primary`
  hue (`materialyoucolor` HCT, HSL fallback), writes `index.theme`, and updates
  the icon cache. `applycolor.sh` runs it on every palette change;
  `switchwall.sh` sets `icon-theme` to `Adwaita-Matugen` for dark/light.
- `librsvg` added to `dependencies.txt` (`rsvg-convert`). Apps already open may
  need a restart to pick up new folder icons.
- Remaining: light-mode visual check, and fold the status into the sprint notes
  above.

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
