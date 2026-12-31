# TODO / Future phases

See [`HANDOFF.md`](HANDOFF.md) for the current v2 sprint state, invariants and testing notes.

## Theming & matugen

- Explore matugen more deeply and build original palettes/schemes instead of
  reusing the inherited end-4 presets. Several palette options in
  Super+I → Services currently produce nearly identical palettes.
- Consider moving the remaining generated colors (terminal `term*` palette
  and `success*`) onto the same matugen-driven source of truth; today
  `colors.json` is authoritative for Material tokens and `accent`, while the
  Python generator still provides the terminal palette.

## Network

- Add Wi-Fi mock support and a combined wired + Wi-Fi scenario for testing
  the Network panel without real hardware changes.

## Phase 2

- Tailscale + Agents panel.
