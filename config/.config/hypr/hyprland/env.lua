local home_dir = os.getenv("HOME")

-- Wayland
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- Input method (fcitx)
hl.env("QT_IM_MODULE", "fcitx")
hl.env("XMODIFIERS", "@im=fcitx")
hl.env("SDL_IM_MODULE", "fcitx")
hl.env("GLFW_IM_MODULE", "ibus")
hl.env("INPUT_METHOD", "fcitx")

-- GTK4 on Wayland drops dead-key composition in some apps (e.g. GNOME Text
-- Editor). Use the simple IM context so accented characters compose reliably.
hl.env("GTK_IM_MODULE", "simple")

-- Themes
hl.env("QT_QPA_PLATFORM", "wayland")
hl.env("QT_QPA_PLATFORMTHEME", "gtk3")

-- GTK4 4.24+ unconditionally creates ext_background_effect_surface_v1 with an
-- empty blur region, which tells the compositor to stop blurring GTK windows.
-- Disable the protocol in GTK so Hyprland applies its own blur consistently.
hl.env("GDK_WAYLAND_DISABLE", "ext_background_effect_manager_v1")

-- Virtual environment
hl.env("ILLOGICAL_IMPULSE_VIRTUAL_ENV", home_dir .. "/.local/state/quickshell/.venv")
