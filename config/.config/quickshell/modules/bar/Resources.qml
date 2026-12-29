import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/services"
import QtQuick
import QtQuick.Layouts
import Quickshell

Item {
    id: root

    property bool borderless: Config.options.bar.borderless
    readonly property string mode: {
        const value = Config.options?.bar?.resources?.mode;
        return (value === "always" || value === "threshold" || value === "off") ? value : "threshold";
    }
    readonly property int temperatureThreshold: Config.options?.bar?.resources?.temperatureThreshold ?? 70
    readonly property real networkThreshold: Config.options?.bar?.resources?.networkThreshold ?? 0.10
    readonly property real downloadCapacityKBps: NetworkSpeed.downloadCapacityKBps > 0
        ? NetworkSpeed.downloadCapacityKBps
        : 80 * 1024
    readonly property real uploadCapacityKBps: NetworkSpeed.uploadCapacityKBps > 0
        ? NetworkSpeed.uploadCapacityKBps
        : 40 * 1024
    readonly property real temperatureFraction: Math.max(0, Math.min(1, (ResourceUsage.cpuTemperature ?? 0) / 100))
    readonly property real downloadFraction: Math.max(0, Math.min(1, (ResourceUsage.netDownloadSpeed ?? 0) / root.downloadCapacityKBps))
    readonly property real uploadFraction: Math.max(0, Math.min(1, (ResourceUsage.netUploadSpeed ?? 0) / root.uploadCapacityKBps))

    visible: root.mode !== "off"
    implicitWidth: rowLayout.implicitWidth + rowLayout.anchors.leftMargin + rowLayout.anchors.rightMargin
    implicitHeight: 32

    RowLayout {
        id: rowLayout

        spacing: 4
        anchors.fill: parent
        anchors.leftMargin: 4
        anchors.rightMargin: 4

        // CPU: visible in threshold and always modes
        Resource {
            iconName: "developer_board"
            percentage: ResourceUsage.cpuUsage
            shown: root.mode !== "off"
            Layout.leftMargin: shown ? 4 : 0
        }

        // RAM: visible in threshold and always modes
        Resource {
            iconName: "memory"
            percentage: ResourceUsage.memoryUsedPercentage
            shown: root.mode !== "off"
            Layout.leftMargin: 4
        }

        // Disk: visible in threshold and always modes
        Resource {
            iconName: "hard_drive"
            percentage: ResourceUsage.diskUsedPercentage ?? 0
            shown: root.mode !== "off"
            Layout.leftMargin: shown ? 4 : 0
        }

        // Temperature
        Resource {
            iconName: "thermostat"
            percentage: root.temperatureFraction
            shown: root.mode === "always"
                || (root.mode === "threshold" && root.temperatureFraction >= root.temperatureThreshold / 100)
            Layout.leftMargin: shown ? 4 : 0
        }

        // Download speed relative to the measured periodic baseline
        Resource {
            iconName: "arrow_downward"
            percentage: root.downloadFraction
            shown: root.mode === "always"
                || (root.mode === "threshold" && root.downloadFraction >= root.networkThreshold)
            Layout.leftMargin: shown ? 4 : 0
        }

        // Upload speed relative to the measured periodic baseline
        Resource {
            iconName: "arrow_upward"
            percentage: root.uploadFraction
            shown: root.mode === "always"
                || (root.mode === "threshold" && root.uploadFraction >= root.networkThreshold)
            Layout.leftMargin: shown ? 4 : 0
        }
    }
}
