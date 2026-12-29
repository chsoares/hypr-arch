pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Single source of truth for package updates shared by the bar indicator and
 * the sidebar Updates tab.
 */
Singleton {
    id: root

    property var packagesList: []
    property bool isLoading: false
    property bool hasChecked: false
    property string lastError: ""

    readonly property int updateCount: root.packagesList.length
    readonly property bool hasUpdates: root.updateCount > 0

    function parseLine(line: string): var {
        const parts = String(line).trim().split(/\s+/);
        const arrow = parts.indexOf("->");
        const name = parts.length > 0 ? parts[0] : "";
        const currentVersion = arrow > 1 ? parts[arrow - 1] : "";
        const newVersion = arrow >= 0 && arrow + 1 < parts.length ? parts[arrow + 1] : (parts.length > 1 ? parts[1] : "");
        return { name: name, currentVersion: currentVersion, newVersion: newVersion };
    }

    function checkUpdates() {
        if (checkProcess.running)
            return;
        root.lastError = "";
        checkProcess.running = true;
    }

    Process {
        id: checkProcess
        command: ["checkupdates"]
        stdout: StdioCollector { id: checkStdout }
        stderr: StdioCollector { id: checkStderr }

        onStarted: root.isLoading = true

        onExited: (exitCode, exitStatus) => {
            root.isLoading = false;
            root.hasChecked = true;
            const output = String(checkStdout.text ?? "").trim();
            const errors = String(checkStderr.text ?? "").trim();
            root.lastError = exitCode === 0 || exitCode === 2 ? "" : errors;

            if (exitCode === 0 && output.length > 0) {
                const lines = output.split("\n").filter(line => line.trim().length > 0);
                root.packagesList = lines.map(line => root.parseLine(line));
            } else if (exitCode === 0 || exitCode === 2) {
                root.packagesList = [];
            }
        }
    }

    Timer {
        interval: 300000
        running: true
        repeat: true
        onTriggered: root.checkUpdates()
    }

    Component.onCompleted: root.checkUpdates()
}
