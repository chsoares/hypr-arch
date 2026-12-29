import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/modules/common/functions/color_utils.js" as ColorUtils
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

GroupButton {
    id: button
    property string buttonText: ""
    property string buttonIcon: ""

    baseWidth: content.implicitWidth + 10 * 2
    baseHeight: 30

    buttonRadius: baseHeight / 2
    buttonRadiusPressed: Appearance.rounding.small
    colBackground: Appearance.m3colors.m3surfaceContainerHigh
    colBackgroundHover: ColorUtils.mix(Appearance.m3colors.m3surfaceContainerHigh, Appearance.m3colors.m3onSurface, 0.90)
    colBackgroundActive: ColorUtils.mix(Appearance.m3colors.m3surfaceContainerHigh, Appearance.m3colors.m3onSurface, 0.80)
    colBackgroundToggled: Appearance.m3colors.m3primary
    colBackgroundToggledHover: ColorUtils.mix(Appearance.m3colors.m3primary, Appearance.m3colors.m3onSurface, 0.92)
    colBackgroundToggledActive: ColorUtils.mix(Appearance.m3colors.m3primary, Appearance.m3colors.m3onSurface, 0.85)
    property color colText: toggled ? Appearance.m3colors.m3onPrimary : Appearance.colors.colOnLayer1

    contentItem: Item {
        id: content
        anchors.fill: parent
        implicitWidth: contentRowLayout.implicitWidth
        implicitHeight: contentRowLayout.implicitHeight
        RowLayout {
            id: contentRowLayout
            anchors.centerIn: parent
            spacing: 5
            MaterialSymbol {
                text: buttonIcon
                iconSize: Appearance.font.pixelSize.large
                color: button.colText
            }
            StyledText {
                text: buttonText
                font.pixelSize: Appearance.font.pixelSize.small
                color: button.colText
            }
        }
    }

}