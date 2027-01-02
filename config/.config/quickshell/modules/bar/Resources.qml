import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/services"
import QtQuick
import QtQuick.Layouts
import Quickshell

Item {
    id: root

    property bool borderless: Config.options.bar.borderless
    readonly property bool enabled: Config.options?.bar?.resources?.enable ?? true
    readonly property real downloadCapacityKBps: NetworkSpeed.downloadCapacityKBps > 0
        ? NetworkSpeed.downloadCapacityKBps
        : 80 * 1024
    readonly property real uploadCapacityKBps: NetworkSpeed.uploadCapacityKBps > 0
        ? NetworkSpeed.uploadCapacityKBps
        : 40 * 1024
    readonly property real temperatureFraction: Math.max(0, Math.min(1, (ResourceUsage.cpuTemperature ?? 0) / 100))
    readonly property real downloadFraction: Math.max(0, Math.min(1, (ResourceUsage.netDownloadSpeed ?? 0) / root.downloadCapacityKBps))
    readonly property real uploadFraction: Math.max(0, Math.min(1, (ResourceUsage.netUploadSpeed ?? 0) / root.uploadCapacityKBps))

    function modeFor(resource: string): string {
        const value = Config.options?.bar?.resources?.[resource];
        return (value === "always" || value === "threshold" || value === "off") ? value : "always";
    }

    function isShown(resource: string, fraction: real, thresholdPercent: int): bool {
        const mode = root.modeFor(resource);
        if (mode === "always")
            return true;
        if (mode === "threshold")
            return fraction * 100 >= thresholdPercent;
        return false;
    }

    readonly property bool anyConfigured: root.enabled && (
        ["cpu", "memory", "disk", "temperature", "download", "upload"]
            .some(resource => root.modeFor(resource) !== "off")
        || (ResourceUsage.gpuAvailable && (
            root.modeFor("gpu") !== "off" || root.modeFor("vram") !== "off")))

    visible: root.anyConfigured
    implicitWidth: rowLayout.implicitWidth + rowLayout.anchors.leftMargin + rowLayout.anchors.rightMargin
    implicitHeight: 32

    RowLayout {
        id: rowLayout

        spacing: 4
        anchors.fill: parent
        anchors.leftMargin: 4
        anchors.rightMargin: 4

        Resource {
            iconName: "developer_board"
            percentage: ResourceUsage.cpuUsage
            shown: root.isShown("cpu", ResourceUsage.cpuUsage, Config.options?.bar?.resources?.cpuThreshold ?? 80)
            Layout.leftMargin: shown ? 4 : 0
        }

        Resource {
            iconName: "memory"
            percentage: ResourceUsage.memoryUsedPercentage
            shown: root.isShown("memory", ResourceUsage.memoryUsedPercentage, Config.options?.bar?.resources?.memoryThreshold ?? 80)
            Layout.leftMargin: shown ? 4 : 0
        }

        Resource {
            iconName: "hard_drive"
            percentage: ResourceUsage.diskUsedPercentage ?? 0
            shown: root.isShown("disk", ResourceUsage.diskUsedPercentage ?? 0, Config.options?.bar?.resources?.diskThreshold ?? 80)
            Layout.leftMargin: shown ? 4 : 0
        }

        Resource {
            iconName: "speed"
            percentage: ResourceUsage.gpuUsage ?? 0
            shown: ResourceUsage.gpuAvailable
                && root.isShown("gpu", ResourceUsage.gpuUsage ?? 0, Config.options?.bar?.resources?.gpuThreshold ?? 80)
            Layout.leftMargin: shown ? 4 : 0
        }

        Resource {
            iconName: "memory_alt"
            percentage: ResourceUsage.vramUsedPercentage ?? 0
            shown: ResourceUsage.gpuAvailable
                && root.isShown("vram", ResourceUsage.vramUsedPercentage ?? 0, Config.options?.bar?.resources?.vramThreshold ?? 80)
            Layout.leftMargin: shown ? 4 : 0
        }

        Resource {
            iconName: "thermostat"
            percentage: root.temperatureFraction
            shown: root.isShown("temperature", root.temperatureFraction, Config.options?.bar?.resources?.temperatureThreshold ?? 70)
            Layout.leftMargin: shown ? 4 : 0
        }

        Resource {
            iconName: "arrow_downward"
            percentage: root.downloadFraction
            shown: root.isShown("download", root.downloadFraction, Config.options?.bar?.resources?.downloadThreshold ?? 10)
            Layout.leftMargin: shown ? 4 : 0
        }

        Resource {
            iconName: "arrow_upward"
            percentage: root.uploadFraction
            shown: root.isShown("upload", root.uploadFraction, Config.options?.bar?.resources?.uploadThreshold ?? 10)
            Layout.leftMargin: shown ? 4 : 0
        }
    }
}
