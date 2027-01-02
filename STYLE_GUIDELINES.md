# hypr-arch Style Guidelines

This document is the canonical visual and interaction reference for hypr-arch.
The goal is **consistency over novelty**: every new widget, panel, button, or
tweak must look like it was always part of the same system.

If a needed pattern does not exist yet, add it as a shared component or named
token first, then reuse it. Never invent a one-off size, radius, color, or
motion.

## 1. Core identity

- **Material 3, dynamic wallpaper-derived palette.** Use `Appearance.colors`
  / `Appearance.m3colors` tokens only. Never hardcode colors.
- **Layer hierarchy:**
  - `colLayer0`: panel / window background.
  - `colLayer1`: primary cards, selected-row containers, input/value surfaces.
  - `colLayer2`: section / collapsible cards and sidebar cards.
  - `colLayer3`: elevated surfaces (menus, suggestion popups) where a light
    elevation step is needed.
  - `colSecondaryContainer`: selected / active / toggled / expanded rows and
    toggle backgrounds. Text and icons on it use `colOnSecondaryContainer`.
  - `colPrimary`: primary selection/active state: selected tab icon/text,
    active indicators (tab underlines, workspace indicators), primary action
    toggles and focused controls (play/pause active button, volume sliders,
    weather forecast day icons). Do not use it for list icons.
  - `colAccent`: second color of the generated analogous triad (primary hue
    +60° with the same chroma/tone — the most distinct accent). Used for:
    - **list leading icons** (Resources, Updates, Wi-Fi, Bluetooth, weather
      location suggestions — not audio input/output device rows, which keep
      their box identity and neutral icon colors);
    - **progress/level fills** (progress bars, year progress, network speedtest
      bars, player progress bars). Audio level meters and per-app mixer volume
      sliders use `colAccent`; main output/input volume sliders, the battery
      progress line, network traffic animation and standard sliders stay
      `colPrimary`. The media progress squiggle is white
      (`colOnLayer2`). The bar's circular resource/battery/media rings stay
      neutral (`colOnSecondaryContainer`) with `colWarning`/`colDanger` only
      past thresholds or low battery;
    - the current/today weather condition icon in `WeatherPanel` as the
      single-panel-element exception;
    - the Hyprland fullscreen border.
    Do not use it for primary selection/active states or box title icons.
  - `colTertiary`: third color of the analogous triad (primary hue -45° with
    the same chroma/tone — the closer companion). Currently reserved/unused
    in panels; box/section title icons use neutral `colOnLayer1`.
  - `colWarning` (`#F5C451`) / `colDanger` (`m3error`): warning and danger
    indicators (resource rings above 70%/90%, passwordless sudo temporary
    yellow / reboot red).
  - `colSubtext`: secondary/supporting text and informational icons.
  - `m3error`: errors / critical urgency.
- **Palette source of truth:** matugen's `colors.json` owns all Material 3
  tokens (including the derived `accent`); `material_colors.scss` M3 tokens
  must be synced from it by `sync_matugen_palette.py`. The Python generator
  only supplies the separate terminal `term*` palette plus `success*`.
- **Transparency is an option, not a default for overlays.** With
  `appearance.transparency` enabled, `colLayer*` colors are translucent.
  Anything that sits on top of other content (dropdowns, autocomplete, footer
  pills, hover/selected pills) must use an **opaque** surface such as
  `m3colors.m3surfaceContainerHigh` (and opaque hover/active mixes) so
  underlying content never bleeds through.
- **Calm, neutral surfaces.** No colored badge backgrounds unless the element
  is selected/active or semantically colored (error, urgency). Selected icon
  tiles are `colSecondaryContainer` with neutral icon color.
- **Icons over text labels.** Informational details use icon + value instead
  of all-caps captions. Do not label metrics (`FEELS`, `WIND`, `SUNRISE`,
  etc.) when a recognized icon exists.
- **No tooltips.** Do not add hover tooltips anywhere in the shell; use
  visible labels/icons and surrounding context instead.
- **No ALL CAPS text.** Not in headings, table labels, weekday names, weather
  metrics, forecast day names, or pill labels. Use sentence/title case
  (including `Today`, `Wed`, `Su Mo Tu…`). Only preserve real acronyms and
  units (e.g. `°C`, `KB/s`, `VPN`).
