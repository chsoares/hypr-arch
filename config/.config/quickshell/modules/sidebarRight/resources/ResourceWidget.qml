import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/services"
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

Rectangle {
    id: root
    radius: Appearance.rounding.small
    color: "transparent"

    function formatVram(): string {
        const used = ResourceUsage.vramUsedMB ?? 0;
        const total = ResourceUsage.vramTotalMB ?? 0;
        if (total >= 1024) {
            const usedGb = used / 1024;
            const totalGb = total / 1024;
            const totalText = Number.isInteger(totalGb)
                ? totalGb.toFixed(0)
                : totalGb.toFixed(1);
            return `${usedGb.toFixed(1)} / ${totalText} GB`;
        }
        return `${Math.round(used)} / ${Math.round(total)} MB`;
    }

    property var resourceItems: {
        const items = [
            {
                "name": qsTr("Processor"),
                "icon": "developer_board",
                "value": Math.round(ResourceUsage.cpuUsage * 100),
                "unit": "%"
            },
            {
                "name": qsTr("Memory"),
                "icon": "memory",
                "value": Math.round(ResourceUsage.memoryUsedPercentage * 100),
                "unit": "%"
            },
            {
                "name": qsTr("Storage"),
                "icon": "hard_drive",
                "value": Math.round(ResourceUsage.diskUsedPercentage * 100),
                "unit": "%"
            },
            {
                "name": qsTr("Temperature"),
                "icon": "thermostat",
                "value": Math.round(ResourceUsage.cpuTemperature),
                "unit": "°C"
            }
        ]
        if (ResourceUsage.gpuAvailable) {
            items.push({
                "name": qsTr("GPU"),
                "icon": "speed",
                "value": Math.round(ResourceUsage.gpuUsage * 100),
                "unit": "%"
            });
            items.push({
                "name": qsTr("VRAM"),
                "icon": "memory_alt",
                "value": root.formatVram(),
                "unit": ""
            });
        }
        items.push(
            {
                "name": qsTr("Download"),
                "icon": "arrow_downward",
                "value": (ResourceUsage.netDownloadSpeed ?? 0).toFixed(1),
                "unit": " KB/s"
            },
            {
                "name": qsTr("Upload"),
                "icon": "arrow_upward",
                "value": (ResourceUsage.netUploadSpeed ?? 0).toFixed(1),
                "unit": " KB/s"
            }
        );
        return items;
    }

    StyledListView {
        id: listView
        anchors.fill: parent
        model: root.resourceItems
        spacing: 0

        delegate: ListValueRow {
            required property var modelData
            width: listView.width
            iconName: modelData.icon
            label: modelData.name
            value: modelData.value + modelData.unit
        }
    }
}
