import "root:/modules/common"
import "root:/modules/common/widgets"
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray

/**
 * System tray drawer, modeled after Omarchy's tray: a chevron at the outer
 * edge that slides along with the drawer on hover, revealing the tray icons
 * between itself and the rest of the bar. The drawer stays open while one of
 * its context menus is visible.
 */
Item {
    id: root

    required property var bar

    readonly property int itemCount: SystemTray.items?.values?.length ?? 0
    readonly property real chevronWidth: 18
    readonly property real contentGap: 8
    readonly property real itemsWidth: trayRow.implicitWidth
    readonly property bool menuOpen: activeMenuItem !== null

    property var activeMenuItem: null
    property bool hovered: false
    property real revealProgress: (hovered || menuOpen) ? 1 : 0

    function reportMenu(item, open) {
        if (open) {
            root.activeMenuItem = item;
        } else if (root.activeMenuItem === item) {
            root.activeMenuItem = null;
        }
    }

    visible: itemCount > 0
    Layout.fillHeight: true
    Layout.fillWidth: false
    implicitWidth: chevronWidth + (contentGap + itemsWidth) * revealProgress
    implicitHeight: Appearance.sizes.baseBarHeight
    clip: true

    Behavior on revealProgress {
        NumberAnimation {
            duration: (root.hovered || root.menuOpen) ? 200 : 135
            easing.type: Easing.BezierSpline
            easing.bezierCurve: (root.hovered || root.menuOpen)
                ? Appearance.animationCurves.emphasizedDecel
                : Appearance.animationCurves.emphasizedAccel
        }
    }

    HoverHandler {
        id: hoverHandler
        onHoveredChanged: root.hovered = hovered
    }

    RowLayout {
        id: contentRow
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        height: root.height
        spacing: 0

        Item {
            Layout.preferredWidth: root.chevronWidth
            Layout.fillHeight: true

            MaterialSymbol {
                anchors.centerIn: parent
                text: "chevron_left"
                iconSize: Appearance.font.pixelSize.larger
                color: Appearance.colors.colOnLayer0
            }
        }

        RowLayout {
            id: trayRow
            Layout.leftMargin: root.contentGap
            Layout.fillHeight: true
            spacing: 12

            Repeater {
                model: SystemTray.items

                SysTrayItem {
                    required property SystemTrayItem modelData
                    item: modelData
                    bar: root.bar
                    tray: root
                    Layout.fillHeight: true
                    Layout.alignment: Qt.AlignVCenter
                }
            }
        }
    }
}