- **Rounded rectangles, not math curves.** In this codebase "squircle" always
  means a plain rounded rectangle with radius ≈ `min(width, height) / 3`
  (same as panel bar buttons and control center toggles). Do **not** add
  superellipse/Squircle shape components or Canvas paths. Circles are
  reserved for dots, progress rings, and explicit `full`-radius pills where
  already established.

## 2. Tokens

Use named tokens from `modules/common/Appearance.qml` and
`modules/common/Config.qml`.

### Typography (`Appearance.font.pixelSize`)

| Token | Size | Use |
|---|---:|---|
| `smallest` | 10 | rare micro labels |
| `smaller` | 12 | micro captions (week numbers, year progress, suggestion details) |
| `small` | 15 | secondary text, subtitles, labels, metadata, footer text, tab labels |
| `normal` | 16 | row titles, field values, primary body text, app names |
| `large` | 17 | section/card titles, calendar month title, output/input headers |
| `larger` | 19 | principal info titles (battery %, connection name), list/device leading icons, icon-only header buttons, collapsible icons |
| `huge` | 22 | panel hero titles, large values, main volume mute icons (exception) |
| `hugeass` | 23 | tab icons (center and bottom widget groups) |

Avoid unnamed numeric `font.pixelSize` and `iconSize` values. If a value is
reused as a standard, add a named token (for example
`Appearance.sizes.sidebarHeroIconSize: 32`) or derive from a named token
(`Appearance.font.pixelSize.huge * 2` = 44 for empty-state icons).

### Geometry (`Appearance.rounding`, `Appearance.sizes`)

| Token | Value | Use |
|---|---:|---|
| `verysmall` | 8 | suggestion rows, small inline chips |
| `small` | 12 | input/selector boxes, day cells, cards inside panels, popup menus |
| `normal` | 17 | panel/popup cards, secondary blocks |
| `large` | 23 | screen rounding; bar background corners |
| `full` | 9999 | circular buttons, progress bars, dots, footer pills |
| `sidebarWidth` | 460 | sidebar width |
| `sidebarHeroIconSize` | 32 | hero icon glyph size in every panel |

### Spacing & layout

- Panel outer padding: `sidebarPadding: 15`.
- Card padding: **12px**; use the same inner horizontal rail across widgets in
  a panel.
- Card content spacing: **8–10px** depending on density; keep consistent
  within the same panel.
- Standard section/row gaps: **8px**; panel column spacing **12px**.
- Panel hero rows: feature panels use the established 4px inset; SidebarLeft
  uses 12px so its hero aligns with full-width card inner padding. Do not add
  a third arbitrary inset value.
- Equal-column grids (calendars, forecasts, stat grids) must compute cell
  width explicitly from the container width if children have different
  intrinsic widths:
  `cellWidth = (width - spacing * (count - 1)) / count`.
  `RowLayout` `Layout.fillWidth` distributes extra space but keeps intrinsic
  widths, which causes misaligned columns.
- Never center a fixed-width grid inside a card when the card is designed to
  use full width; fill the card's inner rail.

## 3. Iconography

- Primary icon set: **Material Symbols Rounded** via `MaterialSymbol`.
  Variable `fill` is the selection/state signal.
- Other icon sources are allowed only for app/distro/tray images
  (`CustomIcon`, `IconImage`) and tray items.
- **Fill rules:**
  - Neutral / informational / unselected: `fill: 0`.
  - Selected / active / toggled / defined value: `fill: 1`.
  - Panel bar icon buttons: `fill: 1` (all panel icons).
  - Info indicators on the bar: `fill: 0`.
  - Media and resource ring icons: `fill: 0`.
  - Location selector: defined location `fill: 1`; autocomplete list
    `fill: 0`.
  - Audio device selector: selected device `fill: 1`; list rows `fill: 0`.
  - Wi-Fi rows: active/connected `fill: 1`; other `fill: 0`.
  - Bluetooth device rows show only device name + status/battery + action;
    do not guess category icons from names.
  - Tabs: selected icon uses `colPrimary`, unselected `fill: 0`; box-widget
    icon-only tabs stay `fill: 0` (no bold selected state).
- **Hover must not change icon weight, fill, or size.** Hover only changes the
  background subtly (`colLayer1Hover` / `colLayer3Hover` /
  `colSecondaryContainerHover` depending on context). Selection changes fill
  and the active background/text color.
