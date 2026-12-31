import "root:/"
import "root:/modules/common"
import "root:/modules/common/widgets"
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

/**
 * Shared sidebar window used by the main right sidebar and feature panels.
 * Right panels are selected through GlobalStates.activeRightSidebar; the
 * left sidebar is selected through GlobalStates.activeLeftSidebar.
 */
PanelWindow {
    id: root

    property string panelId: ""
    property string side: "right" // "right" | "left"
    readonly property bool isLeft: side === "left"
    property int panelWidth: Appearance.sizes.sidebarWidth
    property int sidebarPadding: 15
    readonly property bool open: isLeft
        ? GlobalStates.activeLeftSidebar === panelId
        : GlobalStates.activeRightSidebar === panelId
    property double lastWheelSwitch: 0
    signal navigate(int direction)
    default property alias content: contentArea.data

    function close() {
        if (!open)
            return;
        if (isLeft)
            GlobalStates.closeLeftSidebar();
        else
            GlobalStates.closeRightSidebar();
    }

    function findFlickable(item) {
        if (!item)
            return null;
        if (typeof item.contentY === "number"
            && typeof item.contentHeight === "number"
            && typeof item.originY === "number"
            && typeof item.height === "number")
            return item;
        const children = item.children ?? [];
        for (let i = 0; i < children.length; ++i) {
            const found = root.findFlickable(children[i]);
            if (found)
                return found;
        }
        return null;
    }

    function canScroll(flickable, direction: int): bool {
        if (!flickable)
            return false;
        const maxY = Math.max(0, flickable.contentHeight - flickable.height);
        if (maxY <= 0.5)
            return false;
        if (direction > 0)
            return flickable.contentY < maxY - 1;
        return flickable.contentY > 1;
    }

    function handleWheel(event) {
        const dy = event.angleDelta.y;
        if (dy === 0)
            return;
        const direction = dy < 0 ? 1 : -1;
        const flickable = root.findFlickable(contentArea);
        if (flickable && root.canScroll(flickable, direction)) {
            event.accepted = false;
            return;
        }
        const now = Date.now();
        if (now - root.lastWheelSwitch < 250) {
            event.accepted = true;
            return;
        }
        root.lastWheelSwitch = now;
        GlobalStates.stepRightSidebar(direction);
        event.accepted = true;
    }

    function panelMonitor() {
        const monitors = Hyprland.monitors?.values ?? [];
        return monitors.find(monitor => monitor.name === GlobalStates.panelScreenName) ?? null;
    }

    function pointInPanelScreen(x, y) {
        const monitor = root.panelMonitor();
        if (!monitor)
            return false;
        return x >= monitor.x && x < monitor.x + monitor.width
            && y >= monitor.y && y < monitor.y + monitor.height;
    }

    function armGrab() {
        if (!root.open || !root.visible)
            return;
        grab.active = false;
        grab.active = true;
    }

    function handleGrabCleared() {
        if (!root.open)
            return;
        rearmTimer.stop();
        cursorCheck.closeOnSameScreen = true;
        if (!cursorCheck.running)
            cursorCheck.running = true;
    }

    onOpenChanged: {
        if (open) {
            Qt.callLater(() => {
                if (!root.open)
                    return;
                contentArea.forceActiveFocus();
                root.armGrab();
                layerScreenTimer.restart();
            });
        } else {
            layerScreenTimer.stop();
            rearmTimer.stop();
            grab.active = false;
        }
    }

    visible: open
    exclusiveZone: 0
    implicitWidth: panelWidth
    WlrLayershell.namespace: isLeft ? "quickshell:sidebarLeft" : "quickshell:sidebarRight"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"

    anchors {
        top: true
        bottom: true
        left: root.isLeft
        right: !root.isLeft
    }

    HyprlandFocusGrab {
        id: grab
        windows: [ root ].concat(GlobalStates.barWindows)
        active: false
        onCleared: () => {
            if (root.open)
                root.handleGrabCleared();
        }
    }

    // The compositor picks the output for the layer surface, so ask Hyprland
    // which monitor actually owns it instead of trusting QWindow.screen().
    Process {
        id: layerScreenCheck
        command: ["hyprctl", "layers", "-j"]
        stdout: StdioCollector {
            id: layerScreenStdout
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0 || !root.open)
                return;
            let layers;
            try {
                layers = JSON.parse(String(layerScreenStdout.text ?? "{}"));
            } catch (e) {
                return;
            }
            const namespace = root.isLeft ? "quickshell:sidebarLeft" : "quickshell:sidebarRight";
            let found = "";
            for (const monitorName in layers) {
                if (found.length > 0)
                    break;
                const levels = layers[monitorName]?.levels ?? {};
                for (const level in levels) {
                    const items = levels[level] ?? [];
                    if (items.some(item => item?.namespace === namespace)) {
                        found = monitorName;
                        break;
                    }
                }
            }
            if (found.length > 0) {
                GlobalStates.panelScreenName = found;
                layerScreenTimer.stop();
            }
        }
    }

    Timer {
        id: layerScreenTimer
        interval: 50
        repeat: true
        running: false
        onTriggered: {
            if (root.open && !layerScreenCheck.running)
                layerScreenCheck.running = true;
        }
    }

    // Only close when the click lands on the monitor the panel belongs to.
    // Clicking another monitor leaves the panel open; the grab re-arms once
    // the pointer returns to the panel's monitor so the next outside click
    // there closes it.
    Process {
        id: cursorCheck
        property bool closeOnSameScreen: false
        command: ["hyprctl", "cursorpos", "-j"]
        stdout: StdioCollector {
            id: cursorCheckStdout
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                return;
            let pos;
            try {
                pos = JSON.parse(String(cursorCheckStdout.text ?? ""));
            } catch (e) {
                return;
            }
            const closeIfSameScreen = cursorCheck.closeOnSameScreen;
            cursorCheck.closeOnSameScreen = false;
            const onPanelScreen = root.pointInPanelScreen(pos.x, pos.y);
            if (closeIfSameScreen) {
                if (onPanelScreen) {
                    root.close();
                } else if (root.open) {
                    rearmTimer.restart();
                }
            } else if (onPanelScreen && root.open && !grab.active) {
                rearmTimer.stop();
                root.armGrab();
            }
        }
    }

    Timer {
        id: rearmTimer
        interval: 150
        repeat: true
        running: false
        onTriggered: {
            if (!root.open) {
                stop();
                return;
            }
            if (!grab.active && !cursorCheck.running)
                cursorCheck.running = true;
        }
    }

    Item {
        anchors {
            top: parent.top
            bottom: parent.bottom
            right: parent.right
            left: parent.left
            topMargin: Appearance.sizes.hyprlandGapsOut
            rightMargin: root.isLeft ? Appearance.sizes.elevationMargin : Appearance.sizes.hyprlandGapsOut
            bottomMargin: Appearance.sizes.hyprlandGapsOut
            leftMargin: root.isLeft ? Appearance.sizes.hyprlandGapsOut : Appearance.sizes.elevationMargin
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

            PanelBorder {}

            Item {
                id: contentArea
                anchors.fill: parent
                anchors.margins: root.sidebarPadding
                focus: root.open

                Keys.onPressed: (event) => {
                    if (root.isLeft && GlobalStates.leftSidebarInputOpen)
                        return;
                    if (event.key === Qt.Key_Escape) {
                        root.close();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Up) {
                        if (root.isLeft)
                            root.navigate(-1);
                        else
                            GlobalStates.stepRightSidebar(-1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Down) {
                        if (root.isLeft)
                            root.navigate(1);
                        else
                            GlobalStates.stepRightSidebar(1);
                        event.accepted = true;
                    } else if (root.isLeft && event.key === Qt.Key_Space) {
                        root.navigate(0);
                        event.accepted = true;
                    }
                }

                WheelHandler {
                    id: panelWheelNavigation
                    enabled: !root.isLeft
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: (event) => root.handleWheel(event)
                }
            }
        }
    }
}
