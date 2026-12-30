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
    property color activeBackground: Appearance.colors.colSecondaryContainer
    property color activeBackgroundHover: Appearance.colors.colSecondaryContainerHover
    property color activeBackgroundActive: Appearance.colors.colSecondaryContainerActive
    property color activeForeground: Appearance.colors.colOnSecondaryContainer

    implicitHeight: 32
    implicitWidth: row.implicitWidth + 24
    buttonRadius: Appearance.rounding.full
    opacity: enabled ? 1 : 0.55
    colBackground: active ? activeBackground : Appearance.colors.colLayer1
    colBackgroundHover: active ? activeBackgroundHover : Appearance.colors.colLayer1Hover
    colRipple: active ? activeBackgroundActive : Appearance.colors.colLayer1Active

    contentItem: Item {
        implicitWidth: row.implicitWidth
        implicitHeight: row.implicitHeight

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 6

            MaterialSymbol {
                visible: button.iconName.length > 0
                text: button.iconName
                iconSize: Appearance.font.pixelSize.normal
                color: button.active ? button.activeForeground : Appearance.colors.colOnLayer2
            }

            StyledText {
                text: button.label
                font.pixelSize: Appearance.font.pixelSize.small
                color: button.active ? button.activeForeground : Appearance.colors.colOnLayer2
            }
        }
    }
}