- **Sizes by role:**
  - Panel hero/title icon: **32px** (`sidebarHeroIconSize`) inside a 48×48
    rounded tile (`radius: 16`).
  - Section/card header icon: **19px** (`larger`) paired with 17px title.
  - List/device leading icon: **19px** (`larger`).
  - Informational / legend icon next to text: **15px** (`small`, `colSubtext`).
    This includes stats, weather metrics, copy affordances, lock/check status.
  - Inline icon buttons: **16px** (`normal`) inside 28×28 hit areas.
  - Header icon-only buttons: **19px** (`larger`) inside 34×34 hit areas.
  - Collapsible/calendar arrow buttons: **19px** (`larger`) inside 30×30.
  - Empty-state illustration icons: **44px** (`huge * 2`), with 16px
    descriptive text in `colSubtext`.
  - Explicit exceptions must be documented in code comments or this file:
    the bar's Audio panel icon is 25px (other bar panel icons are 19px); the
    Audio main output/input mute buttons are 32×32 with a `huge` 22px icon to
    balance the slimmer main volume slider.

## 4. Component patterns

### Panels (sidebars)

- Use `SidebarPanel` with `side: "right"` or `side: "left"`, fixed width 460.
- **Panel border**: every QuickShell panel surface carries an inner
  `PanelBorder` overlay (`Appearance.sizes.hyprlandBorderSize`: 2px, matching
  Hyprland window borders) using `Appearance.colors.colPanelBorder` (the
  current `m3outlineVariant` at 67% alpha, i.e. Hyprland's inactive window
  border color). The border is drawn inside the surface so rounded corners stay
  aligned. Exceptions: the bar has no border, and internal/time notifications
  have no border.
- **Panel dim & layers**: sidebars and media controls enable Hyprland
  `dim_around`. The bar lives in `WlrLayer.Overlay` so sidebar/overview dims
  never darken it; panels and overview use `WlrLayer.Top`. Because overlay
  layers sit above fullscreen, the bar and notification popup hide themselves
  when their monitor/workspace has a fullscreen window (including after a shell
  restart). Cheatsheet,
  notifications, OSD, session and screen corners are also `Overlay` so they
  can appear over fullscreen.
- **Outside clicks**: sidebars close on outside click only when the click is
  on the monitor the panel belongs to. Clicking another monitor leaves the
  panel open; the focus grab re-arms once the pointer returns to the panel's
  monitor.
- **Panel navigation**: keyboard/arrows only (`Left`/`Up`/`Right`/`Down`);
  mouse wheel scrolls panel content and never switches right-sidebar panels.
- **Bar highlight**: bar panel/clock highlights appear only on the monitor
  where the open sidebar is rendered. `SUPER+N` (and the right-sidebar toggle)
  closes any open right sidebar; it opens the main panel only when none is open.
- **Hero header** (all panels):
  - 48×48 tile, `radius: 16`, `colSecondaryContainer`.
  - 32px icon, `colOnSecondaryContainer` (distro logo uses `CustomIcon` 32px
    in SidebarRight).
  - Title: `huge`, `Appearance.font.family.title`, `colOnLayer0`.
  - Subtitle: `small`, `colSubtext`.
