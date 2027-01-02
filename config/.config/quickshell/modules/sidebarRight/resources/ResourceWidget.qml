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

    function formatCapacityUsage(usedMB: real, totalMB: real, fraction: real): string {
        const pct = `${Math.round((fraction ?? (totalMB > 0 ? usedMB / totalMB : 0)) * 100)}%`;
        if (totalMB >= 1024) {
            const usedGB = usedMB / 1024;
            const totalGB = totalMB / 1024;
            const totalText = totalGB >= 100
                    || Math.abs(totalGB - Math.round(totalGB)) < 0.05
                ? totalGB.toFixed(0)
                : totalGB.toFixed(1);
            return `${usedGB.toFixed(1)} / ${totalText} GB (${pct})`;
        }
        return `${Math.round(usedMB)} / ${Math.round(totalMB)} MB (${pct})`;
    }

    property var resourceItems: {
        const memoryUsedMB = (ResourceUsage.memoryUsed ?? 0) / 1024;
        const memoryTotalMB = (ResourceUsage.memoryTotal ?? 0) / 1024;
        const diskUsedMB = (ResourceUsage.diskUsedGB ?? 0) * 1024;
        const diskTotalMB = (ResourceUsage.diskTotalGB ?? 0) * 1024;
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
                "value": root.formatCapacityUsage(memoryUsedMB, memoryTotalMB, ResourceUsage.memoryUsedPercentage),
                "unit": ""
            },
            {
                "name": qsTr("Storage"),
                "icon": "hard_drive",
                "value": root.formatCapacityUsage(diskUsedMB, diskTotalMB, ResourceUsage.diskUsedPercentage),
                "unit": ""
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
                "value": root.formatCapacityUsage(
                    ResourceUsage.vramUsedMB ?? 0,
                    ResourceUsage.vramTotalMB ?? 0,
                    ResourceUsage.vramUsedPercentage),
                "unit": ""
            });
        }
        items.push({
            "name": qsTr("Temperature"),
            "icon": "thermostat",
            "value": Math.round(ResourceUsage.cpuTemperature),
            "unit": "°C"
        });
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
