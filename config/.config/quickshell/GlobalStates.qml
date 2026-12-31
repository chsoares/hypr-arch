import "root:/modules/common/"
import "root:/services"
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
    readonly property var rightSidebarOrder: {
        const order = [];
        if (BluetoothStatus.bluetoothEnabled)
            order.push("bluetooth");
        order.push("network");
        if (Battery.available)
            order.push("battery");
        order.push("audio");
        order.push("main");
        return order;
    }
    property string activeLeftSidebar: "" // "" | "clock"
    property string panelScreenName: "" // monitor where sidebar panels open
    property int leftSidebarTab: 0 // 0: To Do, 1: Alarms, 2: Timers
    property int leftSidebarTimerMode: 0 // 0: Stopwatch, 1: Timer, 2: Pomodoro
    property bool leftSidebarInputOpen: false
    readonly property bool sidebarLeftOpen: activeLeftSidebar !== ""
    property var barWindows: []
    property bool overviewOpen: false
    property bool workspaceShowNumbers: false
    property bool superReleaseMightTrigger: true

    function openRightSidebar(panel: string) {
        if (activeLeftSidebar !== "")
            activeLeftSidebar = "";
        activeRightSidebar = panel;
    }

    function closeRightSidebar() {
        activeRightSidebar = "";
    }

    function toggleRightSidebar(panel: string) {
        if (activeRightSidebar === panel)
            closeRightSidebar();
        else
            openRightSidebar(panel);
    }

    function openLeftSidebar(panel: string) {
        if (activeRightSidebar !== "")
            activeRightSidebar = "";
        activeLeftSidebar = panel;
    }

    function closeLeftSidebar() {
        activeLeftSidebar = "";
    }

    function toggleLeftSidebar(panel: string) {
        if (activeLeftSidebar === panel)
            closeLeftSidebar();
        else
            openLeftSidebar(panel);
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