- Standard panel body: title/subtitle + `PanelCard` / `SectionCard` blocks.
- **Surface cards:**
  - `PanelCard` default: `colLayer2`, radius `normal`, padding 12.
  - `SectionCard` / primary info card: `colLayer1`, radius `normal`,
    padding 12.
  - Collapsible sections: shared `CollapsibleSectionCard`; header icon
    `larger` in `colOnLayer1`, title `large`, collapse button 30×30 radius
    full icon `larger`, `colLayer3Hover` background. Set `collapsible: false`
    for fixed sections whose header action (same 30×30 slot) replaces the
    chevron; content height stays constant across states.
  - Network Speed test: non-collapsible card, auto-runs when the panel opens;
    header action is icon-only (`play_arrow`, `hourglass_top` while running);
    results only show after completion in a fixed-height result line (labels
    `small` `colSubtext`, values `normal` `colOnLayer2`), with the progress
    bar overlaid on that line and errors in the same slot.
  - Network panel: the primary connection card summarizes the active route
    and `Connection details` follows it. The `Wired` card is a
    `CollapsibleSectionCard` titled `Wired` with a `lan` icon and content rows
    (connection name + interface name in `colSubtext`, no IP, plus a
    `PanelPillButton` `Connect`/`Disconnect`); it stays available while on
    Wi-Fi so wired and Wi-Fi are switched by disconnecting the other. With a
    single wired device it is not collapsible (header + one row). With multiple
    wired devices it behaves like Wi-Fi: expanded lists all rows; when
    connected it defaults to collapsed header + connected row(s); manual
    chevron toggles override, and under height pressure it may collapse to the
    header only. Hero
    subtitle uses `Connected · Wired and Wi-Fi` when both are up. Quick stats
    in the primary card start with **public IP** (`public` globe icon), then
    **local IP** (`lan` icon), then one row with **download, upload, ping** in
    that order; public IP is fetched
    lazily via curl when the panel opens / connection changes and cached for
    five minutes. The `Wi-Fi`
    card header switch controls the radio; there is no "Available networks"
    label and no `Scan` button (auto-scan on open and every 20 s while the
    panel is open). Wi-Fi rows live in an internally scrollable `ListView`
    capped to the panel's remaining height so the panel itself does not
    scroll: leading signal icon (`colAccent`, active uses
    `colOnSecondaryContainer` + `fill: 1` on `colSecondaryContainer`), SSID,
    static lock for secured inactive networks, **no strength percentage** (the
    icon + Connection details carry it), and always-visible labeled
    `PanelPillButton`s `Forget` (saved/active) and `Disconnect` (active).
    Never reveal actions on hover or let hover change the row layout; hover
    only changes the row background. Collapsed Wi-Fi shows the header plus the
    active connection row when connected to Wi-Fi, and just the header when
    wired/not connected. Inline password prompt uses the bordered field
    pattern with show/hide, inline error, and `Cancel`/`Connect` pills; it
    stays open on failure and closes on success. Auto layout keeps the panel
    scroll-free and collapses Wi-Fi by default whenever a connection is
    already active (`Connection details` stays expanded by priority; Wi-Fi
    auto-expands only when not connected or when manually expanded, shrinking
    the Wi-Fi list height first and collapsing the lower-priority card to
    fit); manual chevron toggles override auto state and expanding a card
    auto-collapses others to compensate (manually expanding Wi-Fi collapses
    `Connection details` when needed so the network list does not open as a
    cramped scrolling sliver). When the general networking switch is off, both
    the Wired and Wi-Fi cards are hidden and the Wi-Fi radio is turned off too.
  - Never fork a local copy of a shared card component; fix the shared one.
