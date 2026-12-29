import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/modules/common/functions/color_utils.js" as ColorUtils
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Layouts

RippleButton {
    id: root

    property string iconName: ""
    property string iconSource: ""
    property real iconSize: Appearance.font.pixelSize.larger
    property real iconFill: 1

    Layout.alignment: Qt.AlignVCenter
    Layout.fillWidth: false
    implicitWidth: 30
    implicitHeight: 30
    buttonRadius: Math.min(implicitWidth, implicitHeight) / 3

    colBackground: ColorUtils.transparentize(Appearance.colors.colLayer1Hover, 1)
    colBackgroundHover: Appearance.colors.colLayer1Hover
    colRipple: Appearance.colors.colLayer1Active
    colBackgroundToggled: Appearance.colors.colSecondaryContainer
    colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
    colRippleToggled: Appearance.colors.colSecondaryContainerActive

    contentItem: Item {
        implicitWidth: 20
        implicitHeight: 20

        MaterialSymbol {
            anchors.centerIn: parent
            visible: root.iconName.length > 0
            text: root.iconName
            iconSize: root.iconSize
            fill: root.iconFill
            color: root.toggled ? Appearance.m3colors.m3onSecondaryContainer : Appearance.colors.colOnLayer0
        }

        CustomIcon {
            id: customIcon
            anchors.centerIn: parent
            visible: root.iconSource.length > 0
            width: root.iconSize
            height: root.iconSize
            source: root.iconSource
        }

        ColorOverlay {
            anchors.fill: customIcon
            visible: root.iconSource.length > 0
            source: customIcon
            color: root.toggled ? Appearance.m3colors.m3onSecondaryContainer : Appearance.colors.colOnLayer0
        }
    }
}
