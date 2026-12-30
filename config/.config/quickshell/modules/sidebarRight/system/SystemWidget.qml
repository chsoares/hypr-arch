import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/services"
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

Item {
    id: root

    function present(value): string {
        const text = String(value ?? "").trim();
        return text.length > 0 ? text : "—";
    }

    function copyText(text) {
        if (!text || text === "—")
            return;
        Quickshell.execDetached(["wl-copy", text]);
    }

    readonly property string distroValue: root.present(
        `${SystemInfo.distroName}${SystemInfo.architecture.length > 0 ? ` ${SystemInfo.architecture}` : ""}`
    )
    readonly property string networkValue: {
        if (!Network.connected)
            return "—";
        const address = Network.ipAddressRaw.length > 0
            ? Network.ipAddressRaw
            : Network.ipAddress;
        if (address.length === 0)
            return "—";
        return Network.interfaceName.length > 0
            ? `${address} (${Network.interfaceName})`
            : address;
    }

    readonly property var rows: [
        {"icon": "person", "label": qsTr("User"), "value": root.present(SystemInfo.username)},
        {"icon": "dns", "label": qsTr("Hostname"), "value": root.present(SystemInfo.hostname)},
        {"icon": "schedule", "label": qsTr("Uptime"), "value": root.present(DateTime.uptimeLong)},
        {"icon": "deployed_code", "label": qsTr("Distro"), "value": root.distroValue},
        {"icon": "settings", "label": qsTr("Kernel"), "value": root.present(SystemInfo.kernelVersion)},
        {"icon": "terminal", "label": qsTr("Terminal"), "value": root.present(SystemInfo.terminalVersion)},
        {"icon": "code", "label": qsTr("Shell"), "value": root.present(SystemInfo.shellVersion)},
        {"icon": "developer_board", "label": qsTr("CPU"), "value": root.present(SystemInfo.cpuInfo)},
        {"icon": "lan", "label": qsTr("Network"), "value": root.networkValue}
    ]

    Flickable {
        id: flickable
        anchors.fill: parent
        contentWidth: width
        contentHeight: systemColumn.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ScrollBar.vertical: ScrollBar {
            policy: ScrollBar.AsNeeded
        }

        ColumnLayout {
            id: systemColumn
            width: flickable.width
            spacing: 2

            Repeater {
                model: root.rows

                delegate: ListValueRow {
                    required property var modelData
                    width: systemColumn.width
                    iconName: modelData.icon
                    label: modelData.label
                    value: modelData.value
                    showCopy: true
                    onCopyRequested: root.copyText(modelData.value)
                }
            }
        }
    }
}