- **Left sidebar (`SidebarLeft`)**:
  - `colLayer0` window, hero margin 12, full-width `SidebarCard`s with
    padding 12, title 17, optional header.
  - Order: hero clock → weather → calendar → productivity panel. The
    productivity panel fills remaining vertical height; content sits in a
    `Flickable` fallback (no scrollbar when it fits).
  - **Adaptive height rules**: compare the effective (logical, post-scaling)
    monitor height against 1080. Below 1080 the **productivity panel is hidden
    entirely**; if weather + calendar then fit expanded, stop there
    (e.g. the 810px-scale DP-1 fits both full). If they still do not fit, trim
    in this order: 1) Weather multi-day forecast strip (with divider; current
    conditions stay), 2) Calendar year-progress row, 3) Weather city picker.
    If it still does not fit, accept the `Flickable` scroll. Only vertical
    blocks are removed; horizontal geometry, fonts, and calendar cell sizes
    never change. `SidebarCard` title icons use neutral `colOnLayer1`.
  - **Productivity panel**: card with horizontal icon-only tabs (same
    `PrimaryTabBar` rules: selected `colPrimary` fill 0, accent underline 56px)
    in order **To Do**, **Alarms**, **Timers**; card padding 12.
  - **To Do**: single list (no done tab); each row has a leading list icon
    (`fiber_manual_record` when pending, `check` when done) and subtle hover
    background (`colLayer1Hover`, animated like calendar days). Left click
    toggles the check; right click opens rename in the same full-tab input
    cover prefilled with the task text. Done tasks stay in place with
    strikethrough and `colSubtext`, can be unchecked/renamed/deleted until
    reboot; on a new boot (`boot_id`) completed tasks are pruned. Add FAB hides
    the list/empty state/FAB (full-tab cover in the card background color, no
    extra card or title) and shows a centered input box (city-box pattern:
    height 38, radius `small`, `colSecondaryContainer`) with a text field and
    trailing 28×28 check / close buttons.
  - **Alarms/Reminders**: tab icon `reminder`; mixed triggers — Time, Timer
    (duration), Unlock, Restart (boot/wake); no bar presence. Fires a critical
    notification with the generic `×` first plus clock-icon snooze actions
    `+15 min` / `+1 h` (Timer uses `+5 min`). Repeat is available for Time
    (daily), Unlock (every unlock) and Restart (every boot/wake); Timer has no
    repeat (button hidden). Unlock triggers also fire on boot/wake. Event
    triggers without repeat are one-shot.
    Snoozing creates a separate list entry at the top, titled `Snooze of
    <parent>` with a live countdown, in a `colTertiaryContainer` box with
    `colOnTertiaryContainer` content, a toggle (enable/disable) and delete
    action. Every reminder/snooze row uses the same rounded box geometry
    (transparent background for normal reminders, tertiary container for
    snoozes) and the same inner margins; editable reminder rows show the same
    subtle `colLayer1Hover` hover background as calendar days/To Do rows.
    Duration reminders show a live
    `MM:SS` / `H:MM:SS` countdown in the list while enabled instead of the
    static duration.
    Add/edit hides the list behind a full-tab cover in the card background
    color (no outer card/title): label input bar in `colSecondaryContainer`
    with inline gray/white repeat button (hidden for Timer), trigger pills
    (selected uses `colPrimary` / `m3onPrimary`), then `HH:MM` time input or
    separate `HH` `MM` `SS` bars with `h`/`m`/`s` units for Timer — all input
    bars use `colSecondaryContainer` with `colOnSecondaryContainer` text;
    placeholders gray and fields truly empty; same normal font in Time and
    Timer; trailing `×` then `✓` icon buttons (same order as To Do) using
    built-in alignment (never `anchors.centerIn` in `contentItem`).
    While an input box is open, calendar arrow-key navigation is suspended:
    To Do uses Enter to confirm / Esc to cancel; Alarms uses Tab/Backtab
    between label, trigger selector and time/timer fields, arrows on the
    trigger selector (and Up/Down in fields) cycle Time/Timer/Unlock/Restart,
    Enter saves and Esc closes.
  - **Timers**: inner pill selector **Stopwatch / Timer / Pomodoro** with
    selected pills in `colPrimary`/`m3onPrimary` and centered icon+label content.
    All three modes share the same vertical skeleton inside the tab: fixed
    header slot 24px, number/input slot 60px, dots slot 20px, controls slot
    44px, with equal flex spacers above/below — so every big number/input sits
    at the same y and every play/reset/eye control aligns across modes.
    Controls: play always centered horizontally in the panel, accent
    background (`colAccent`/`m3onAccent`); reset always left of play and eye
    always last on the right in all modes, white (`colOnLayer1`) when active
    and gray (`colSubtext`) when eye inactive, eye `fill: 0`. Reset is white
    and clickable only when there is state to reset, otherwise gray
    (`colSubtext`) and disabled. Pomodoro dots are optically offset upward in
    their slot so vertical padding matches the number and control slots.
    Bar counters appear only while running; paused timers/stopwatch/pomodoro
    are hidden from the bar.
    - Stopwatch: reset / play / eye; no notifications; laps omitted.
    - Timer: single countdown with aligned **H/M/S** input boxes (74×48,
      `colSecondaryContainer`, units `h`/`m`/`s`, monospace) in the same
      number slot; reset/play/eye; eye toggles bar visibility (`showInBar`,
      default on); completion notification has `×` and clock-icon `+5 min`.
    - Pomodoro: real Focus / Short break / Long break cycle using
      `time.pomodoro` config (focus, breakTime, longBreak,
      cyclesBeforeLongBreak); phase title in the header slot with previous /
      next buttons beside it; cycle dots in the dots slot; reset/play/eye
      controls. Auto-advances phases, shows an internal notification with
      clock-icon `+5 min` (extends current phase), supports pause/resume/reset
      and manual prev/next; bar visibility via eye (`showInBar`, default off).
    - Bar counters use the same icons as their panel modes (`timer` for
      Stopwatch, `hourglass_empty` for Timer, `self_improvement` for
      Pomodoro), `colOnLayer0` icons/text matching the right bar info group,
      `fill: 0`, and monospace text for now.
  - Weather uses icon-only metrics (15px icon + 15px value), location selector
    height 38, full-width forecast row, no all-caps.
- **Main right sidebar (Arch)**:
  - Hero header → quick toggles → notifications card → bottom widget group.
  - Weather/calendar/todo live in `SidebarLeft`, not here.
