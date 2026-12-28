import "root:/modules/common"
import "root:/modules/common/widgets"
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray

/**
 * System tray drawer: a chevron that reveals the tray icons on hover.
 */
Item {
    id: root

    required property var bar

    readonly property int itemCount: SystemTray.items?.values?.length ?? 0
    readonly property real chevronWidth: 18
    readonly property real itemsWidth: trayRow.implicitWidth > 0 ? trayRow.implicitWidth + 10 : 0
    property bool expanded: false
    property real revealProgress: expanded ? 1 : 0

    visible: itemCount > 0
    Layout.fillHeight: true
    Layout.fillWidth: false
    implicitWidth: chevronWidth + itemsWidth * revealProgress
    implicitHeight: Appearance.sizes.baseBarHeight
    clip: true

    Behavior on revealProgress {
        NumberAnimation {
            duration: Appearance.animation.elementMoveFast.duration
            easing.type: Appearance.animation.elementMoveFast.type
            easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
        }
    }

    HoverHandler {
        id: hoverHandler
        onHoveredChanged: root.expanded = hovered
    }

    RowLayout {
        id: trayRow
        anchors.right: chevron.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height
        spacing: 12

        Repeater {
            model: SystemTray.items

            SysTrayItem {
                required property SystemTrayItem modelData
                item: modelData
                bar: root.bar
                Layout.fillHeight: true
                Layout.alignment: Qt.AlignVCenter
            }
        }
    }

    MaterialSymbol {
        id: chevron
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: "chevron_left"
        iconSize: Appearance.font.pixelSize.larger
        color: Appearance.colors.colOnLayer0
    }
}
