import "root:/"
import "root:/modules/common"
import "root:/modules/common/widgets"
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

/**
 * Shared right-docked sidebar window used by the main sidebar and feature panels.
 * The active panel is selected through GlobalStates.activeRightSidebar.
 */
PanelWindow {
    id: root

    property string panelId: ""
    property int panelWidth: Appearance.sizes.sidebarWidth
    property int sidebarPadding: 15
    readonly property bool open: GlobalStates.activeRightSidebar === panelId
    default property alias content: contentArea.data

    function close() {
        if (open)
            GlobalStates.closeRightSidebar();
    }

    visible: open
    exclusiveZone: 0
    implicitWidth: panelWidth
    WlrLayershell.namespace: "quickshell:sidebarRight"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"

    anchors {
        top: true
        right: true
        bottom: true
    }

    HyprlandFocusGrab {
        id: grab
        windows: [ root ]
        active: root.open
        onCleared: () => {
            if (root.open)
                root.close();
        }
    }

    Item {
        anchors {
            top: parent.top
            bottom: parent.bottom
            right: parent.right
            left: parent.left
            topMargin: Appearance.sizes.hyprlandGapsOut
            rightMargin: Appearance.sizes.hyprlandGapsOut
            bottomMargin: Appearance.sizes.hyprlandGapsOut
            leftMargin: Appearance.sizes.elevationMargin
        }

        StyledRectangularShadow {
            target: sidebarBackground
        }

        Rectangle {
            id: sidebarBackground
            anchors.fill: parent
            clip: true
            color: Appearance.colors.colLayer0
            radius: Appearance.rounding.screenRounding - Appearance.sizes.hyprlandGapsOut + 1

            Item {
                id: contentArea
                anchors.fill: parent
                anchors.margins: root.sidebarPadding
                focus: root.open

                Keys.onPressed: (event) => {
                    if (event.key === Qt.Key_Escape) {
                        root.close();
                        event.accepted = true;
                    }
                }
            }
        }
    }
}