- **Input / selector boxes** (`WeatherPanel` city box and `AudioPanel`
  `DeviceSelector` selected row) are one pattern:
  - Height **38px**, radius `small`, `colSecondaryContainer`.
  - Hover background `colSecondaryContainerHover` with color animation.
  - Horizontal padding **10px**, spacing **8px**.
  - Leading icon `larger` 19px, `colOnSecondaryContainer`, `fill: 1`.
  - Label: `normal` 16px, `colOnSecondaryContainer`, elided.
  - Trailing action button: **28×28**, radius full, transparent background,
    hover `colSecondaryContainerHover`, ripple
    `colSecondaryContainerActive`, icon `normal` 16px,
    `colOnSecondaryContainer`, optically centered (do not anchor the
    `MaterialSymbol` with `anchors.centerIn` inside `contentItem`; use its
    built-in alignment).
  - Password / input fields that need edges use `radius.small` with 2px
    border (`colPrimary` focused, `colOutlineVariant` otherwise).
- **Buttons:**
  - **PanelPillButton** (`common/widgets/PanelPillButton.qml`) is the shared
    action/selectable pill:
    - height 32, radius full, horizontal padding 12, spacing 6;
    - icon `normal` 16px, text `small` 15px;
    - disabled opacity 0.55;
    - inactive: `colLayer1` → hover `colLayer1Hover` → ripple
      `colLayer1Active`, text/icon `colOnLayer2`;
    - active: `colSecondaryContainer` → hover
      `colSecondaryContainerHover` → ripple `colSecondaryContainerActive`,
      text/icon `colOnSecondaryContainer`;
    - use for Battery, Network, and Bluetooth row actions and any new panel
      action pill.
  - **Footer pills** (CenterWidget footers): solid background
    (`m3colors.m3surfaceContainerHigh`) with opaque hover/active mixes;
    `NotificationStatusButton` is the reference: height 30, radius 15, icon
    `large` 17px, text `small` 15px. Updates `Refresh` and count pill follow
    the same metrics and solidity. Do not use translucent `colLayer*` behind
    footer pills that can overlap list content.
  - **Inline icon-only buttons:** 28×28, radius full, transparent background,
    hover `colLayer1Hover`, ripple `colLayer1Active`, icon `normal` 16px.
  - **Header icon-only buttons:** 34×34, radius full, icon `larger` 19px,
    same hover/ripple behavior.
  - **Toggle buttons (control center):** `QuickToggleButton` (GroupButton)
    50×50, radius `min(w,h)/3`, icon `larger` 19px, fill 1 when toggled,
    background `colPrimary` toggled / transparent normal; header action row
    buttons use the same component at 40×40. Do not change button size when
    changing icon size.
- **Tabs / widget groups:**
  - **CenterWidgetGroup** is a single notifications card: `colLayer2`, radius
    normal, padding 12, header row with neutral `notifications` icon
    (`larger`, `colOnLayer1`) + title `Notifications` (`large`,
    `colOnLayer1`), `NotificationList` list, footer pills `Silent`/`Clear`. No
    tabs or other pages.
  - **BottomWidgetGroup**: horizontal `PrimaryTabBar` + `SwipeView`: tabs
    **System**, **Resources**, **Updates** (System default). Box-widget tabs
    are **icon-only** (`showLabels: false`, no label and no tooltip) — rule for
    all box widget tabs from now on. Unselected icons stay `hugeass` 23px
    fill 0 in `colInactive`; selected icons are **not bold** (`fill: 0`) and
    use `colPrimary`; the underline is `colAccent`, 56px wide (wider than the
    icon), with a compact 34px icon-only tab height so it sits close under
    the icon. Content switches horizontally with SwipeView 250ms. Card
    padding 12px, same as other panels; no vertical rail or collapse.
  - **Tab list rows** (`ListValueRow`): simple compact single-line rows
    shared by Updates/Resources/System — height 30px, spacing 0px, no extra
    horizontal inset inside the card rail; leading neutral
    `MaterialSymbol` 15px `colSubtext`, label `normal` 16 `colOnLayer1`,
    right-aligned value `normal` 16 `colOnLayer1` (max 240px, elided),
    optional trailing 28×28 `content_copy` button. No colored icons, no
    second description line, no bold weights, no extra vertical gaps.
  - **System tab**: same `ListValueRow` with copy action on each field:
    User, Hostname, Uptime, Distro, Kernel, Terminal, Shell, CPU.
    No ascii art; memory/disk stay in Resources and network lives in the
    Network panel.
  - **Resources tab**: Processor, Memory, Storage, GPU (%), VRAM, Temperature,
    Download, Upload. Memory, Storage and VRAM use `used / total GB` without
    a redundant percentage (e.g. `1.4 / 8 GB`). GPU/VRAM rows appear when a
    GPU is detected
    (NVIDIA via `nvidia-smi`, AMD via DRM sysfs) and sit before Temperature
    and the network rows. Bar resource toggles in Settings → Bar → Resources
    include GPU and VRAM with the same always/threshold/off modes and
    thresholds.
  - All tab labels sentence/title case — no all-caps.
