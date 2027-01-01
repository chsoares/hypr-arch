pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

/**
 * NetworkManager state and actions backed by nmcli.
 * Keeps the legacy fields used by the bar/toggle (wifi, ethernet, networkName,
 * networkStrength, materialSymbol) and exposes richer data for the network panel.
 */
Singleton {
    id: root

    property bool wifi: false
    property bool ethernet: false
    property bool connected: false
    property string activeType: "" // "wifi" | "ethernet" | ""
    property bool wifiEnabled: false
    property bool wifiPending: false
    property bool wifiAvailable: false
    property bool ethernetAvailable: false
    property bool wifiScanning: false
    property bool wifiConnecting: false
    property string connectingSsid: ""
    property string disconnectingDevice: ""
    property string forgettingSsid: ""
    property bool refreshing: false
    property string wifiStatus: "disconnected"
    property var wifiNetworks: []
    readonly property var activeWifiNetwork: {
        const active = root.wifiNetworks.find(network => network.active);
        return active ?? null;
    }
    readonly property int activeWifiFrequency: activeWifiNetwork
        ? (activeWifiNetwork.frequency ?? 0)
        : 0
    property string networkName: ""
    property int networkStrength: 0
    property var activeDevice: ({})
    property string linkSpeed: ""
    property string connectivity: "unknown"
    property string networkState: ""
    property bool networkingEnabled: true
    property bool networkingPending: false
    property bool restoreWifiAfterNetworking: false
    property bool connectingWired: false
    property string connectingWiredDevice: ""
    property string wiredDevice: ""
    property var wiredDevices: []
    readonly property var connectedWiredDevices: root.wiredDevices.filter(item => !!item?.connected)
    property string wifiDevice: ""
    property string ethernetConnectionName: ""
    property string wifiConnectionName: ""
    property var wiredProfiles: []
    property var savedProfiles: []
    property string publicIp: ""
    property bool publicIpLoading: false
    property double publicIpFetchedAt: 0
    property string lastError: ""

    readonly property var activeAddresses: activeDevice.addresses ?? []
    readonly property var dnsServers: activeDevice.dns ?? []
    readonly property string ipAddressRaw: activeAddresses.length > 0 ? activeAddresses[0] : ""
    readonly property string ipAddress: ipAddressRaw.split("/")[0]
    readonly property string ipPrefix: {
        const parts = ipAddressRaw.split("/");
        return parts.length > 1 ? parts[1] : "";
    }
    readonly property string gateway: activeDevice.gateway ?? ""
    readonly property string macAddress: activeDevice.mac ?? ""
    readonly property string interfaceName: activeDevice.device ?? ""
    readonly property string activeConnection: activeDevice.connection ?? ""
    readonly property bool restricted: connectivity === "portal" || connectivity === "limited"

    readonly property string materialSymbol: {
        if (!root.networkingEnabled)
            return "signal_wifi_off";
        if (root.ethernet)
            return "lan";
        if (root.wifi) {
            if (root.networkStrength > 80) return "signal_wifi_4_bar";
            if (root.networkStrength > 60) return "network_wifi_3_bar";
            if (root.networkStrength > 40) return "network_wifi_2_bar";
            if (root.networkStrength > 20) return "network_wifi_1_bar";
            return "signal_wifi_0_bar";
        }
        if (!root.wifiAvailable || !root.wifiEnabled)
            return "signal_wifi_off";
        if (root.wifiStatus === "connecting")
            return "wifi_find";
        return "signal_wifi_statusbar_not_connected";
    }

    function unescapeTerse(value: string): string {
        return String(value ?? "").split("\\:").join(":");
    }

    function splitTerseLine(line: string): var {
        // nmcli escapes embedded colons as \:. Protect them while splitting.
        const protectedLine = line.split("\\:").join("\u0001");
        return protectedLine.split(":").map(part => part.split("\u0001").join(":"));
    }

    function isSavedNetwork(ssid: string): bool {
        return root.savedProfiles.includes(ssid);
    }

    function bandLabel(frequency: int): string {
        const f = Number(frequency);
        if (!f || f <= 0)
            return "";
        if (f >= 2400 && f < 2500)
            return "2.4 GHz";
        if (f >= 4900 && f < 5925)
            return "5 GHz";
        if (f >= 5925 && f < 7125)
            return "6 GHz";
        return `${(f / 1000).toFixed(1)} GHz`;
    }

    function refreshDetails() {
        if (root.interfaceName.length > 0)
            root.fetchDeviceInfo(root.interfaceName);
    }

    function clearError() {
        root.lastError = "";
    }

    function refreshPublicIp() {
        if (root.publicIpLoading)
            return;
        root.publicIpLoading = true;
        publicIpProc.running = false;
        publicIpProc.running = true;
    }

    function forgetNetwork(ssid: string) {
        if (ssid.length === 0 || root.forgettingSsid.length > 0)
            return;
        root.lastError = "";
        root.forgettingSsid = ssid;
        forgetProc.ssid = ssid;
        forgetProc.running = false;
        forgetProc.running = true;
    }

    function setNetworkingEnabled(enabled: bool) {
        if (root.networkingPending)
            return;
        root.lastError = "";
        if (!enabled)
            root.restoreWifiAfterNetworking = root.wifiEnabled;
        root.networkingPending = true;
        networkingSetProc.pendingEnabled = enabled;
        networkingSetProc.command = ["nmcli", "networking", enabled ? "on" : "off"];
        networkingSetProc.running = false;
        networkingSetProc.running = true;
    }

    function update() {
        refreshing = true;
        deviceStatusProc.running = false;
        deviceStatusProc.running = true;
        wifiRadioProc.running = false;
        wifiRadioProc.running = true;
        generalStatusProc.running = false;
        generalStatusProc.running = true;
        networkingStatusProc.running = false;
        networkingStatusProc.running = true;
        connectionsProc.running = false;
        connectionsProc.running = true;
    }

    function refreshAll() {
        update();
        refreshWifiNetworks();
    }

    function refreshWifiNetworks() {
        if (!root.wifiEnabled) {
            root.wifiNetworks = [];
            return;
        }
        getNetworks.running = false;
        getNetworks.running = true;
    }

    function enableWifi(enabled: bool) {
        if (root.wifiPending)
            return;
        root.lastError = "";
        root.wifiPending = true;
        enableWifiProc.pendingEnabled = enabled;
        enableWifiProc.command = ["nmcli", "radio", "wifi", enabled ? "on" : "off"];
        enableWifiProc.running = false;
        enableWifiProc.running = true;
    }

    function toggleWifi() {
        enableWifi(!root.wifiEnabled);
    }

    function rescanWifi() {
        if (!root.wifiEnabled || root.wifiScanning)
            return;
        root.wifiScanning = true;
        rescanProc.running = false;
        rescanProc.running = true;
    }

    function connectToWifi(ssid: string, password: string) {
        if (ssid.length === 0 || root.wifiConnecting)
            return;
        root.lastError = "";
        root.wifiConnecting = true;
        root.connectingSsid = ssid;
        connectProc.errorBuffer = "";
        connectProc.ssid = ssid;
        connectProc.password = password ?? "";
        connectProc.running = false;
        connectProc.running = true;
    }

    function connectWiredDevice(device: string) {
        if (device.length === 0 || root.connectingWired
                || root.disconnectingDevice === device)
            return;
        root.lastError = "";
        root.connectingWired = true;
        root.connectingWiredDevice = device;
        connectWiredProc.command = ["nmcli", "device", "connect", device];
        connectWiredProc.running = false;
        connectWiredProc.running = true;
    }

    function connectWired() {
        root.connectWiredDevice(root.wiredDevice);
    }

    function disconnectDevice(device: string) {
        if (device.length === 0 || root.disconnectingDevice.length > 0)
            return;
        root.lastError = "";
        root.disconnectingDevice = device;
        disconnectProc.command = ["nmcli", "device", "disconnect", device];
        disconnectProc.running = false;
        disconnectProc.running = true;
    }

    function disconnectActive() {
        root.disconnectDevice(root.interfaceName);
    }

    function disconnectWired() {
        root.disconnectDevice(root.wiredDevice);
    }

    function disconnectWifi() {
        root.disconnectDevice(root.wifiDevice);
    }

    function fetchDeviceInfo(device: string) {
        if (!device) {
            root.activeDevice = ({});
            root.linkSpeed = "";
            return;
        }
        deviceInfoProc.device = device;
        deviceInfoProc.running = false;
        deviceInfoProc.running = true;
        linkSpeedProc.command = ["bash", "-c", `cat /sys/class/net/${device}/speed 2>/dev/null || true`];
        linkSpeedProc.running = false;
        linkSpeedProc.running = true;
    }

    function applyDeviceStatus(text: string) {
        let hasEthernet = false;
        let hasWifi = false;
        let hasWifiDevice = false;
        let hasEthernetDevice = false;
        let wifiState = "disconnected";
        let wifiConnName = "";
        let wifiDev = "";
        let wifiDevName = "";
        let ethConnName = "";
        let ethDev = "";
        const wiredList = [];

        const lines = text.trim().length > 0 ? text.trim().split("\n") : [];
        for (const line of lines) {
            if (!line)
                continue;
            const parts = root.splitTerseLine(line);
            if (parts.length < 4)
                continue;
            const device = parts[0];
            const type = parts[1];
            const state = parts[2];
            const connection = parts[3];

            if (type === "wifi") {
                hasWifiDevice = true;
                wifiDevName = device;
                if (state.startsWith("connected")) {
                    hasWifi = true;
                    wifiState = "connected";
                    wifiConnName = connection;
                    wifiDev = device;
                } else if (state.startsWith("connecting")) {
                    wifiState = "connecting";
                } else if (state.startsWith("unavailable")) {
                    wifiState = "disabled";
                } else if (wifiState !== "connected") {
                    wifiState = "disconnected";
                }
            } else if (type === "ethernet" && !device.startsWith("veth")) {
                if (state === "unmanaged" || state === "unavailable")
                    continue;
                hasEthernetDevice = true;
                const connected = state.startsWith("connected");
                if (connected) {
                    hasEthernet = true;
                    if (ethConnName.length === 0)
                        ethConnName = connection;
                    if (ethDev.length === 0)
                        ethDev = device;
                }
                wiredList.push({
                    device: device,
                    connection: connection === "--" ? "" : connection,
                    connected: connected
                });
            }
        }

        if (!hasEthernet && wiredList.length > 0)
            ethDev = wiredList[0].device;

        root.wifiAvailable = hasWifiDevice;
        root.ethernetAvailable = hasEthernetDevice;
        root.wiredDevice = hasEthernetDevice ? ethDev : "";
        root.wiredDevices = wiredList;
        root.wifiDevice = hasWifiDevice ? wifiDevName : "";
        root.ethernetConnectionName = hasEthernet ? ethConnName : "";
        root.wifiConnectionName = hasWifi ? wifiConnName : "";
        root.ethernet = hasEthernet;
        root.wifi = hasWifi;
        root.connected = hasEthernet || hasWifi;
        root.activeType = hasEthernet ? "ethernet" : (hasWifi ? "wifi" : "");
        root.wifiStatus = hasWifi ? "connected" : wifiState;
        root.networkName = hasEthernet ? ethConnName : (hasWifi ? wifiConnName : "");

        const activeDev = hasEthernet ? ethDev : (hasWifi ? wifiDev : "");
        if (activeDev.length === 0) {
            root.activeDevice = ({});
            root.linkSpeed = "";
        } else if ((root.activeDevice.device ?? "") !== activeDev) {
            root.fetchDeviceInfo(activeDev);
        }
    }

    function applyDeviceInfo(text: string, device: string) {
        const info = {
            device: device,
            type: "",
            state: "",
            connection: "",
            addresses: [],
            gateway: "",
            dns: [],
            mac: ""
        };

        for (const rawLine of text.trim().split("\n")) {
            if (!rawLine)
                continue;
            const splitAt = rawLine.indexOf(":");
            if (splitAt < 0)
                continue;
            const key = rawLine.slice(0, splitAt);
            const value = root.unescapeTerse(rawLine.slice(splitAt + 1));

            if (key === "GENERAL.TYPE") info.type = value;
            else if (key === "GENERAL.STATE") info.state = value;
            else if (key === "GENERAL.CONNECTION") info.connection = (value === "--" ? "" : value);
            else if (key === "GENERAL.HWADDR") info.mac = value;
            else if (key === "IP4.GATEWAY") info.gateway = (value === "--" ? "" : value);
            else if (key.startsWith("IP4.ADDRESS[")) info.addresses.push(value);
            else if (key.startsWith("IP4.DNS[")) info.dns.push(value);
        }

        root.activeDevice = info;
    }

    function applyWifiNetworks(text: string) {
        const PLACEHOLDER = "\u0002";
        const networks = [];

        for (const rawLine of text.trim().split("\n")) {
            if (!rawLine.trim())
                continue;
            const protectedLine = rawLine.split("\\:").join(PLACEHOLDER);
            const fields = protectedLine.split(":");
            const restore = value => String(value ?? "").split(PLACEHOLDER).join(":");
            const ssid = restore(fields[3]);
            if (ssid.length === 0)
                continue;
            networks.push({
                active: fields[0] === "yes" || fields[0] === "*",
                strength: parseInt(fields[1]) || 0,
                frequency: parseInt(fields[2]) || 0,
                ssid: ssid,
                bssid: restore(fields[4]),
                security: restore(fields[5])
            });
        }

        const bySsid = new Map();
        for (const network of networks) {
            const existing = bySsid.get(network.ssid);
            if (!existing) {
                bySsid.set(network.ssid, network);
            } else if (network.active && !existing.active) {
                bySsid.set(network.ssid, network);
            } else if (!network.active && !existing.active && network.strength > existing.strength) {
                bySsid.set(network.ssid, network);
            }
        }

        const result = Array.from(bySsid.values()).sort((a, b) => {
            if (a.active !== b.active)
                return a.active ? -1 : 1;
            return b.strength - a.strength;
        });
        root.wifiNetworks = result;
        const active = result.find(network => network.active);
        if (active)
            root.networkStrength = active.strength;
    }

    Component.onCompleted: {
        update();
        refreshWifiNetworks();
    }

    Timer {
        id: statusRefreshTimer
        interval: 15000
        running: true
        repeat: true
        onTriggered: root.update()
    }

    Timer {
        id: monitorDebounce
        interval: 350
        repeat: false
        onTriggered: root.update()
    }

    Process {
        id: publicIpProc
        environment: ({ LANG: "C", LC_ALL: "C" })
        command: ["bash", "-c", "curl -4 -fsS --max-time 3 https://api.ipify.org || curl -4 -fsS --max-time 3 https://ifconfig.me/ip"]
        stdout: StdioCollector { id: publicIpStdout }
        onExited: (exitCode, exitStatus) => {
            root.publicIpLoading = false;
            root.publicIpFetchedAt = Date.now();
            if (exitCode !== 0)
                return;
            const value = String(publicIpStdout.text ?? "").trim().split("\n")[0].trim();
            if (value.length > 0 && value.length <= 45 && /^[0-9a-fA-F:.]+$/.test(value))
                root.publicIp = value;
        }
    }

    Process {
        id: monitorProc
        running: true
        environment: ({ LANG: "C", LC_ALL: "C" })
        command: ["nmcli", "monitor"]
        stdout: SplitParser {
            onRead: data => {
                monitorDebounce.restart();
            }
        }
    }

    Process {
        id: deviceStatusProc
        environment: ({ LANG: "C", LC_ALL: "C" })
        command: ["nmcli", "-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device", "status"]
        stdout: StdioCollector { id: deviceStatusStdout }
        onExited: (exitCode, exitStatus) => {
            root.refreshing = false;
            if (exitCode === 0)
                root.applyDeviceStatus(deviceStatusStdout.text);
        }
    }

    Process {
        id: deviceInfoProc
        property string device: ""
        environment: ({ LANG: "C", LC_ALL: "C" })
        command: ["nmcli", "-t", "-f", "GENERAL.DEVICE,GENERAL.TYPE,GENERAL.STATE,GENERAL.CONNECTION,IP4.ADDRESS,IP4.GATEWAY,IP4.DNS,GENERAL.HWADDR", "device", "show", device]
        stdout: StdioCollector { id: deviceInfoStdout }
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0)
                root.applyDeviceInfo(deviceInfoStdout.text, device);
        }
    }

    Process {
        id: linkSpeedProc
        stdout: StdioCollector { id: linkSpeedStdout }
        onExited: (exitCode, exitStatus) => {
            const value = linkSpeedStdout.text.trim();
            root.linkSpeed = (value.length > 0 && Number(value) > 0) ? value : "";
        }
    }

    Process {
        id: networkingStatusProc
        environment: ({ LANG: "C", LC_ALL: "C" })
        command: ["nmcli", "networking"]
        stdout: StdioCollector { id: networkingStatusStdout }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                return;
            const enabled = networkingStatusStdout.text.trim() === "enabled";
            if (root.networkingEnabled !== enabled) {
                root.networkingEnabled = enabled;
                if (!enabled) {
                    root.connected = false;
                    root.activeType = "";
                    root.networkName = "";
                    root.activeDevice = ({});
                    root.linkSpeed = "";
                } else {
                    root.update();
                }
            }
        }
    }

    Process {
        id: networkingSetProc
        property bool pendingEnabled: true
        environment: ({ LANG: "C", LC_ALL: "C" })
        stderr: SplitParser {
            onRead: data => {
                root.lastError = data;
            }
        }
        onExited: (exitCode, exitStatus) => {
            root.networkingPending = false;
            if (exitCode === 0) {
                root.networkingEnabled = networkingSetProc.pendingEnabled;
                if (!root.networkingEnabled) {
                    root.connected = false;
                    root.activeType = "";
                    root.networkName = "";
                    root.activeDevice = ({});
                    root.linkSpeed = "";
                    root.wifiScanning = false;
                    root.wifiNetworks = [];
                    root.wifiEnabled = false;
                    root.wifiPending = false;
                    networkRadioOffProc.running = false;
                    networkRadioOffProc.running = true;
                } else if (root.restoreWifiAfterNetworking) {
                    root.restoreWifiAfterNetworking = false;
                    if (root.wifiAvailable)
                        root.enableWifi(true);
                }
            }
            root.update();
        }
    }

    Process {
        id: generalStatusProc
        environment: ({ LANG: "C", LC_ALL: "C" })
        command: ["nmcli", "-t", "-f", "STATE,CONNECTIVITY", "general"]
        stdout: StdioCollector { id: generalStatusStdout }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                return;
            const parts = generalStatusStdout.text.trim().split(":");
            if (parts.length >= 2) {
                root.networkState = parts[0];
                root.connectivity = parts[1];
            }
        }
    }

    Process {
        id: connectionsProc
        environment: ({ LANG: "C", LC_ALL: "C" })
        command: ["nmcli", "-t", "-f", "NAME,TYPE", "connection", "show"]
        stdout: StdioCollector { id: connectionsStdout }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                return;
            const names = [];
            const wired = [];
            for (const line of connectionsStdout.text.trim().split("\n")) {
                if (!line.trim())
                    continue;
                const parts = root.splitTerseLine(line);
                if (parts.length < 2)
                    continue;
                const name = parts[0];
                const type = parts[1];
                if ((type === "802-11-wireless" || type === "wifi") && !names.includes(name))
                    names.push(name);
                else if (type === "802-3-ethernet" && !wired.includes(name))
                    wired.push(name);
            }
            root.savedProfiles = names;
            root.wiredProfiles = wired;
        }
    }

    Process {
        id: forgetProc
        property string ssid: ""
        environment: ({ LANG: "C", LC_ALL: "C" })
        command: ["nmcli", "connection", "delete", "id", ssid]
        stderr: SplitParser {
            onRead: data => {
                root.lastError = data.trim();
            }
        }
        onExited: (exitCode, exitStatus) => {
            root.forgettingSsid = "";
            if (exitCode !== 0 && root.lastError.length === 0)
                root.lastError = qsTr("Could not forget the network.");
            root.update();
            root.refreshWifiNetworks();
        }
    }

    Process {
        id: wifiRadioProc
        environment: ({ LANG: "C", LC_ALL: "C" })
        command: ["nmcli", "radio", "wifi"]
        stdout: StdioCollector { id: wifiRadioStdout }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                return;
            const enabled = wifiRadioStdout.text.trim() === "enabled";
            const changed = root.wifiEnabled !== enabled;
            root.wifiEnabled = enabled;
            if (changed || root.wifiNetworks.length === 0)
                root.refreshWifiNetworks();
        }
    }

    Process {
        id: getNetworks
        environment: ({ LANG: "C", LC_ALL: "C" })
        command: ["nmcli", "-g", "ACTIVE,SIGNAL,FREQ,SSID,BSSID,SECURITY", "device", "wifi", "list"]
        stdout: StdioCollector { id: wifiNetworksStdout }
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0)
                root.applyWifiNetworks(wifiNetworksStdout.text);
        }
    }

    Process {
        id: enableWifiProc
        property bool pendingEnabled: true
        environment: ({ LANG: "C", LC_ALL: "C" })
        stderr: SplitParser {
            onRead: data => {
                root.lastError = data.trim();
            }
        }
        onExited: (exitCode, exitStatus) => {
            root.wifiPending = false;
            if (exitCode === 0) {
                root.wifiEnabled = enableWifiProc.pendingEnabled && root.networkingEnabled;
                if (!root.wifiEnabled) {
                    root.wifiScanning = false;
                    root.wifiNetworks = [];
                }
                root.refreshWifiNetworks();
                if (root.wifiEnabled)
                    root.rescanWifi();
            }
            root.update();
        }
    }

    Process {
        id: networkRadioOffProc
        environment: ({ LANG: "C", LC_ALL: "C" })
        command: ["nmcli", "radio", "wifi", "off"]
        onExited: (exitCode, exitStatus) => {
            root.update();
        }
    }

    Process {
        id: rescanProc
        environment: ({ LANG: "C", LC_ALL: "C" })
        command: ["nmcli", "--wait", "5", "device", "wifi", "rescan"]
        onExited: (exitCode, exitStatus) => {
            root.wifiScanning = false;
            root.refreshWifiNetworks();
        }
    }

    Process {
        id: connectProc
        property string ssid: ""
        property string password: ""
        property string errorBuffer: ""
        environment: ({ LANG: "C", LC_ALL: "C" })
        command: password.length > 0
            ? ["nmcli", "device", "wifi", "connect", ssid, "password", password]
            : ["nmcli", "device", "wifi", "connect", ssid]
        stderr: SplitParser {
            onRead: data => {
                connectProc.errorBuffer += data + "\n";
            }
        }
        onExited: (exitCode, exitStatus) => {
            root.wifiConnecting = false;
            root.connectingSsid = "";
            if (exitCode !== 0)
                root.lastError = connectProc.errorBuffer.trim() || qsTr("Could not connect");
            connectProc.password = "";
            connectProc.errorBuffer = "";
            root.update();
            root.refreshWifiNetworks();
        }
    }

    Process {
        id: connectWiredProc
        environment: ({ LANG: "C", LC_ALL: "C" })
        stderr: SplitParser {
            onRead: data => {
                root.lastError = data.trim();
            }
        }
        onExited: (exitCode, exitStatus) => {
            root.connectingWired = false;
            root.connectingWiredDevice = "";
            if (exitCode !== 0 && root.lastError.length === 0)
                root.lastError = qsTr("Could not connect the wired interface.");
            root.update();
        }
    }

    Process {
        id: disconnectProc
        environment: ({ LANG: "C", LC_ALL: "C" })
        stderr: SplitParser {
            onRead: data => {
                root.lastError = data.trim();
            }
        }
        onExited: (exitCode, exitStatus) => {
            root.disconnectingDevice = "";
            if (exitCode !== 0 && root.lastError.length === 0)
                root.lastError = qsTr("Could not disconnect the interface.");
            root.update();
            root.refreshWifiNetworks();
        }
    }
}
