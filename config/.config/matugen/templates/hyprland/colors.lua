hl.config({
    general = {
        col = {
            active_border   = "rgba({{colors.outline.default.hex_stripped}}AA)",
            inactive_border = "rgba({{colors.outline_variant.default.hex_stripped}}AA)",
        },
    },
    misc = {
        background_color = "rgba({{colors.surface.dark.hex_stripped}}FF)",
    },
})

-- pinned windows
hl.window_rule({
    match        = { pin = 1 },
    border_color = "rgba({{colors.primary.default.hex_stripped}}AA) rgba({{colors.primary.default.hex_stripped}}77)",
})

-- fullscreen windows (applycolor.sh replaces this with the shared accent)
hl.window_rule({
    match        = { fullscreen = 1 },
    border_color = "rgba({{colors.primary.default.hex_stripped}}AA)",
    border_size  = 3,
})