- **Empty states:** centered icon 44px + descriptive text 16px in
  `colSubtext`; keep compact.
- **Popups / suggestions / menus:**
  - Opaque `m3colors.m3surfaceContainerHigh` background, `radius.small`,
    border `outlineVariant` at ~45% opacity, `StyledRectangularShadow`.
  - Suggestion rows 38px high, two lines: name `normal` 16, region/country
    `smaller` 12 `colSubtext`, leading `location_on` `normal` 16 `fill: 0`.
  - Selected row `colSecondaryContainer` with `colOnSecondaryContainer`.
  - Limit to 4 visible suggestions so the popup fits within its card.
- **Notifications:**
  - App icons have **no tile/background** (`color: "transparent"`).
  - Fallback Material Symbols use `colOnLayer2` (critical: `m3error`).
  - Image masks use rounded rectangle radius `size / 3`.
  - **Internal module notifications** (Reminders, Timer, future Pomodoro):
    never auto-timeout — they stay until the user acts; always popup even in
    Silent mode; open expanded with action buttons visible; the generic `×`
    stays first (no extra `Dismiss` action); snooze actions show a clock icon
    plus `+15 min` / `+1 h` / `+5 min` labels; accent background
    (`colAccent`) with `m3onAccent` text/icons; the notification icon identifies
    the source (`reminder`, `timer`, etc.); action buttons use a slightly
    darker accent mix with `m3onAccent` foreground. External notifications keep
    the existing surface styles and timeouts. Transient notifications (e.g. the
    screen-snip clipboard toast with its action) are dismissed on timeout and
    never persisted to the notification panel.
