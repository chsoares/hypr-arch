import "root:/modules/common"
import QtQuick

/**
 * Inner border for QuickShell panel surfaces.
 * Drawn inside the parent bounds with the same thickness as Hyprland window
 * borders so rounded corners stay aligned with the panel background.
 */
Rectangle {
    id: root

    anchors.fill: parent
    z: 10000
    color: "transparent"
    radius: parent?.radius ?? Appearance.rounding.normal
    border.width: Appearance.sizes.hyprlandBorderSize
    border.color: Appearance.colors.colPanelBorder
    antialiasing: true
}
