import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/services"
import "./notifications"
import QtQuick
import QtQuick.Layouts

/**
 * Center card of the main right sidebar: notifications only.
 */
Rectangle {
    id: root
    radius: Appearance.rounding.normal
    color: Appearance.colors.colLayer2

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                text: "notifications"
                iconSize: Appearance.font.pixelSize.larger
                color: Appearance.colors.colOnLayer1
            }

            StyledText {
                Layout.fillWidth: true
                text: qsTr("Notifications")
                font.pixelSize: Appearance.font.pixelSize.large
                color: Appearance.colors.colOnLayer1
            }
        }

        NotificationList {
            Layout.fillWidth: true
            Layout.fillHeight: true
        }
    }
}
