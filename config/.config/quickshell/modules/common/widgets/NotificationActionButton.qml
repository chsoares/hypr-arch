import "root:/modules/common"
import "root:/services"
import "root:/modules/common/functions/color_utils.js" as ColorUtils
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications

RippleButton {
    id: button
    property string buttonText
    property string iconName: ""
    property string urgency
    property bool onAccent: false

    implicitHeight: 30
    leftPadding: 15
    rightPadding: 15
    buttonRadius: Appearance.rounding.small
    colBackground: onAccent
        ? ColorUtils.mix(Appearance.colors.colAccent, Appearance.m3colors.m3onAccent, 0.86)
        : ((urgency == NotificationUrgency.Critical) ? Appearance.colors.colSecondaryContainer : Appearance.colors.colSurfaceContainerHighest)
    colBackgroundHover: onAccent
        ? ColorUtils.mix(Appearance.colors.colAccent, Appearance.m3colors.m3onAccent, 0.78)
        : ((urgency == NotificationUrgency.Critical) ? Appearance.colors.colSecondaryContainerHover : Appearance.colors.colSurfaceContainerHighestHover)
    colRipple: onAccent
        ? ColorUtils.mix(Appearance.colors.colAccent, Appearance.m3colors.m3onAccent, 0.70)
        : ((urgency == NotificationUrgency.Critical) ? Appearance.colors.colSecondaryContainerActive : Appearance.colors.colSurfaceContainerHighestActive)

    contentItem: Item {
        implicitWidth: actionRow.implicitWidth
        implicitHeight: actionRow.implicitHeight

        RowLayout {
            id: actionRow
            anchors.centerIn: parent
            spacing: 5

            MaterialSymbol {
                visible: button.iconName.length > 0
                text: button.iconName
                iconSize: Appearance.font.pixelSize.normal
                color: button.onAccent
                    ? Appearance.m3colors.m3onAccent
                    : ((button.urgency == NotificationUrgency.Critical) ? Appearance.m3colors.m3onSurfaceVariant : Appearance.m3colors.m3onSurface)
            }

            StyledText {
                text: button.buttonText
                color: button.onAccent
                    ? Appearance.m3colors.m3onAccent
                    : ((button.urgency == NotificationUrgency.Critical) ? Appearance.m3colors.m3onSurfaceVariant : Appearance.m3colors.m3onSurface)
            }
        }
    }
}