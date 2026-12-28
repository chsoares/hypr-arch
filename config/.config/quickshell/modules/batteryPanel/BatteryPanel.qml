import "root:/"
import "root:/services"
import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/modules/common/functions/color_utils.js" as ColorUtils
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
    property bool infoCollapsed: false
    property bool profileCollapsed: false
    property bool systemCollapsed: false

    function formatDuration(seconds: real): string {
        if (!isFinite(seconds) || seconds <= 0)
            return "";
        const hours = Math.floor(seconds / 3600);
        const minutes = Math.floor((seconds % 3600) / 60);
        if (hours > 0)
            return minutes > 0 ? `${hours}h ${minutes}m` : `${hours}h`;
        return `${minutes}m`;
    }

    function batteryIcon(): string {
        if (Battery.isCharging)
            return "battery_charging_full";
        const p = Battery.percentage;
        if (p <= 0.15) return "battery_alert";
        if (p >= 0.95) return "battery_full";
        if (p >= 0.8) return "battery_6_bar";
        if (p >= 0.65) return "battery_5_bar";
        if (p >= 0.5) return "battery_4_bar";
        if (p >= 0.35) return "battery_3_bar";
        if (p >= 0.2) return "battery_2_bar";
        return "battery_1_bar";
    }

    function heroSubtitle(): string {
        if (!Battery.available)
            return qsTr("No battery detected");
        if (Battery.isCharging) {
            if (Battery.timeToFull > 0)
                return `${qsTr("Charging")} • ${root.formatDuration(Battery.timeToFull)} ${qsTr("to full")}`;
            return qsTr("Charging");
        }
        if (Battery.chargeState == UPowerDeviceState.FullyCharged)
            return qsTr("Fully charged");
        if (Battery.isPluggedIn)
            return qsTr("Plugged in");
        if (Battery.timeToEmpty > 0)
            return `${qsTr("Discharging")} • ${root.formatDuration(Battery.timeToEmpty)} ${qsTr("left")}`;
        return qsTr("Discharging");
    }

    function profileLabel(profile: string): string {
        if (profile === "power-saver") return qsTr("Power saver");
        if (profile === "balanced") return qsTr("Balanced");
        if (profile === "performance") return qsTr("Performance");
        return profile.length > 0 ? profile.charAt(0).toUpperCase() + profile.slice(1) : "—";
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

    Connections {
        target: GlobalStates
        function onActiveRightSidebarChanged() {
            if (root.open)
                root.refreshPowerProfile();
        }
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

                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                }

                ColumnLayout {
                    id: contentColumn
                    width: flickable.width
                    spacing: 12

                    // Hero
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                        Layout.topMargin: 2
                        spacing: 12

                        Rectangle {
                            Layout.preferredWidth: 48
                            Layout.preferredHeight: 48
                            radius: Appearance.rounding.full
                            color: Appearance.colors.colSecondaryContainer

                            MaterialSymbol {
                                anchors.centerIn: parent
                                text: root.batteryIcon()
                                iconSize: 28
                                color: Appearance.m3colors.m3onSecondaryContainer
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            StyledText {
                                text: qsTr("Battery")
                                font.family: Appearance.font.family.title
                                font.pixelSize: Appearance.font.pixelSize.huge
                                color: Appearance.colors.colOnLayer0
                            }

                            StyledText {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: root.heroSubtitle()
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.colors.colSubtext
                            }
                        }

                        StyledText {
                            visible: Battery.available
                            Layout.alignment: Qt.AlignVCenter
                            text: `${Math.round(Battery.percentage * 100)}%`
                            font.family: Appearance.font.family.title
                            font.pixelSize: Appearance.font.pixelSize.huge
                            color: (Battery.isLowAndNotCharging && Battery.available)
                                ? Appearance.m3colors.m3error
                                : Appearance.colors.colOnLayer0
                        }
                    }

                    // Battery overview
                    PanelCard {
                        visible: Battery.available

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 8
                                radius: height / 2
                                color: ColorUtils.transparentize(Appearance.colors.colSecondaryContainer, 0.7)

                                Rectangle {
                                    height: parent.height
                                    width: Math.max(height, parent.width * Math.max(0, Math.min(1, Battery.percentage)))
                                    radius: height / 2
                                    color: Appearance.colors.colPrimary

                                    Behavior on width {
                                        NumberAnimation { duration: 320; easing.type: Easing.OutCubic }
                                    }

                                    SequentialAnimation on opacity {
                                        running: Battery.isCharging && root.open
                                        loops: Animation.Infinite
                                        alwaysRunToEnd: true
                                        NumberAnimation { from: 1.0; to: 0.55; duration: 950; easing.type: Easing.InOutSine }
                                        NumberAnimation { from: 0.55; to: 1.0; duration: 950; easing.type: Easing.InOutSine }
                                    }
                                }
                            }

                            GridLayout {
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: 12
                                rowSpacing: 10

                                StatPair {
                                    label: Battery.isCharging ? qsTr("Time to full") : qsTr("Time left")
                                    value: Battery.isCharging
                                        ? (Battery.timeToFull > 0 ? root.formatDuration(Battery.timeToFull) : "—")
                                        : (Battery.timeToEmpty > 0 ? root.formatDuration(Battery.timeToEmpty) : "—")
                                }
                                StatPair {
                                    label: qsTr("Charge rate")
                                    value: Battery.chargeRate > 0 ? `${Battery.chargeRate.toFixed(1)} W` : "—"
                                }
                                StatPair {
                                    visible: Battery.healthSupported
                                    label: qsTr("Battery health")
                                    value: `${Math.round(Battery.healthPercentage * 100)}%`
                                }
                                StatPair {
                                    visible: Battery.energyCapacity > 0
                                    label: qsTr("Energy")
                                    value: Battery.energyCapacity > 0
                                        ? `${Battery.energy.toFixed(1)} / ${Battery.energyCapacity.toFixed(1)} Wh`
                                        : "—"
                                }
                                StatPair {
                                    visible: Battery.model.length > 0
                                    Layout.columnSpan: 2
                                    label: qsTr("Model")
                                    value: Battery.model
                                }
                                StatPair {
                                    visible: root.currentProfile.length > 0
                                    Layout.columnSpan: 2
                                    label: qsTr("Power profile")
                                    value: root.profileLabel(root.currentProfile)
                                }
                            }

                            StyledText {
                                Layout.fillWidth: true
                                visible: Battery.mock
                                wrapMode: Text.Wrap
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.colors.colSubtext
                                text: qsTr("Using mock battery data from battery.mock in config.json")
                            }
                        }
                    }

                    // Battery unavailable
                    PanelCard {
                        visible: !Battery.available

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Layout.topMargin: 4
                            Layout.bottomMargin: 4

                            MaterialSymbol {
                                Layout.alignment: Qt.AlignHCenter
                                text: "battery_unknown"
                                iconSize: 40
                                color: Appearance.colors.colSubtext
                            }
                            StyledText {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.Wrap
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.colors.colSubtext
                                text: qsTr("No battery detected. Enable battery.mock in config.json to test this panel.")
                            }
                        }
                    }

                    // Power profile
                    CollapsibleSectionCard {
                        visible: root.hasPowerProfiles
                        title: qsTr("Power profile")
                        iconName: "bolt"
                        collapsed: root.profileCollapsed
                        contentSpacing: 8
                        onToggleRequested: root.profileCollapsed = !root.profileCollapsed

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

                    // System info
                    CollapsibleSectionCard {
                        title: qsTr("System")
                        iconName: "computer"
                        collapsed: root.systemCollapsed
                        contentSpacing: 6
                        onToggleRequested: root.systemCollapsed = !root.systemCollapsed

                        InfoRow { label: qsTr("Distribution"); value: SystemInfo.distroName }
                        InfoRow { label: qsTr("Hostname"); value: SystemInfo.hostname }
                        InfoRow { label: qsTr("User"); value: SystemInfo.username }
                        InfoRow { label: qsTr("Kernel"); value: root.kernelVersion.length > 0 ? root.kernelVersion : "—" }
                        InfoRow { label: qsTr("Uptime"); value: DateTime.uptime }
                    }
                }
            }
        }
    }

    component StatPair: ColumnLayout {
        id: pair
        property string label: ""
        property string value: ""

        Layout.fillWidth: true
        spacing: 2

        StyledText {
            Layout.fillWidth: true
            text: pair.label
            font.pixelSize: Appearance.font.pixelSize.small
            color: Appearance.colors.colSubtext
        }
        StyledText {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: pair.value
            font.pixelSize: Appearance.font.pixelSize.normal
            color: Appearance.colors.colOnLayer2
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
            color: Appearance.colors.colOnLayer2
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
        opacity: enabled ? 1 : 0.55
        colBackground: active ? Appearance.colors.colSecondaryContainer : Appearance.colors.colLayer1
        colBackgroundHover: active ? Appearance.colors.colSecondaryContainerHover : Appearance.colors.colLayer1Hover
        colRipple: active ? Appearance.colors.colSecondaryContainerActive : Appearance.colors.colLayer1Active

        contentItem: RowLayout {
            id: row
            spacing: 5
            MaterialSymbol {
                visible: button.iconName.length > 0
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
