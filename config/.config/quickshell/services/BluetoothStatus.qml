pragma Singleton
pragma ComponentBehavior: Bound

import "root:/modules/common"
import QtQuick
import Quickshell
import Quickshell.Bluetooth

/**
 * Reactive Bluetooth state backed by Quickshell.Bluetooth.
 * Supports a local mock adapter (bluetooth.mock.enable) for machines
 * without Bluetooth hardware.
 */
Singleton {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool realAvailable: adapter !== null && adapter !== undefined
    readonly property bool mockEnabled: Config.options?.bluetooth?.mock?.enable ?? false
    readonly property bool mock: !root.realAvailable && root.mockEnabled
    readonly property bool available: root.realAvailable || root.mockEnabled

    property bool mockPower: true
    property bool mockDiscovering: false
    property bool mockScanReady: false
    property int mockRevision: 0
    property string mockPendingAddress: ""
    property string mockPendingAction: ""
    property var mockDevicesState: [
        {
            address: "a4:5c:27:10:00:01",
            name: "Sony WH-1000XM5",
            deviceName: "WH-1000XM5",
            icon: "audio-headphones",
            connected: true,
            paired: true,
            bonded: true,
            trusted: true,
            pairing: false,
            batteryAvailable: true,
            battery: 0.82,
            discovered: false,
            pending: ""
        },
        {
            address: "d4:3a:2c:10:00:02",
            name: "Logitech MX Master 3S",
            deviceName: "MX Master 3S",
            icon: "input-mouse",
            connected: false,
            paired: true,
            bonded: true,
            trusted: true,
            pairing: false,
            batteryAvailable: true,
            battery: 0.65,
            discovered: false,
            pending: ""
        },
        {
            address: "f8:4d:89:10:00:03",
            name: "Keychron K3 Pro",
            deviceName: "K3 Pro",
            icon: "input-keyboard",
            connected: false,
            paired: true,
            bonded: true,
            trusted: true,
            pairing: false,
            batteryAvailable: true,
            battery: 0.48,
            discovered: false,
            pending: ""
        },
        {
            address: "3c:28:6d:10:00:04",
            name: "Pixel 9 Pro",
            deviceName: "Pixel 9 Pro",
            icon: "phone",
            connected: false,
            paired: false,
            bonded: false,
            trusted: false,
            pairing: false,
            batteryAvailable: false,
            battery: 0,
            discovered: true,
            pending: ""
        },
        {
            address: "00:1b:66:10:00:05",
            name: "JBL Flip 6",
            deviceName: "Flip 6",
            icon: "audio-speakers",
            connected: false,
            paired: false,
            bonded: false,
            trusted: false,
            pairing: false,
            batteryAvailable: false,
            battery: 0,
            discovered: true,
            pending: ""
        },
        {
            address: "98:7a:14:10:00:06",
            name: "Xbox Wireless Controller",
            deviceName: "Xbox Controller",
            icon: "input-gaming",
            connected: false,
            paired: false,
            bonded: false,
            trusted: false,
            pairing: false,
            batteryAvailable: false,
            battery: 0,
            discovered: true,
            pending: ""
        }
    ]

    readonly property bool bluetoothEnabled: root.mock
        ? root.mockPower
        : (root.adapter?.enabled ?? false)
    readonly property bool discovering: root.mock
        ? root.mockDiscovering
        : (root.adapter?.discovering ?? false)
    readonly property string adapterName: root.mock
        ? "Mock Adapter"
        : (root.adapter?.name ?? "")

    readonly property var mockDevices: {
        const revision = root.mockRevision; // dependency for mock state changes
        if (!root.mock || revision < 0 || !root.mockPower)
            return [];
        return root.mockDevicesState
            .filter(device => !device.discovered || root.mockScanReady || device.paired || device.connected)
            .map(device => {
                return {
                    address: device.address,
                    name: device.name,
                    deviceName: device.deviceName,
                    icon: device.icon,
                    connected: device.connected,
                    paired: device.paired,
                    bonded: device.bonded,
                    trusted: device.trusted,
                    pairing: device.pairing,
                    batteryAvailable: device.batteryAvailable,
                    battery: device.battery,
                    discovered: device.discovered,
                    pending: device.pending
                };
            });
    }

    readonly property var devices: {
        const list = root.mock
            ? root.mockDevices.slice()
            : (Bluetooth.devices?.values ?? []).slice();
        list.sort((a, b) => {
            if (a.connected !== b.connected)
                return a.connected ? -1 : 1;
            const aPaired = a.paired || a.bonded || a.trusted;
            const bPaired = b.paired || b.bonded || b.trusted;
            if (aPaired !== bPaired)
                return aPaired ? -1 : 1;
            const aName = a.name || a.deviceName || a.address || "";
            const bName = b.name || b.deviceName || b.address || "";
            return aName.localeCompare(bName);
        });
        return list;
    }
    readonly property var connectedDevices: root.bluetoothEnabled
        ? root.devices.filter(device => device.connected)
        : []
    readonly property var pairedDevices: root.bluetoothEnabled
        ? root.devices.filter(device => !device.connected && (device.paired || device.bonded || device.trusted))
        : []
    readonly property var discoveredDevices: root.bluetoothEnabled
        ? root.devices.filter(device => !device.connected && !device.paired && !device.bonded && !device.trusted)
        : []
    readonly property var firstActiveDevice: root.connectedDevices.length > 0
        ? root.connectedDevices[0]
        : null
    readonly property int activeDeviceCount: root.connectedDevices.length
    readonly property bool bluetoothConnected: root.firstActiveDevice !== null
    readonly property string bluetoothDeviceName: {
        const device = root.firstActiveDevice;
        if (!device)
            return "";
        return device.name || device.deviceName || device.address || "";
    }
    readonly property string bluetoothDeviceAddress: root.firstActiveDevice?.address ?? ""

    function mockDevice(address) {
        return root.mockDevicesState.find(device => device.address === address) ?? null;
    }

    function clearMockPending() {
        mockActionTimer.stop();
        root.mockPendingAddress = "";
        root.mockPendingAction = "";
    }

    function startMockAction(device, action) {
        if (!device || !device.address || root.mockPendingAddress.length > 0)
            return;
        const state = root.mockDevice(device.address);
        if (!state)
            return;
        root.mockPendingAddress = state.address;
        root.mockPendingAction = action;
        state.pending = action;
        if (action === "pair")
            state.pairing = true;
        root.mockRevision++;
        mockActionTimer.restart();
    }

    function applyMockAction() {
        const address = root.mockPendingAddress;
        const action = root.mockPendingAction;
        root.mockPendingAddress = "";
        root.mockPendingAction = "";
        const device = root.mockDevice(address);
        if (!device)
            return;

        if (action === "connect") {
            device.connected = true;
            device.pending = "";
        } else if (action === "disconnect") {
            device.connected = false;
            device.pending = "";
        } else if (action === "pair") {
            device.pairing = false;
            device.paired = true;
            device.bonded = true;
            device.trusted = true;
            device.connected = true;
            device.discovered = false;
            device.pending = "";
        } else if (action === "forget") {
            device.connected = false;
            device.paired = false;
            device.bonded = false;
            device.trusted = false;
            device.pairing = false;
            device.discovered = true;
            device.pending = "";
        }
        root.mockRevision++;
    }

    function setEnabled(enabled: bool) {
        if (root.mock) {
            root.mockPower = enabled;
            if (!enabled) {
                root.mockDiscovering = false;
                root.mockScanReady = false;
                mockScanTimer.stop();
                for (const device of root.mockDevicesState) {
                    device.connected = false;
                    device.pairing = false;
                    device.pending = "";
                }
            }
            root.mockRevision++;
            return;
        }
        if (root.adapter)
            root.adapter.enabled = enabled;
    }

    function toggle() {
        setEnabled(!root.bluetoothEnabled);
    }

    function startScan() {
        if (root.mock) {
            if (!root.mockPower)
                return;
            root.mockDiscovering = true;
            root.mockScanReady = false;
            root.mockRevision++;
            mockScanTimer.restart();
            return;
        }
        if (root.adapter && root.adapter.enabled)
            root.adapter.discovering = true;
    }

    function stopScan() {
        if (root.mock) {
            root.mockDiscovering = false;
            root.mockScanReady = false;
            mockScanTimer.stop();
            root.mockRevision++;
            return;
        }
        if (root.adapter)
            root.adapter.discovering = false;
    }

    function connectDevice(device) {
        if (!device)
            return;
        if (root.mock) {
            const state = root.mockDevice(device.address);
            if (!state)
                return;
            if (!state.paired && !state.bonded && !state.trusted)
                root.pairDevice(device);
            else if (!state.connected)
                root.startMockAction(device, "connect");
            return;
        }
        device.connect();
    }

    function disconnectDevice(device) {
        if (!device)
            return;
        if (root.mock) {
            const state = root.mockDevice(device.address);
            if (state && state.connected)
                root.startMockAction(device, "disconnect");
            return;
        }
        device.disconnect();
    }

    function pairDevice(device) {
        if (!device)
            return;
        if (root.mock) {
            root.startMockAction(device, "pair");
            return;
        }
        device.pair();
    }

    function forgetDevice(device) {
        if (!device)
            return;
        if (root.mock) {
            root.startMockAction(device, "forget");
            return;
        }
        if (device.connected)
            device.disconnect();
        device.forget();
    }

    function cancelPair(device) {
        if (!device)
            return;
        if (root.mock) {
            if (device.address === root.mockPendingAddress && root.mockPendingAction === "pair") {
                const state = root.mockDevice(device.address);
                if (state) {
                    state.pairing = false;
                    state.pending = "";
                    root.mockRevision++;
                }
                root.clearMockPending();
            }
            return;
        }
        device.cancelPair();
    }

    // Kept for callers that still invoke update() after an action.
    function update() {
        if (root.mock)
            root.mockRevision++;
    }

    Timer {
        id: mockScanTimer
        interval: 900
        repeat: false
        onTriggered: {
            if (!root.mockDiscovering)
                return;
            root.mockDiscovering = false;
            root.mockScanReady = true;
            root.mockRevision++;
        }
    }

    Timer {
        id: mockActionTimer
        interval: 900
        repeat: false
        onTriggered: root.applyMockAction()
    }
}
