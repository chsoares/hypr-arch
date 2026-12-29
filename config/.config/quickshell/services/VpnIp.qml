pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

/**
 * VPN IP indicator shared by all bar instances.
 */
Singleton {
    id: root

    property string ipAddress: ""
    // Kept under the old name for compatibility; now means tun0 or wg0 has an IPv4 address.
    property bool tun0IsUp: false

    function refresh() {
        ipProcess.running = false;
        ipProcess.running = true;
    }

    Process {
        id: ipProcess
        running: true
        command: ["bash", "-c", "for iface in tun0 wg0; do ip=$(ip -4 addr show \"$iface\" 2>/dev/null | grep -oP '(?<=inet\\s)\\d+(\\.\\d+){3}' | head -n 1); if [ -n \"$ip\" ]; then echo \"$ip\"; exit 0; fi; done"]
        stdout: StdioCollector { id: ipStdout }

        onExited: (exitCode, exitStatus) => {
            const output = String(ipStdout.text ?? "").trim();
            if (exitCode === 0 && output.length > 0) {
                root.ipAddress = output;
                root.tun0IsUp = true;
            } else {
                root.ipAddress = "";
                root.tun0IsUp = false;
            }
        }
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }
}
