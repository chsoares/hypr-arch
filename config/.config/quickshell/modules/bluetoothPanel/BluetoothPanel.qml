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
    property bool pairedCollapsed: false
    property bool availableCollapsed: false
    property var pendingActions: ({})

    function deviceIcon(iconName: string, deviceName: string): string {
        const icon = String(iconName ?? "").toLowerCase();
        const name = String(deviceName ?? "").toLowerCase();
        if (icon.includes("headphone") || icon.includes("headset") || name.includes("headphone") || name.includes("headset") || name.includes("airpods"))
            return "headphones";
        if (icon.includes("speaker") || name.includes("speaker") || name.includes("soundbar") || name.includes("flip"))
            return "speaker";
        if (icon.includes("phone") || name.includes("phone") || name.includes("pixel"))
            return "smartphone";
        if (icon.includes("mouse") || name.includes("mouse"))
            return "mouse";
        if (icon.includes("keyboard") || name.includes("keyboard") || name.includes("keychron"))
            return "keyboard";
        if (icon.includes("gamepad") || icon.includes("joystick") || icon.includes("gaming") || name.includes("controller") || name.includes("xbox"))
            return "sports_esports";
        if (icon.includes("computer") || icon.includes("laptop") || name.includes("laptop"))
            return "computer";
        if (icon.includes("printer") || name.includes("printer"))
            return "print";
        if (icon.includes("watch") || name.includes("watch"))
            return "watch";
        if (icon.includes("audio"))
            return "speaker";
        return "bluetooth";
    }

    function deviceLabel(device): string {
        if (!device)
            return qsTr("Unknown device");
        return device.name || device.deviceName || device.address || qsTr("Unknown device");
    }

    function isPaired(device): bool {
        return !!(device && (device.paired || device.bonded || device.trusted));
    }

    function deviceTypeLabel(device): string {
        const symbol = root.deviceIcon(device?.icon ?? "", root.deviceLabel(device));
        if (symbol === "headphones") return qsTr("Headphones");
        if (symbol === "speaker") return qsTr("Speaker");
        if (symbol === "smartphone") return qsTr("Phone");
        if (symbol === "mouse") return qsTr("Mouse");
        if (symbol === "keyboard") return qsTr("Keyboard");
        if (symbol === "sports_esports") return qsTr("Controller");
        if (symbol === "computer") return qsTr("Computer");
        if (symbol === "print") return qsTr("Printer");
        if (symbol === "watch") return qsTr("Watch");
        return qsTr("Bluetooth device");
    }

    function connectedSubtitle(device): string {
        if (!device)
            return "";
        const pending = root.pendingFor(device);
        if (pending.length > 0)
            return root.deviceStatus(device);
        let text = root.deviceTypeLabel(device);
        if (device.batteryAvailable)
            text += ` • ${Math.round(device.battery * 100)}%`;
        return text;
    }

    function pendingFor(device): string {
        if (!device)
            return "";
        const servicePending = String(device.pending ?? "");
        if (servicePending.length > 0)
            return servicePending;
        return root.pendingActions[device.address ?? ""] ?? "";
    }

    function setPending(device, action: string) {
        if (!device || !device.address)
            return;
        const next = Object.assign({}, root.pendingActions);
        if (action.length > 0)
            next[device.address] = action;
        else
            delete next[device.address];
        root.pendingActions = next;
        pendingTimer.restart();
    }

    function clearAllPending() {
        root.pendingActions = ({});
    }

    function deviceStatus(device): string {
        if (!device)
            return "";
        const pending = root.pendingFor(device);
        if (pending === "pair" || device.pairing)
            return qsTr("Pairing...");
        if (pending === "connect")
            return qsTr("Connecting...");
        if (pending === "disconnect")
            return qsTr("Disconnecting...");
        if (pending === "forget")
            return qsTr("Forgetting...");
        const battery = device.batteryAvailable ? ` • ${Math.round(device.battery * 100)}%` : "";
        if (device.connected)
            return `${qsTr("Connected")}${battery}`;
        if (root.isPaired(device))
            return `${qsTr("Paired")}${battery}`;
        return qsTr("Available");
    }

    function isPairing(device): bool {
        return root.pendingFor(device) === "pair" || !!(device && device.pairing);
    }

    function actionLabel(device): string {
        if (!device)
            return "";
        if (root.isPairing(device))
            return qsTr("Cancel");
        const pending = root.pendingFor(device);
        if (pending === "connect") return qsTr("Connecting...");
        if (pending === "disconnect") return qsTr("Disconnecting...");
        if (pending === "forget") return qsTr("Forgetting...");
        if (device.connected) return qsTr("Disconnect");
        if (root.isPaired(device)) return qsTr("Connect");
        return qsTr("Pair");
    }

    function runAction(device, action: string) {
        if (!device || root.pendingFor(device).length > 0)
            return;
        if (!BluetoothStatus.mock)
            root.setPending(device, action);
        if (action === "connect")
            BluetoothStatus.connectDevice(device);
        else if (action === "disconnect")
            BluetoothStatus.disconnectDevice(device);
        else if (action === "pair")
            BluetoothStatus.pairDevice(device);
        else if (action === "forget")
            BluetoothStatus.forgetDevice(device);
    }

    function cancelPair(device) {
        root.setPending(device, "");
        BluetoothStatus.cancelPair(device);
    }

    function heroSubtitle(): string {
        if (!BluetoothStatus.available)
            return qsTr("No adapter found");
        if (!BluetoothStatus.bluetoothEnabled)
            return qsTr("Bluetooth is off");
        if (BluetoothStatus.activeDeviceCount > 0)
            return qsTr("Connected");
        if (BluetoothStatus.discovering)
            return qsTr("Scanning...");
        return qsTr("Ready to pair");
    }

    Connections {
        target: GlobalStates
        function onActiveRightSidebarChanged() {
            if (root.open) {
                root.clearAllPending();
                if (BluetoothStatus.bluetoothEnabled)
                    BluetoothStatus.startScan();
            } else {
                if (BluetoothStatus.discovering)
                    BluetoothStatus.stopScan();
            }
        }
    }

    Timer {
        id: pendingTimer
        interval: 6000
        repeat: false
        onTriggered: root.clearAllPending()
    }

    Timer {
        interval: 12000
        running: root.open && BluetoothStatus.discovering
        repeat: true
        onTriggered: {
            if (!BluetoothStatus.discovering) {
                BluetoothStatus.startScan();
            } else if (!BluetoothStatus.mock) {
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
                                text: {
                                    if (!BluetoothStatus.available || !BluetoothStatus.bluetoothEnabled)
                                        return "bluetooth_disabled";
                                    if (BluetoothStatus.bluetoothConnected)
                                        return "bluetooth_connected";
                                    if (BluetoothStatus.discovering)
                                        return "bluetooth_searching";
                                    return "bluetooth";
                                }
                                iconSize: 28
                                color: Appearance.m3colors.m3onSecondaryContainer
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            StyledText {
                                text: qsTr("Bluetooth")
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

                        RowLayout {
                            visible: BluetoothStatus.available
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 6

                            RippleButton {
                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: 34
                                implicitHeight: 34
                                buttonRadius: Appearance.rounding.full
                                enabled: BluetoothStatus.bluetoothEnabled
                                opacity: enabled ? 1 : 0.45
                                onClicked: {
                                    BluetoothStatus.stopScan();
                                    BluetoothStatus.startScan();
                                }

                                contentItem: MaterialSymbol {
                                    anchors.centerIn: parent
                                    text: "refresh"
                                    iconSize: Appearance.font.pixelSize.larger
                                    color: Appearance.colors.colOnLayer0
                                }

                                StyledToolTip {
                                    content: qsTr("Scan for devices")
                                }
                            }

                            Item {
                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: bluetoothSwitch.implicitWidth
                                implicitHeight: bluetoothSwitch.implicitHeight

                                HoverHandler {
                                    id: bluetoothHover
                                }

                                StyledSwitch {
                                    id: bluetoothSwitch
                                    anchors.centerIn: parent
                                    checked: BluetoothStatus.bluetoothEnabled
                                    onClicked: BluetoothStatus.toggle()
                                }

                                StyledToolTip {
                                    content: BluetoothStatus.bluetoothEnabled
                                        ? qsTr("Turn Bluetooth off")
                                        : qsTr("Turn Bluetooth on")
                                    extraVisibleCondition: bluetoothHover.hovered
                                }
                            }
                        }
                    }

                    StyledText {
                        Layout.fillWidth: true
                        visible: BluetoothStatus.mock
                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                        wrapMode: Text.Wrap
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.colors.colSubtext
                        text: qsTr("Using mock Bluetooth data from bluetooth.mock in config.json")
                    }

                    // Principal connected device info
                    PanelCard {
                        visible: BluetoothStatus.bluetoothEnabled
                        fillColor: Appearance.colors.colLayer1

                        ColumnLayout {
                            Layout.fillWidth: true
                            visible: BluetoothStatus.connectedDevices.length === 0
                            spacing: 0

                            StyledText {
                                Layout.fillWidth: true
                                text: qsTr("No device connected")
                                font.pixelSize: Appearance.font.pixelSize.larger
                                color: Appearance.colors.colOnLayer1
                            }

                            StyledText {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: qsTr("Connect a paired device or scan for nearby devices")
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.colors.colSubtext
                            }
                        }

                        Repeater {
                            model: BluetoothStatus.connectedDevices

                            ConnectedDevice {
                                required property var modelData
                                device: modelData
                                Layout.fillWidth: true
                            }
                        }
                    }

                    // Paired devices
                    CollapsibleSectionCard {
                        visible: BluetoothStatus.bluetoothEnabled && BluetoothStatus.pairedDevices.length > 0
                        title: `${qsTr("Paired")} (${BluetoothStatus.pairedDevices.length})`
                        iconName: "devices"
                        collapsed: root.pairedCollapsed
                        contentSpacing: 2
                        onToggleRequested: root.pairedCollapsed = !root.pairedCollapsed

                        Repeater {
                            model: BluetoothStatus.pairedDevices

                            DeviceRow {
                                required property var modelData
                                device: modelData
                                Layout.fillWidth: true
                            }
                        }
                    }

                    // Available / discovered devices
                    CollapsibleSectionCard {
                        visible: BluetoothStatus.bluetoothEnabled
                        title: BluetoothStatus.discoveredDevices.length > 0
                            ? `${qsTr("Available")} (${BluetoothStatus.discoveredDevices.length})`
                            : qsTr("Available devices")
                        iconName: "bluetooth_searching"
                        collapsed: root.availableCollapsed
                        contentSpacing: 2
                        onToggleRequested: root.availableCollapsed = !root.availableCollapsed

                        StyledText {
                            Layout.fillWidth: true
                            visible: BluetoothStatus.discovering || BluetoothStatus.discoveredDevices.length === 0
                            Layout.topMargin: 2
                            Layout.bottomMargin: 2
                            font.pixelSize: Appearance.font.pixelSize.small
                            color: Appearance.colors.colSubtext
                            text: BluetoothStatus.discovering ? qsTr("Scanning...") : qsTr("No devices found.")
                        }

                        Repeater {
                            model: BluetoothStatus.discoveredDevices

                            DeviceRow {
                                required property var modelData
                                device: modelData
                                Layout.fillWidth: true
                            }
                        }
                    }

                    // Empty states
                    PanelCard {
                        visible: !BluetoothStatus.bluetoothEnabled && BluetoothStatus.available
                        fillColor: Appearance.colors.colLayer1

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Layout.topMargin: 4
                            Layout.bottomMargin: 4

                            MaterialSymbol {
                                Layout.alignment: Qt.AlignHCenter
                                text: "bluetooth_disabled"
                                iconSize: 40
                                color: Appearance.colors.colSubtext
                            }
                            StyledText {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.Wrap
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.colors.colSubtext
                                text: qsTr("Bluetooth is off. Turn it on to scan for devices.")
                            }
                        }
                    }

                    PanelCard {
                        visible: !BluetoothStatus.available
                        fillColor: Appearance.colors.colLayer1

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Layout.topMargin: 4
                            Layout.bottomMargin: 4

                            MaterialSymbol {
                                Layout.alignment: Qt.AlignHCenter
                                text: "bluetooth_disabled"
                                iconSize: 40
                                color: Appearance.colors.colSubtext
                            }
                            StyledText {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.Wrap
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.colors.colSubtext
                                text: qsTr("No Bluetooth adapter found. Enable bluetooth.mock in config.json to test this panel.")
                            }
                        }
                    }
                }
            }
        }
    }

    component ConnectedDevice: RowLayout {
        id: row
        required property var device
        readonly property string pending: root.pendingFor(device)
        readonly property bool busy: pending.length > 0 || !!device?.pairing
        readonly property bool hovered: rowHover.hovered

        Layout.fillWidth: true
        spacing: 8

        HoverHandler {
            id: rowHover
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            StyledText {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: root.deviceLabel(row.device)
                font.pixelSize: Appearance.font.pixelSize.larger
                color: Appearance.colors.colOnLayer1
            }

            StyledText {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: root.connectedSubtitle(row.device)
                font.pixelSize: Appearance.font.pixelSize.small
                color: Appearance.colors.colSubtext
            }
        }

        RippleButton {
            Layout.alignment: Qt.AlignVCenter
            visible: row.hovered && !row.busy
            implicitWidth: 28
            implicitHeight: 28
            buttonRadius: Appearance.rounding.full
            onClicked: root.runAction(row.device, "forget")

            contentItem: MaterialSymbol {
                anchors.centerIn: parent
                text: "delete_outline"
                iconSize: Appearance.font.pixelSize.normal
                color: Appearance.colors.colSubtext
            }
        }

        RippleButton {
            id: connectedActionButton
            Layout.alignment: Qt.AlignVCenter
            implicitHeight: 30
            implicitWidth: connectedActionText.implicitWidth + 20
            buttonRadius: Appearance.rounding.full
            enabled: !row.busy || row.pairing
            opacity: enabled ? 1 : 0.6
            colBackground: "transparent"
            colBackgroundHover: Appearance.colors.colLayer1Hover
            colRipple: Appearance.colors.colLayer1Active
            onClicked: {
                if (row.pairing)
                    root.cancelPair(row.device);
                else if (row.device?.connected)
                    root.runAction(row.device, "disconnect");
                else if (root.isPaired(row.device))
                    root.runAction(row.device, "connect");
                else
                    root.runAction(row.device, "pair");
            }

            contentItem: StyledText {
                id: connectedActionText
                text: root.actionLabel(row.device)
                font.pixelSize: Appearance.font.pixelSize.small
                color: Appearance.colors.colPrimary
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        }
    }

    component DeviceRow: Rectangle {
        id: row

        required property var device
        readonly property bool connected: !!device?.connected
        readonly property bool paired: root.isPaired(device)
        readonly property bool pairing: root.isPairing(device)
        readonly property string pending: root.pendingFor(device)
        readonly property bool busy: pending.length > 0 || !!device?.pairing
        readonly property bool hovered: rowHover.hovered
        readonly property bool canForget: (connected || paired) && !busy

        implicitHeight: rowContent.implicitHeight + 14
        color: connected ? Appearance.colors.colSecondaryContainer
            : (hovered ? Appearance.colors.colLayer2Hover : "transparent")
        radius: Appearance.rounding.small
        clip: true

        Behavior on color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }

        HoverHandler {
            id: rowHover
        }

        RowLayout {
            id: rowContent
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 8

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                text: root.deviceIcon(row.device?.icon ?? "", root.deviceLabel(row.device))
                iconSize: Appearance.font.pixelSize.larger
                color: row.connected ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer2
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: row.connected ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer2
                    text: root.deviceLabel(row.device)
                }

                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: row.connected ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colSubtext
                    text: root.deviceStatus(row.device)
                }
            }

            RippleButton {
                Layout.alignment: Qt.AlignVCenter
                visible: row.canForget && row.hovered
                implicitWidth: 28
                implicitHeight: 28
                buttonRadius: Appearance.rounding.full
                onClicked: root.runAction(row.device, "forget")

                contentItem: MaterialSymbol {
                    anchors.centerIn: parent
                    text: "delete_outline"
                    iconSize: Appearance.font.pixelSize.normal
                    color: row.connected ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer2
                }
            }

            RippleButton {
                id: actionButton
                Layout.alignment: Qt.AlignVCenter
                implicitHeight: 30
                implicitWidth: actionText.implicitWidth + 20
                buttonRadius: Appearance.rounding.full
                enabled: !row.busy || row.pairing
                opacity: enabled ? 1 : 0.6
                colBackground: "transparent"
                colBackgroundHover: row.connected ? Appearance.colors.colSecondaryContainerHover : Appearance.colors.colLayer2Hover
                colRipple: row.connected ? Appearance.colors.colSecondaryContainerActive : Appearance.colors.colLayer2Active
                onClicked: {
                    if (row.pairing)
                        root.cancelPair(row.device);
                    else if (row.connected)
                        root.runAction(row.device, "disconnect");
                    else if (row.paired)
                        root.runAction(row.device, "connect");
                    else
                        root.runAction(row.device, "pair");
                }

                contentItem: StyledText {
                    id: actionText
                    text: root.actionLabel(row.device)
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: row.connected ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colPrimary
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }
    }
}