- **Weather service / UI specifics:**
  - Location defaults to IP geolocation (`geo.omarchy.org`). A non-empty
    `bar.weather.city` overrides it, geocoded via Open-Meteo.
  - Open-Meteo is primary (current + 4-day forecast); wttr.in is fallback.
  - Today's forecast icon uses the current condition code.
  - Precipitation metric is the day's forecast total (`daily
    precipitation_sum` for Open-Meteo, sum of hourly `precipMM` for wttr),
    matching the forecast icon rather than instantaneous accumulation. Positive
    trace amounts below 0.1 mm (USCS 0.01 in) display as `<0.1 mm` / `<0.01 in`.
  - City box is the shared selector pattern above; trailing `×` resets to
    automatic IP location (`city = ""`, `enableGPS = true`).
  - The city box is the only place the "defined location" pin uses `fill: 1`;
    suggestion list pins are `fill: 0`.
- **Bluetooth specifics:**
  - Device rows (connected/paired/available) have no leading category icon;
    the row keeps the shared 10px left rail, device name (`normal`), status
    (`small` `colSubtext`), and the right-side action pill. Connected devices
    use the `colLayer1` card; active list rows use `colSecondaryContainer`.
- **Audio specifics:**
  - Optional cards are hidden when empty (Applications with no app audio
    streams, Media with no players) instead of showing empty-state boxes.
  - Output/Input main sliders use a slimmer scale (`0.7` via named local
    `mainVolumeSliderScale`); per-app sliders stay `0.4`.
  - Main output/input mute buttons are 32×32 with `huge` 22px icon.
  - Application row names are `small` 15px (below section title 17px);
    percentage is `small` 15 `colSubtext`.
  - Output/input selected device rows follow the shared selector pattern.
  - Browser/Electron MPRIS stubs with no title or artist are filtered out of the
    player list. Display titles are normalized: X/Twitter page titles are
    reduced to the tweet text, URLs are stripped, whitespace is collapsed, and
    long titles are clamped to 80 characters with an ellipsis; empty artist
    lines are hidden.
- **Bar specifics:**
  - Left: clickable `ClockWidget` (RippleButton highlight, radius
    `min(w,h)/3`, toggled `colSecondaryContainer`) → counters/media/resources
    slot. Priority: visible time counters (stopwatch via eye toggle, countdown
    timer, future pomodoro) side-by-side each with its own icon + monospace
    time, no priority among counters; then media; then resources. Alarms/
    reminders never appear in the bar. Clicking a counter opens the left
    sidebar on Timers with the matching mode.
  - Media/resources crossfade in place; media only while playing, uses
    `music_note` `fill: 0` inside the progress ring.
  - Panel bar buttons: 30×30, radius `min(w,h)/3`, icon `larger` 19px `fill: 1`
    (Audio exception 25px). Toggle background `colSecondaryContainer`.
  - Bar info indicators: `larger` 19px `fill: 0`.
  - Edge icon spacing: first icon on each side is equally spaced from the
    screen edge (currently 31px optical gap on both sides; left margin
    `screenRounding - 2`, right margin `screenRounding + 2`).
  - Workspaces: active selector and occupied backgrounds are rounded
    rectangles with radius `button / 3` (not pills); occupied connections set
    the joined side radius to 0. App icons are `IconImage`.
  - Tray (`SysTray`): hover drawer, chevron slides with the drawer, holds open
    while a context menu is open; context menu anchors to the clicked item;
    tray visibility toggle in Settings.
  - No decorative separators between bar groups.
- **Settings UI:**
  - Expose behavior through `Config.options`; toggles immediately persist to
    config and live state updates via bindings.
  - Use existing `ConfigSwitch`, `ConfigSpinBox`, `ConfigSelectionArray`,
    `ContentSection` / `ContentSubsection`, `MaterialTextField`.
  - Weather city empty means automatic IP; keep placeholder explanatory.

## 5. Motion

Use `Appearance.animation` curves/durations; avoid inventing unrelated
timings.

- Bottom widget tabs: horizontal `SwipeView` slide (`250ms`), matching the
  former center widget motion.
- Media ↔ Resources: crossfade + slight horizontal slide using
  `elementMoveEnter` / `elementMoveExit`; slot width animates with
  `elementMove`.
- Sidebar opening: Hyprland layer rules in `config/.config/hypr/hyprland/rules.lua`
  (`slide right` / `slide left`), matching `SidebarPanel` side.
- Hover color/background transitions: `elementMoveFast` color animation.
- Pill/button press/ripple: existing `RippleButton`/`GroupButton` behavior;
  do not create a custom press treatment unless shared.

## 6. Anti-patterns (learned the hard way)

- Do **not** implement mathematical squircles/superellipses or draw shapes
  with `Shape`/`PathSvg`; use rounded rectangles with radius `min / 3`.
- Do **not** introduce ALL CAPS labels or uppercase transforms.
- Do **not** replace icon + value rows with labeled text grids.
- Do **not** use translucent layer colors for popups or overlapping pills.
- Do **not** use `RowLayout` + `Layout.fillWidth` for equal-width columns with
  variable intrinsic widths; compute cell widths explicitly.
- Do **not** duplicate shared widgets locally (e.g. local
  `CollapsibleSectionCard` or `PillButton`); use or improve the shared one.
- Do **not** use raw pixel sizes for icons/text when a named token or named
  derived token exists; add a token if a new standard is needed.
- Do **not** change icon weight/size/fill on hover; only background changes.
  Selection is signaled by fill and active color/background.
- Do **not** use colored/circle icon backgrounds where the established
  pattern is a rounded rectangle; panel hero tiles are radius 16, selector
  boxes radius 12, action buttons radius full.
- Do **not** leave panel content with fixed arbitrary heights that create
  unused gaps; fill the remaining sidebar height (e.g. Todo) and keep no
  scroll when content fits.

## 7. Review checklist

Before committing visual changes:

1. Does every icon/text/radius use a named token (or documented named
   derivative)?
2. Are panel hero icons all 32px and all hero titles/subtitles consistent?
3. Are informational icons 15px neutral (`colSubtext`, `fill: 0`) and
   selected/active icons `fill: 1`?
4. Do hover states only alter background subtly, with no icon weight/size
   changes, and do selected/active states use `colSecondaryContainer` or
   `colPrimary` correctly?
5. Are popups, footer pills, and overlapping elements opaque and aligned to
   the same padding rail?
6. Are all labels sentence/title case (no ALL CAPS)?
7. Are shared components used instead of local forks?
8. Check `qs` log for QML errors and verify live behavior/visuals before
   committing. Do not run `./install.sh` or `sudo` for visual tests.
