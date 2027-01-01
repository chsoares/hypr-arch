import "root:/modules/common"
import "root:/modules/common/widgets"
import QtQuick
import QtQuick.Layouts

/**
 * Compact single-line list row: leading icon, label, right-aligned value and
 * optional trailing copy action. Keeps the shared panel list rail.
 */
Rectangle {
    id: root

    property string iconName: ""
    property string label: ""
    property string value: ""
    property bool showCopy: false
    readonly property bool copyable: showCopy && value.length > 0 && value !== "—"
    signal copyRequested()

    implicitHeight: 30
    radius: Appearance.rounding.small
    color: "transparent"

    RowLayout {
        anchors.fill: parent
        spacing: 8

        MaterialSymbol {
            Layout.alignment: Qt.AlignVCenter
            text: root.iconName
            iconSize: Appearance.font.pixelSize.small
            color: Appearance.colors.colSubtext
        }

        StyledText {
            Layout.alignment: Qt.AlignVCenter
            Layout.minimumWidth: 0
            Layout.maximumWidth: 200
            text: root.label
            font.pixelSize: Appearance.font.pixelSize.normal
            color: Appearance.colors.colOnLayer1
            elide: Text.ElideRight
        }

        Item {
            Layout.fillWidth: true
        }

        StyledText {
            Layout.alignment: Qt.AlignVCenter
            Layout.minimumWidth: 0
            Layout.maximumWidth: 240
            Layout.preferredWidth: Math.min(implicitWidth, 240)
            text: root.value
            font.pixelSize: Appearance.font.pixelSize.normal
            color: Appearance.colors.colOnLayer1
            horizontalAlignment: Text.AlignRight
            elide: Text.ElideRight
        }

        RippleButton {
            Layout.alignment: Qt.AlignVCenter
            visible: root.copyable
            implicitWidth: 28
            implicitHeight: 28
            buttonRadius: Appearance.rounding.full
            onClicked: root.copyRequested()

            contentItem: MaterialSymbol {
                anchors.centerIn: parent
                text: "content_copy"
                iconSize: Appearance.font.pixelSize.normal
                color: Appearance.colors.colSubtext
            }
        }
    }
}
