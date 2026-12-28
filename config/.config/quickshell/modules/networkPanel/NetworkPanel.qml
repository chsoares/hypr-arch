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

Scope {
    id: root

    readonly property bool open: GlobalStates.activeRightSidebar === "network"
    property string promptSsid: ""
    property string password: ""
    property bool showPassword: false
    property bool speedtestRunning: false
    property string speedtestResult: ""
    property bool speedtestError: false
    property bool detailsCollapsed: false
    property bool wifiCollapsed: false

    // Live connection stats (while the panel is open).
    property real rxBytes: 0
    property real txBytes: 0
    property real prevRxBytes: 0
    property real prevTxBytes: 0
    property double prevNetTime: 0
    property string prevInterface: ""
    property real downloadRate: 0
    property real uploadRate: 0
    property real pingLatency: -1
    property var pingSamples: []

    readonly property bool hasPingSamples: pingSamples.length > 0
    readonly property real packetLoss: {
        if (root.pingSamples.length === 0)
            return 0;
        const failed = root.pingSamples.filter(value => value < 0).length;
        return failed / root.pingSamples.length * 100;
    }

    function selectNetwork(network) {
        if (!network)
            return;
        if (network.active)
            return;
        const secured = (network.security ?? "").length > 0;
        if (secured && !Network.isSavedNetwork(network.ssid)) {
            root.promptSsid = network.ssid;
            root.password = "";
            root.showPassword = false;
        } else {
            Network.connectToWifi(network.ssid, "");
        }
    }

    function closePrompt() {
        root.promptSsid = "";
        root.password = "";
        root.showPassword = false;
    }

    function submitPassword(ssid) {
        if (root.password.length === 0)
            return;
        Network.connectToWifi(ssid, root.password);
        root.closePrompt();
    }

    function forgetNetwork(ssid) {
        if (root.promptSsid === ssid)
            root.closePrompt();
        Network.forgetNetwork(ssid);
    }

    function runSpeedtest() {
        if (root.speedtestRunning)
            return;
        root.speedtestRunning = true;
        root.speedtestResult = "";
        root.speedtestError = false;
        speedtestProc.running = true;
    }

    function signalIcon(strength: int): string {
        if (strength > 80) return "signal_wifi_4_bar";
        if (strength > 60) return "network_wifi_3_bar";
        if (strength > 40) return "network_wifi_2_bar";
        if (strength > 20) return "network_wifi_1_bar";
        return "signal_wifi_0_bar";
    }

    function formatBytes(bytes: real): string {
        if (!isFinite(bytes) || bytes <= 0)
            return "0 B";
        if (bytes < 1024)
            return `${Math.round(bytes)} B`;
        if (bytes < 1024 * 1024)
            return `${(bytes / 1024).toFixed(1)} KB`;
        if (bytes < 1024 * 1024 * 1024)
            return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
        return `${(bytes / (1024 * 1024 * 1024)).toFixed(2)} GB`;
    }

    function formatRate(bytesPerSecond: real): string {
        if (!isFinite(bytesPerSecond) || bytesPerSecond <= 0)
            return "0 B/s";
        return `${root.formatBytes(bytesPerSecond)}/s`;
    }

    function formatPing(): string {
        if (root.pingLatency < 0)
            return root.hasPingSamples ? qsTr("Timeout") : "—";
        return `${Math.round(root.pingLatency)} ms`;
    }

    function formatPacketLoss(): string {
        if (!root.hasPingSamples)
            return "—";
        return `${root.packetLoss.toFixed(0)}%`;
    }

    function copyText(text: string) {
        if (!text || text.length === 0)
            return;
        Quickshell.execDetached(["wl-copy", text]);
    }

    function heroSubtitle(): string {
        if (!Network.connected) {
            if (Network.wifiEnabled)
                return Network.wifiStatus === "connecting" ? qsTr("Connecting...") : qsTr("Not connected");
            return qsTr("Offline");
        }
        const type = Network.activeType === "ethernet" ? qsTr("Wired") : qsTr("Wi-Fi");
        const name = Network.networkName.length > 0 ? Network.networkName : qsTr("Connected");
        if (Network.activeType === "ethernet" && Network.linkSpeed.length > 0)
            return `${name} • ${type} • ${Network.linkSpeed} Mbps`;
        if (Network.activeType === "wifi" && Network.networkStrength > 0)
            return `${name} • ${type} • ${Network.networkStrength}%`;
        return `${name} • ${type}`;
    }

    function resetStats() {
        root.rxBytes = 0;
        root.txBytes = 0;
        root.prevRxBytes = 0;
        root.prevTxBytes = 0;
        root.prevNetTime = 0;
        root.prevInterface = "";
        root.downloadRate = 0;
        root.uploadRate = 0;
        root.pingLatency = -1;
        root.pingSamples = [];
    }

    function updateNetworkStats() {
        const iface = Network.interfaceName;
        if (!iface || !Network.connected)
            return;
        netDevFile.reload();
        const lines = String(netDevFile.text() ?? "").split("\n");
        for (const line of lines) {
            const colon = line.indexOf(":");
            if (colon < 0)
                continue;
            if (line.slice(0, colon).trim() !== iface)
                continue;
            const fields = line.slice(colon + 1).trim().split(/\s+/);
            const rx = Number(fields[0]);
            const tx = Number(fields[8]);
            if (!isFinite(rx) || !isFinite(tx))
                return;
            const now = Date.now();
            if (root.prevInterface === iface && root.prevNetTime > 0) {
                const dt = (now - root.prevNetTime) / 1000;
                if (dt > 0) {
                    root.downloadRate = Math.max(0, (rx - root.prevRxBytes) / dt);
                    root.uploadRate = Math.max(0, (tx - root.prevTxBytes) / dt);
                }
            }
            root.rxBytes = rx;
            root.txBytes = tx;
            root.prevRxBytes = rx;
            root.prevTxBytes = tx;
            root.prevNetTime = now;
            root.prevInterface = iface;
            return;
        }
    }

    Connections {
        target: GlobalStates
        function onActiveRightSidebarChanged() {
            if (root.open) {
                Network.refreshAll();
                root.closePrompt();
                root.resetStats();
            } else {
                root.resetStats();
            }
        }
    }

    Connections {
        target: Network
        function onConnectedChanged() {
            if (!Network.connected) {
                root.resetStats();
            } else {
                netStatsTimer.restart();
                pingTimer.restart();
            }
        }
        function onInterfaceNameChanged() {
            root.resetStats();
        }
    }

    Timer {
        interval: 10000
        running: root.open
        repeat: true
        onTriggered: {
            Network.update();
            Network.refreshWifiNetworks();
        }
    }

    Timer {
        id: netStatsTimer
        interval: 1000
        running: root.open && Network.connected
        repeat: true
        triggeredOnStart: true
        onTriggered: root.updateNetworkStats()
    }

    Timer {
        id: pingTimer
        interval: 3000
        running: root.open && Network.connected
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!pingProc.running)
                pingProc.running = true;
        }
    }

    FileView {
        id: netDevFile
        path: "/proc/net/dev"
    }

    Process {
        id: pingProc
        command: ["ping", "-n", "-c", "1", "-W", "1", "1.1.1.1"]
        stdout: StdioCollector { id: pingStdout }
        onExited: (exitCode, exitStatus) => {
            const output = String(pingStdout.text ?? "");
            const match = output.match(/time[=<]\s*([\d.]+)\s*ms/);
            const value = (exitCode === 0 && match) ? parseFloat(match[1]) : -1;
            root.pingLatency = value;
            const samples = root.pingSamples.slice(-11);
            samples.push(value);
            root.pingSamples = samples;
        }
    }

    Process {
        id: speedtestProc
        running: false
        environment: ({ LANG: "C", LC_ALL: "C" })
        command: ["bash", "-c", "curl -sS -o /dev/null --max-time 20 -w '%{speed_download}' 'https://speed.cloudflare.com/__down?bytes=10000000'"]
        stdout: StdioCollector { id: speedtestStdout }
        onExited: (exitCode, exitStatus) => {
            root.speedtestRunning = false;
            const bytesPerSecond = Number(speedtestStdout.text.trim());
            if (exitCode !== 0 || !isFinite(bytesPerSecond) || bytesPerSecond <= 0) {
                root.speedtestError = true;
                root.speedtestResult = qsTr("Test failed");
            } else {
                root.speedtestError = false;
                root.speedtestResult = `${(bytesPerSecond * 8 / 1000000).toFixed(1)} Mbps`;
            }
        }
    }

    SidebarPanel {
        panelId: "network"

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
                                text: Network.materialSymbol
                                iconSize: 28
                                color: Appearance.m3colors.m3onSecondaryContainer
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            StyledText {
                                text: qsTr("Network")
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

                        StyledSwitch {
                            visible: Network.wifiAvailable
                            Layout.alignment: Qt.AlignVCenter
                            checked: Network.wifiEnabled
                            onClicked: Network.toggleWifi()
                        }

                        RippleButton {
                            visible: !Network.wifiAvailable
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: 34
                            implicitHeight: 34
                            buttonRadius: Appearance.rounding.full
                            onClicked: Network.refreshAll()

                            contentItem: MaterialSymbol {
                                anchors.centerIn: parent
                                text: "refresh"
                                iconSize: Appearance.font.pixelSize.larger
                                color: Appearance.colors.colOnLayer0
                            }
                        }
                    }

                    // Connection actions / status
                    PanelCard {
                        visible: Network.wifiAvailable || Network.connected || Network.lastError.length > 0

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            StyledText {
                                Layout.fillWidth: true
                                font.pixelSize: Appearance.font.pixelSize.large
                                color: Appearance.colors.colOnLayer1
                                text: Network.connected ? qsTr("Connection") : qsTr("Network state")
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                PillButton {
                                    visible: Network.wifiAvailable
                                    Layout.fillWidth: true
                                    iconName: Network.wifiEnabled ? "wifi" : "wifi_off"
                                    label: Network.wifiEnabled ? qsTr("Wi-Fi on") : qsTr("Wi-Fi off")
                                    active: Network.wifiEnabled
                                    onClicked: Network.toggleWifi()
                                }

                                PillButton {
                                    Layout.fillWidth: true
                                    iconName: "refresh"
                                    label: Network.refreshing ? qsTr("Refreshing...") : qsTr("Refresh")
                                    active: false
                                    onClicked: Network.refreshAll()
                                }

                                PillButton {
                                    visible: Network.connected
                                    Layout.fillWidth: true
                                    iconName: "link_off"
                                    label: qsTr("Disconnect")
                                    active: false
                                    onClicked: Network.disconnectActive()
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                visible: Network.connected && Network.restricted
                                spacing: 8

                                MaterialSymbol {
                                    Layout.alignment: Qt.AlignVCenter
                                    text: "warning"
                                    iconSize: Appearance.font.pixelSize.larger
                                    color: Appearance.m3colors.m3error
                                }

                                StyledText {
                                    Layout.fillWidth: true
                                    wrapMode: Text.Wrap
                                    font.pixelSize: Appearance.font.pixelSize.small
                                    color: Appearance.m3colors.m3error
                                    text: Network.connectivity === "portal"
                                        ? qsTr("Captive portal detected. Sign in through your browser to get online.")
                                        : qsTr("Limited connectivity. The network cannot reach the internet.")
                                }
                            }

                            StyledText {
                                Layout.fillWidth: true
                                visible: !Network.connected
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.colors.colSubtext
                                text: Network.wifiAvailable && !Network.wifiEnabled
                                    ? qsTr("Wi-Fi is turned off.")
                                    : (Network.wifiStatus === "connecting" ? qsTr("Connecting...") : qsTr("No active connection."))
                            }

                            StyledText {
                                Layout.fillWidth: true
                                visible: Network.lastError.length > 0
                                wrapMode: Text.Wrap
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.m3colors.m3error
                                text: Network.lastError
                            }
                        }
                    }

                    // Connection details
                    CollapsibleSectionCard {
                        visible: Network.connected
                        title: qsTr("Connection details")
                        iconName: "info"
                        collapsed: root.detailsCollapsed
                        contentSpacing: 10
                        onToggleRequested: root.detailsCollapsed = !root.detailsCollapsed

                        GridLayout {
                            Layout.fillWidth: true
                            columns: 2
                            columnSpacing: 12
                            rowSpacing: 10

                            StatCell {
                                Layout.columnSpan: 2
                                label: qsTr("IP address")
                                value: Network.ipAddress.length > 0 ? Network.ipAddress : "—"
                                copyable: Network.ipAddress.length > 0
                            }
                            StatCell {
                                Layout.columnSpan: 2
                                label: qsTr("Gateway")
                                value: Network.gateway.length > 0 ? Network.gateway : "—"
                                copyable: Network.gateway.length > 0
                            }
                            StatCell {
                                Layout.columnSpan: 2
                                label: qsTr("DNS")
                                value: Network.dnsServers.length > 0 ? Network.dnsServers.join(", ") : "—"
                                copyable: Network.dnsServers.length > 0
                            }
                            StatCell {
                                label: qsTr("Ping")
                                value: root.formatPing()
                                valueColor: root.hasPingSamples && root.pingLatency < 0
                                    ? Appearance.m3colors.m3error
                                    : Appearance.colors.colOnLayer2
                            }
                            StatCell {
                                label: qsTr("Packet loss")
                                value: root.formatPacketLoss()
                                valueColor: root.hasPingSamples && root.packetLoss > 0
                                    ? Appearance.m3colors.m3error
                                    : Appearance.colors.colOnLayer2
                            }
                            StatCell {
                                label: qsTr("Download")
                                value: root.formatRate(root.downloadRate)
                            }
                            StatCell {
                                label: qsTr("Upload")
                                value: root.formatRate(root.uploadRate)
                            }
                            StatCell {
                                label: qsTr("Downloaded")
                                value: root.formatBytes(root.rxBytes)
                            }
                            StatCell {
                                label: qsTr("Uploaded")
                                value: root.formatBytes(root.txBytes)
                            }
                            StatCell {
                                label: qsTr("Interface")
                                value: Network.interfaceName.length > 0
                                    ? `${Network.interfaceName}${Network.activeType.length > 0 ? ` (${Network.activeType})` : ""}`
                                    : "—"
                            }
                            StatCell {
                                visible: Network.linkSpeed.length > 0
                                label: qsTr("Link speed")
                                value: `${Network.linkSpeed} Mbps`
                            }
                            StatCell {
                                visible: Network.activeType === "wifi"
                                label: qsTr("Band")
                                value: Network.bandLabel(Network.activeWifiFrequency) || "—"
                            }
                            StatCell {
                                visible: Network.activeType === "wifi"
                                label: qsTr("Signal")
                                value: Network.networkStrength > 0 ? `${Network.networkStrength}%` : "—"
                            }
                            StatCell {
                                Layout.columnSpan: 2
                                label: qsTr("MAC address")
                                value: Network.macAddress.length > 0 ? Network.macAddress : "—"
                                copyable: Network.macAddress.length > 0
                            }
                        }
                    }

                    // Wi-Fi networks
                    CollapsibleSectionCard {
                        visible: Network.wifiAvailable || Network.wifiNetworks.length > 0
                        title: qsTr("Wi-Fi networks")
                        iconName: "wifi"
                        collapsed: root.wifiCollapsed
                        contentSpacing: 4
                        onToggleRequested: root.wifiCollapsed = !root.wifiCollapsed

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Layout.bottomMargin: 4

                            StyledText {
                                Layout.fillWidth: true
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.colors.colSubtext
                                text: Network.wifiScanning ? qsTr("Scanning...") : (Network.wifiEnabled ? qsTr("Available networks") : "")
                            }

                            PillButton {
                                iconName: "refresh"
                                label: Network.wifiScanning ? qsTr("Scanning...") : qsTr("Scan")
                                active: Network.wifiEnabled
                                enabled: Network.wifiEnabled && !Network.wifiScanning
                                onClicked: Network.rescanWifi()
                            }
                        }

                        StyledText {
                            Layout.fillWidth: true
                            visible: !Network.wifiEnabled
                            Layout.topMargin: 4
                            Layout.bottomMargin: 4
                            font.pixelSize: Appearance.font.pixelSize.small
                            color: Appearance.colors.colSubtext
                            text: qsTr("Wi-Fi is turned off.")
                        }

                        StyledText {
                            Layout.fillWidth: true
                            visible: Network.wifiEnabled && Network.wifiNetworks.length === 0
                            Layout.topMargin: 4
                            Layout.bottomMargin: 4
                            font.pixelSize: Appearance.font.pixelSize.small
                            color: Appearance.colors.colSubtext
                            text: Network.wifiScanning ? qsTr("Scanning for networks...") : qsTr("No networks found.")
                        }

                        Repeater {
                            model: Network.wifiNetworks

                            WifiRow {
                                required property var modelData
                                network: modelData
                                Layout.fillWidth: true
                            }
                        }
                    }

                    // Quick speed test
                    PanelCard {
                        visible: Network.connected

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                MaterialSymbol {
                                    Layout.alignment: Qt.AlignVCenter
                                    text: "speed"
                                    iconSize: Appearance.font.pixelSize.larger
                                    color: Appearance.colors.colOnLayer1
                                }
                                StyledText {
                                    Layout.fillWidth: true
                                    font.pixelSize: Appearance.font.pixelSize.large
                                    color: Appearance.colors.colOnLayer1
                                    text: qsTr("Speed test")
                                }
                                PillButton {
                                    iconName: root.speedtestRunning ? "hourglass_top" : "play_arrow"
                                    label: root.speedtestRunning ? qsTr("Testing...") : qsTr("Run")
                                    active: root.speedtestRunning
                                    enabled: !root.speedtestRunning
                                    onClicked: root.runSpeedtest()
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                visible: root.speedtestResult.length > 0
                                spacing: 8

                                MaterialSymbol {
                                    Layout.alignment: Qt.AlignVCenter
                                    text: root.speedtestError ? "error" : "download"
                                    iconSize: Appearance.font.pixelSize.normal
                                    color: root.speedtestError ? Appearance.m3colors.m3error : Appearance.colors.colSubtext
                                }
                                StyledText {
                                    Layout.fillWidth: true
                                    font.pixelSize: Appearance.font.pixelSize.small
                                    color: root.speedtestError ? Appearance.m3colors.m3error : Appearance.colors.colSubtext
                                    text: root.speedtestError
                                        ? root.speedtestResult
                                        : `${qsTr("Download estimate:")} ${root.speedtestResult}`
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    component PillButton: RippleButton {
        id: button
        property string iconName: ""
        property string label: ""
        property bool active: false
        implicitHeight: 32
        implicitWidth: row.implicitWidth + 24
        buttonRadius: Appearance.rounding.full
        opacity: enabled ? 1 : 0.55
        colBackground: active ? Appearance.colors.colSecondaryContainer : Appearance.colors.colLayer1
        colBackgroundHover: active ? Appearance.colors.colSecondaryContainerHover : Appearance.colors.colLayer1Hover
        colRipple: active ? Appearance.colors.colSecondaryContainerActive : Appearance.colors.colLayer1Active

        contentItem: RowLayout {
            id: row
            spacing: 6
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

    component StatCell: ColumnLayout {
        id: cell
        property string label: ""
        property string value: ""
        property bool copyable: false
        property color valueColor: Appearance.colors.colOnLayer2
        readonly property bool hovered: cellCopyArea.containsMouse

        Layout.fillWidth: true
        spacing: 2

        StyledText {
            Layout.fillWidth: true
            text: cell.label
            font.pixelSize: Appearance.font.pixelSize.small
            color: Appearance.colors.colSubtext
        }

        Item {
            Layout.fillWidth: true
            implicitHeight: valueRow.implicitHeight

            RowLayout {
                id: valueRow
                anchors.fill: parent
                spacing: 6

                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: cell.value.length > 0 ? cell.value : "—"
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: cell.valueColor
                }

                MaterialSymbol {
                    Layout.alignment: Qt.AlignVCenter
                    visible: cell.copyable && cell.value.length > 0
                    text: "content_copy"
                    iconSize: Appearance.font.pixelSize.small
                    color: cell.hovered ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
                }
            }

            MouseArea {
                id: cellCopyArea
                anchors.fill: parent
                enabled: cell.copyable && cell.value.length > 0
                hoverEnabled: true
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: root.copyText(cell.value)
            }
        }
    }

    component WifiRow: Rectangle {
        id: wifiRow
        required property var network
        readonly property bool prompting: root.promptSsid === network.ssid
        readonly property bool active: !!network.active
        readonly property bool saved: Network.isSavedNetwork(network.ssid)
        readonly property bool hovered: rowMouse.containsMouse

        implicitHeight: rowColumn.implicitHeight + 14
        color: active ? Appearance.colors.colSecondaryContainer
            : (hovered ? Appearance.colors.colLayer2Hover : "transparent")
        radius: Appearance.rounding.small
        clip: true

        Behavior on color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }

        onPromptingChanged: {
            if (prompting) {
                passwordField.text = "";
                root.showPassword = false;
                Qt.callLater(() => passwordField.forceActiveFocus());
            }
        }

        MouseArea {
            id: rowMouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: !wifiRow.prompting
            cursorShape: wifiRow.active ? Qt.ArrowCursor : Qt.PointingHandCursor
            onClicked: root.selectNetwork(wifiRow.network)
        }

        ColumnLayout {
            id: rowColumn
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            anchors.topMargin: 7
            anchors.bottomMargin: 7
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                MaterialSymbol {
                    text: root.signalIcon(wifiRow.network.strength ?? 0)
                    iconSize: Appearance.font.pixelSize.larger
                    color: wifiRow.active ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer2
                }

                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: wifiRow.active ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer2
                    text: wifiRow.network.ssid
                }

                StyledText {
                    visible: wifiRow.active
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: Appearance.colors.colOnSecondaryContainer
                    text: `${wifiRow.network.strength ?? 0}%`
                }

                MaterialSymbol {
                    visible: !wifiRow.active && (wifiRow.network.security ?? "").length > 0
                    text: "lock"
                    iconSize: Appearance.font.pixelSize.normal
                    color: Appearance.colors.colSubtext
                }

                MaterialSymbol {
                    visible: wifiRow.active
                    text: "check_circle"
                    iconSize: Appearance.font.pixelSize.normal
                    color: Appearance.colors.colOnSecondaryContainer
                }

                RippleButton {
                    visible: wifiRow.active
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    buttonRadius: Appearance.rounding.full
                    onClicked: Network.disconnectActive()

                    contentItem: MaterialSymbol {
                        anchors.centerIn: parent
                        text: "link_off"
                        iconSize: Appearance.font.pixelSize.normal
                        color: Appearance.colors.colOnSecondaryContainer
                    }
                }

                RippleButton {
                    visible: (wifiRow.active || wifiRow.saved) && (wifiRow.hovered || wifiRow.prompting)
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    buttonRadius: Appearance.rounding.full
                    onClicked: root.forgetNetwork(wifiRow.network.ssid)

                    contentItem: MaterialSymbol {
                        anchors.centerIn: parent
                        text: "delete_outline"
                        iconSize: Appearance.font.pixelSize.normal
                        color: wifiRow.active ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer2
                    }
                }
            }

            // Password prompt
            ColumnLayout {
                visible: wifiRow.prompting
                Layout.fillWidth: true
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    TextField {
                        id: passwordField
                        Layout.fillWidth: true
                        implicitHeight: 38
                        padding: 10
                        color: Appearance.colors.colOnLayer2
                        renderType: Text.NativeRendering
                        selectedTextColor: Appearance.m3colors.m3onSecondaryContainer
                        selectionColor: Appearance.colors.colSecondaryContainer
                        placeholderText: qsTr("Password")
                        placeholderTextColor: Appearance.colors.colSubtext
                        echoMode: root.showPassword ? TextInput.Normal : TextInput.Password
                        inputMethodHints: Qt.ImhSensitiveData
                        font.family: Appearance.font.family.main
                        font.pixelSize: Appearance.font.pixelSize.normal
                        onTextChanged: {
                            if (wifiRow.prompting)
                                root.password = text;
                        }
                        onAccepted: root.submitPassword(wifiRow.network.ssid)

                        background: Rectangle {
                            radius: Appearance.rounding.small
                            border.width: 2
                            border.color: passwordField.activeFocus ? Appearance.colors.colPrimary : Appearance.colors.colOutlineVariant
                            color: "transparent"
                        }
                    }

                    RippleButton {
                        Layout.preferredWidth: 34
                        Layout.preferredHeight: 34
                        buttonRadius: Appearance.rounding.full
                        onClicked: root.showPassword = !root.showPassword

                        contentItem: MaterialSymbol {
                            anchors.centerIn: parent
                            text: root.showPassword ? "visibility_off" : "visibility"
                            iconSize: Appearance.font.pixelSize.normal
                            color: Appearance.colors.colOnLayer2
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Item { Layout.fillWidth: true }

                    DialogButton {
                        buttonText: qsTr("Cancel")
                        colEnabled: Appearance.colors.colOnLayer2
                        onClicked: root.closePrompt()
                    }
                    DialogButton {
                        buttonText: Network.wifiConnecting ? qsTr("Connecting...") : qsTr("Connect")
                        enabled: !Network.wifiConnecting && root.password.length > 0
                        colEnabled: Appearance.colors.colOnLayer2
                        onClicked: root.submitPassword(wifiRow.network.ssid)
                    }
                }
            }
        }
    }
}
