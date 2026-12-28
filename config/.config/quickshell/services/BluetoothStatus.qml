pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Bluetooth

/**
 * Reactive Bluetooth state backed by Quickshell.Bluetooth.
 * Keeps the legacy field names used by the bar and quick toggle.
 */
Singleton {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null && adapter !== undefined
    readonly property bool bluetoothEnabled: adapter?.enabled ?? false
    readonly property bool discovering: adapter?.discovering ?? false
    readonly property var devices: {
        const list = (Bluetooth.devices.values ?? []).slice();
        list.sort((a, b) => {
            if (a.connected !== b.connected)
                return a.connected ? -1 : 1;
            if (a.paired !== b.paired)
                return a.paired ? -1 : 1;
            const aName = a.name || a.deviceName || a.address || "";
            const bName = b.name || b.deviceName || b.address || "";
            return aName.localeCompare(bName);
        });
        return list;
    }
    readonly property var firstActiveDevice: devices.find(device => device.connected) ?? null
    readonly property int activeDeviceCount: devices.filter(device => device.connected).length
    readonly property bool bluetoothConnected: firstActiveDevice !== null
    readonly property string bluetoothDeviceName: firstActiveDevice?.name ?? ""
    readonly property string bluetoothDeviceAddress: firstActiveDevice?.address ?? ""

    function setEnabled(enabled: bool) {
        if (root.adapter)
            root.adapter.enabled = enabled;
    }

    function toggle() {
        setEnabled(!root.bluetoothEnabled);
    }

    function startScan() {
        if (root.adapter && root.adapter.enabled)
            root.adapter.discovering = true;
    }

    function stopScan() {
        if (root.adapter)
            root.adapter.discovering = false;
    }

    // Kept for callers that still invoke update() after an action.
    function update() {}
}
