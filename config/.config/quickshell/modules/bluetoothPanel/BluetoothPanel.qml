import "root:/"
import "root:/services"
import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/modules/sidebar"
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

Scope {
    id: root

    readonly property bool open: GlobalStates.activeRightSidebar === "bluetooth"

    function deviceIcon(iconName: string, deviceName: string): string {
        const icon = String(iconName ?? "").toLowerCase();
        const name = String(deviceName ?? "").toLowerCase();
        if (icon.includes("headphone") || icon.includes("headset") || name.includes("headphone"))
            return "headphones";
        if (icon.includes("audio") || name.includes("speaker") || name.includes("soundbar"))
            return "speaker";
        if (icon.includes("phone") || name.includes("phone"))
            return "smartphone";
        if (icon.includes("computer") || icon.includes("laptop"))
            return "computer";
        if (icon.includes("mouse") || name.includes("mouse"))
            return "mouse";
        if (icon.includes("keyboard") || name.includes("keyboard"))
            return "keyboard";
        if (icon.includes("printer") || name.includes("printer"))
            return "print";
        if (icon.includes("gamepad") || icon.includes("joystick") || name.includes("controller"))
            return "sports_esports";
        return "bluetooth";
    }

    function deviceStatus(device): string {
        if (!device)
            return "";
        let status = device.connected ? qsTr("Connected") : (device.paired ? qsTr("Paired") : qsTr("Available"));
        if (device.batteryAvailable)
            status += ` • ${Math.round(device.battery * 100)}%`;
        return status;
    }

    Connections {
        target: GlobalStates
        function onActiveRightSidebarChanged() {
            if (root.open) {
                if (BluetoothStatus.bluetoothEnabled)
                    BluetoothStatus.startScan();
            } else {
                if (BluetoothStatus.discovering)
                    BluetoothStatus.stopScan();
            }
        }
    }

    Timer {
        interval: 12000
        running: root.open && BluetoothStatus.discovering
        repeat: true
        onTriggered: {
            if (BluetoothStatus.discovering) {
                BluetoothStatus.stopScan();
                BluetoothStatus.startScan();
            }
        }
    }

    SidebarPanel {
        panelId: "bluetooth"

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

                    // Bluetooth status / power
                    SectionCard {
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                MaterialSymbol {
                                    text: BluetoothStatus.bluetoothConnected ? "bluetooth_connected" : BluetoothStatus.bluetoothEnabled ? "bluetooth" : "bluetooth_disabled"
                                    iconSize: 32
                                    color: BluetoothStatus.bluetoothEnabled ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2

                                    StyledText {
                                        font.pixelSize: Appearance.font.pixelSize.large
                                        color: Appearance.colors.colOnLayer1
                                        text: qsTr("Bluetooth")
                                    }
                                    StyledText {
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                        font.pixelSize: Appearance.font.pixelSize.small
                                        color: Appearance.colors.colSubtext
                                        text: {
                                            if (!BluetoothStatus.available)
                                                return qsTr("No Bluetooth adapter found");
                                            if (!BluetoothStatus.bluetoothEnabled)
                                                return qsTr("Bluetooth is off");
                                            if (BluetoothStatus.bluetoothConnected)
                                                return BluetoothStatus.activeDeviceCount > 1
                                                    ? `${BluetoothStatus.bluetoothDeviceName} +${BluetoothStatus.activeDeviceCount - 1}`
                                                    : BluetoothStatus.bluetoothDeviceName;
                                            return BluetoothStatus.discovering ? qsTr("Scanning...") : qsTr("On");
                                        }
                                    }
                                }

                                StyledSwitch {
                                    visible: BluetoothStatus.available
                                    checked: BluetoothStatus.bluetoothEnabled
                                    onClicked: BluetoothStatus.toggle()
                                }
                            }
                        }
                    }

                    // Device list
                    SectionCard {
                        visible: BluetoothStatus.bluetoothEnabled

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                MaterialSymbol {
                                    text: "devices"
                                    iconSize: Appearance.font.pixelSize.larger
                                    color: Appearance.colors.colOnLayer1
                                }
                                StyledText {
                                    Layout.fillWidth: true
                                    font.pixelSize: Appearance.font.pixelSize.large
                                    color: Appearance.colors.colOnLayer1
                                    text: qsTr("Devices")
                                }
                                StyledText {
                                    visible: BluetoothStatus.discovering
                                    font.pixelSize: Appearance.font.pixelSize.small
                                    color: Appearance.colors.colSubtext
                                    text: qsTr("Scanning...")
                                }
                                RippleButton {
                                    Layout.preferredWidth: 28
                                    Layout.preferredHeight: 28
                                    buttonRadius: 14
                                    onClicked: {
                                        if (BluetoothStatus.discovering) {
                                            BluetoothStatus.stopScan();
                                            BluetoothStatus.startScan();
                                        } else {
                                            BluetoothStatus.startScan();
                                        }
                                    }
                                    contentItem: MaterialSymbol {
                                        anchors.centerIn: parent
                                        text: "refresh"
                                        iconSize: Appearance.font.pixelSize.large
                                        color: Appearance.colors.colOnLayer1
                                    }
                                    StyledToolTip {
                                        content: qsTr("Scan for devices")
                                    }
                                }
                            }

                            StyledText {
                                Layout.fillWidth: true
                                visible: BluetoothStatus.devices.length === 0
                                Layout.topMargin: 4
                                Layout.bottomMargin: 4
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.colors.colSubtext
                                text: BluetoothStatus.discovering ? qsTr("Scanning for devices...") : qsTr("No devices found")
                            }

                            Repeater {
                                model: BluetoothStatus.devices

                                DeviceRow {
                                    required property var modelData
                                    device: modelData
                                    Layout.fillWidth: true
                                }
                            }
                        }
                    }

                    StyledText {
                        Layout.fillWidth: true
                        visible: !BluetoothStatus.available
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        Layout.topMargin: 12
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.colors.colSubtext
                        text: qsTr("Bluetooth adapter is unavailable on this machine.")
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

    component DeviceRow: Rectangle {
        id: row
        required property var device

        implicitHeight: rowLayout.implicitHeight + 16
        color: Appearance.colors.colLayer2
        radius: Appearance.rounding.small
        clip: true

        RowLayout {
            id: rowLayout
            anchors.fill: parent
            anchors.margins: 8
            spacing: 8

            MaterialSymbol {
                text: root.deviceIcon(row.device?.icon ?? "", row.device?.name ?? "")
                iconSize: Appearance.font.pixelSize.larger
                color: row.device?.connected ? Appearance.colors.colPrimary : Appearance.colors.colOnLayer2
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: Appearance.colors.colOnLayer2
                    text: row.device?.name?.length > 0 ? row.device.name : (row.device?.address ?? qsTr("Unknown device"))
                }

                StyledText {
                    Layout.fillWidth: true
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: Appearance.colors.colSubtext
                    text: root.deviceStatus(row.device)
                }
            }

            DialogButton {
                buttonText: row.device?.connected ? qsTr("Disconnect") : (row.device?.paired ? qsTr("Connect") : qsTr("Pair"))
                enabled: !!row.device && !row.device.pairing
                onClicked: {
                    if (!row.device)
                        return;
                    if (row.device.connected)
                        row.device.disconnect();
                    else if (row.device.paired)
                        row.device.connect();
                    else
                        row.device.pair();
                }
            }
        }
    }
}
