import "root:/"
import "root:/services"
import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/modules/sidebar"
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

Scope {
    id: root

    readonly property bool open: GlobalStates.activeRightSidebar === "battery"
    property bool hasPowerProfiles: false
    property string currentProfile: ""
    property string kernelVersion: ""

    function formatDuration(seconds: real): string {
        if (!isFinite(seconds) || seconds <= 0)
            return "";
        const hours = Math.floor(seconds / 3600);
        const minutes = Math.floor((seconds % 3600) / 60);
        if (hours > 0)
            return minutes > 0 ? `${hours}h ${minutes}m` : `${hours}h`;
        return `${minutes}m`;
    }

    function refreshPowerProfile() {
        powerProfileGet.running = false;
        powerProfileGet.running = true;
    }

    function setPowerProfile(profile: string) {
        powerProfileSet.command = ["powerprofilesctl", "set", profile];
        powerProfileSet.running = false;
        powerProfileSet.running = true;
    }

    Process {
        id: powerProfileGet
        running: true
        command: ["bash", "-c", "command -v powerprofilesctl >/dev/null 2>&1 || exit 1; powerprofilesctl get"]
        stdout: StdioCollector { id: powerProfileGetStdout }
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                root.hasPowerProfiles = true;
                root.currentProfile = powerProfileGetStdout.text.trim();
            } else {
                root.hasPowerProfiles = false;
            }
        }
    }

    Process {
        id: powerProfileSet
        onExited: (exitCode, exitStatus) => {
            root.refreshPowerProfile();
        }
    }

    Process {
        id: kernelProc
        running: true
        command: ["uname", "-r"]
        stdout: StdioCollector { id: kernelStdout }
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0)
                root.kernelVersion = kernelStdout.text.trim();
        }
    }

    SidebarPanel {
        panelId: "battery"

        Item {
            anchors.fill: parent

            Flickable {
                id: flickable
                anchors.fill: parent
                contentWidth: width
                contentHeight: contentColumn.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: contentColumn
                    width: flickable.width
                    spacing: 12

                    // Battery overview
                    SectionCard {
                        visible: Battery.available

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 14

                                CircularProgress {
                                    Layout.alignment: Qt.AlignVCenter
                                    size: 84
                                    lineWidth: 6
                                    value: Battery.percentage
                                    primaryColor: Appearance.colors.colPrimary
                                    secondaryColor: Appearance.colors.colSecondaryContainer
                                    fill: false

                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        fill: 1
                                        text: Battery.isCharging ? "battery_charging_full" : (Battery.percentage <= 0.15 ? "battery_alert" : "battery_full")
                                        iconSize: 34
                                        color: Appearance.colors.colOnLayer1
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 4

                                    StyledText {
                                        font.pixelSize: Appearance.font.pixelSize.huge
                                        color: Appearance.colors.colOnLayer1
                                        text: `${Math.round(Battery.percentage * 100)}%`
                                    }
                                    StyledText {
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                        font.pixelSize: Appearance.font.pixelSize.normal
                                        color: Appearance.colors.colSubtext
                                        text: {
                                            if (Battery.isCharging)
                                                return Battery.timeToFull > 0 ? `${qsTr("Charging")} • ${root.formatDuration(Battery.timeToFull)}` : qsTr("Charging");
                                            if (Battery.chargeState == UPowerDeviceState.FullyCharged)
                                                return qsTr("Fully charged");
                                            if (Battery.isPluggedIn)
                                                return qsTr("Plugged in");
                                            if (Battery.timeToEmpty > 0)
                                                return `${qsTr("Discharging")} • ${root.formatDuration(Battery.timeToEmpty)}`;
                                            return qsTr("Discharging");
                                        }
                                    }
                                    StyledText {
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                        visible: Battery.model.length > 0
                                        font.pixelSize: Appearance.font.pixelSize.small
                                        color: Appearance.colors.colSubtext
                                        text: Battery.model
                                    }
                                }
                            }

                            StyledText {
                                Layout.fillWidth: true
                                visible: Battery.mock
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.colors.colSubtext
                                text: qsTr("Using mock battery data from battery.mock in config.json")
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 1
                                color: Appearance.colors.colOutlineVariant
                                visible: Battery.healthSupported
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                visible: Battery.healthSupported
                                spacing: 8
                                StyledText {
                                    text: qsTr("Battery health")
                                    font.pixelSize: Appearance.font.pixelSize.small
                                    color: Appearance.colors.colSubtext
                                    Layout.fillWidth: true
                                }
                                StyledText {
                                    text: `${Math.round(Battery.healthPercentage * 100)}%`
                                    font.pixelSize: Appearance.font.pixelSize.small
                                    color: Appearance.colors.colOnLayer1
                                }
                            }
                        }
                    }

                    // Battery unavailable
                    SectionCard {
                        visible: !Battery.available
                        StyledText {
                            Layout.fillWidth: true
                            Layout.topMargin: 8
                            Layout.bottomMargin: 8
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.Wrap
                            font.pixelSize: Appearance.font.pixelSize.small
                            color: Appearance.colors.colSubtext
                            text: qsTr("No battery detected. Enable battery.mock in config.json to test this panel.")
                        }
                    }

                    // Power profile
                    SectionCard {
                        visible: root.hasPowerProfiles
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                MaterialSymbol {
                                    text: "bolt"
                                    iconSize: Appearance.font.pixelSize.larger
                                    color: Appearance.colors.colOnLayer1
                                }
                                StyledText {
                                    Layout.fillWidth: true
                                    font.pixelSize: Appearance.font.pixelSize.large
                                    color: Appearance.colors.colOnLayer1
                                    text: qsTr("Power profile")
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Repeater {
                                    model: [
                                        {"id": "power-saver", "label": qsTr("Power saver"), "icon": "eco"},
                                        {"id": "balanced", "label": qsTr("Balanced"), "icon": "balance"},
                                        {"id": "performance", "label": qsTr("Performance"), "icon": "speed"}
                                    ]

                                    delegate: PillButton {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        iconName: modelData.icon
                                        label: modelData.label
                                        active: root.currentProfile === modelData.id
                                        onClicked: root.setPowerProfile(modelData.id)
                                    }
                                }
                            }
                        }
                    }

                    // System info
                    SectionCard {
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                MaterialSymbol {
                                    text: "computer"
                                    iconSize: Appearance.font.pixelSize.larger
                                    color: Appearance.colors.colOnLayer1
                                }
                                StyledText {
                                    font.pixelSize: Appearance.font.pixelSize.large
                                    color: Appearance.colors.colOnLayer1
                                    text: qsTr("System")
                                }
                            }

                            InfoRow { label: qsTr("Distribution"); value: SystemInfo.distroName }
                            InfoRow { label: qsTr("User"); value: SystemInfo.username }
                            InfoRow { label: qsTr("Kernel"); value: root.kernelVersion.length > 0 ? root.kernelVersion : "—" }
                            InfoRow { label: qsTr("Uptime"); value: DateTime.uptime }
                        }
                    }
                }
            }
        }
    }

    component SectionCard: Rectangle {
        id: card
        Layout.fillWidth: true
        implicitHeight: cardColumn.implicitHeight + 24
        color: Appearance.colors.colLayer1
        radius: Appearance.rounding.normal
        clip: true
        default property alias content: cardColumn.data

        ColumnLayout {
            id: cardColumn
            anchors.fill: parent
            anchors.margins: 12
            spacing: 8
        }
    }

    component InfoRow: RowLayout {
        id: row
        property string label: ""
        property string value: ""
        Layout.fillWidth: true
        spacing: 8
        StyledText {
            text: row.label
            font.pixelSize: Appearance.font.pixelSize.small
            color: Appearance.colors.colSubtext
            Layout.preferredWidth: 110
        }
        StyledText {
            Layout.fillWidth: true
            elide: Text.ElideRight
            font.pixelSize: Appearance.font.pixelSize.small
            color: Appearance.colors.colOnLayer1
            text: row.value
        }
    }

    component PillButton: RippleButton {
        id: button
        property string iconName: ""
        property string label: ""
        property bool active: false
        implicitHeight: 34
        implicitWidth: row.implicitWidth + 20
        buttonRadius: Appearance.rounding.full
        colBackground: active ? Appearance.colors.colSecondaryContainer : Appearance.colors.colLayer2
        colBackgroundHover: active ? Appearance.colors.colSecondaryContainerHover : Appearance.colors.colLayer2Hover
        colRipple: active ? Appearance.colors.colSecondaryContainerActive : Appearance.colors.colLayer2Active
        contentItem: RowLayout {
            id: row
            spacing: 5
            MaterialSymbol {
                text: button.iconName
                iconSize: Appearance.font.pixelSize.normal
                color: button.active ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer2
            }
            StyledText {
                text: button.label
                font.pixelSize: Appearance.font.pixelSize.small
                color: button.active ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer2
            }
        }
    }
}
