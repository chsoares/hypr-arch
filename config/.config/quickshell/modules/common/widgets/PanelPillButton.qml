import "root:/modules/common"
import "root:/modules/common/widgets"
import QtQuick
import QtQuick.Layouts

/**
 * Shared pill action button for panel actions and selectable options.
 */
RippleButton {
    id: button

    property string iconName: ""
    property string label: ""
    property bool active: false

    implicitHeight: 32
    implicitWidth: row.implicitWidth + 24
    buttonRadius: Appearance.rounding.full
    opacity: enabled ? 1 : 0.55
    colBackground: active ? Appearance.colors.colSecondaryContainer : Appearance.colors.colLayer1
    colBackgroundHover: active ? Appearance.colors.colSecondaryContainerHover : Appearance.colors.colLayer1Hover
    colRipple: active ? Appearance.colors.colSecondaryContainerActive : Appearance.colors.colLayer1Active

    contentItem: RowLayout {
        id: row
        spacing: 6

        MaterialSymbol {
            visible: button.iconName.length > 0
            text: button.iconName
            iconSize: Appearance.font.pixelSize.normal
            color: button.active ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer2
        }

        StyledText {
            text: button.label
            font.pixelSize: Appearance.font.pixelSize.small
            color: button.active ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer2
        }
    }
}
