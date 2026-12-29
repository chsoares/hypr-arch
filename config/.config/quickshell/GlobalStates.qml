import "root:/modules/common/"
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
pragma Singleton
pragma ComponentBehavior: Bound

Singleton {
    id: root
    property string activeRightSidebar: "" // "" | "main" | "audio" | "network" | "bluetooth" | "battery"
    readonly property bool sidebarRightOpen: activeRightSidebar !== ""
    readonly property var rightSidebarOrder: ["bluetooth", "network", "battery", "audio", "main"]
    property var barWindows: []
    property bool overviewOpen: false
    property bool workspaceShowNumbers: false
    property bool superReleaseMightTrigger: true

    function openRightSidebar(panel: string) {
        activeRightSidebar = panel;
    }

    function closeRightSidebar() {
        activeRightSidebar = "";
    }

    function toggleRightSidebar(panel: string) {
        activeRightSidebar = activeRightSidebar === panel ? "" : panel;
    }

    function stepRightSidebar(direction: int) {
        const order = root.rightSidebarOrder;
        const current = order.indexOf(root.activeRightSidebar);
        if (current < 0) {
            root.openRightSidebar(order[0]);
            return;
        }
        const next = (current + direction + order.length) % order.length;
        root.openRightSidebar(order[next]);
    }

    function registerBarWindow(window) {
        if (!window || root.barWindows.includes(window))
            return;
        const list = root.barWindows.slice();
        list.push(window);
        root.barWindows = list;
    }

    function unregisterBarWindow(window) {
        const list = root.barWindows.filter(item => item !== window);
        if (list.length !== root.barWindows.length)
            root.barWindows = list;
    }

    // When user is not reluctant while pressing super, they probably don't need to see workspace numbers
    onSuperReleaseMightTriggerChanged: { 
        workspaceShowNumbersTimer.stop()
    }

    Timer {
        id: workspaceShowNumbersTimer
        interval: Config.options.bar.workspaces.showNumberDelay
        // interval: 0
        repeat: false
        onTriggered: {
            workspaceShowNumbers = true
        }
    }

    GlobalShortcut {
        name: "workspaceNumber"
        description: qsTr("Hold to show workspace numbers, release to show icons")

        onPressed: {
            workspaceShowNumbersTimer.start()
        }
        onReleased: {
            workspaceShowNumbersTimer.stop()
            workspaceShowNumbers = false
        }
    }
}