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

Scope {
    id: root

    readonly property bool open: GlobalStates.activeRightSidebar === "network"
    property string promptSsid: ""
    property string password: ""
    property bool showPassword: false
    readonly property string speedtestPhase: NetworkSpeed.phase // idle | download | upload | done | error
    readonly property string speedtestDownload: NetworkSpeed.downloadText
    readonly property string speedtestUpload: NetworkSpeed.uploadText
    readonly property string speedtestError: NetworkSpeed.error
    property bool detailsCollapsed: false
    property bool wifiCollapsed: false
    property bool wiredCollapsed: false
    property bool wiredTitleOnly: false
    property string detailsOverride: "" // "" | "expanded" | "collapsed"
    property string wifiOverride: ""
    property string wiredOverride: ""
    property real wifiListMaxHeight: 0
    property bool layoutComputing: false
    readonly property bool speedtestRunning: NetworkSpeed.running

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
        if (!network || network.active)
            return;
        if (Network.wifiConnecting || Network.wifiPending)
            return;
        const secured = (network.security ?? "").length > 0;
        if (secured && !Network.isSavedNetwork(network.ssid)) {
            Network.clearError();
            root.promptSsid = network.ssid;
            root.password = "";
            root.showPassword = false;
        } else {
            root.closePrompt();
            Network.connectToWifi(network.ssid, "");
        }
    }

    function closePrompt() {
        root.promptSsid = "";
        root.password = "";
        root.showPassword = false;
        Network.clearError();
    }

    function maybeClosePrompt() {
        if (root.promptSsid.length === 0 || Network.wifiConnecting)
            return;
        if (Network.wifi && Network.wifiConnectionName === root.promptSsid)
            root.closePrompt();
    }

    function submitPassword(ssid) {
        if (root.password.length === 0 || Network.wifiConnecting)
            return;
        Network.connectToWifi(ssid, root.password);
    }

    function forgetNetwork(ssid) {
        if (root.promptSsid === ssid)
            root.closePrompt();
        Network.forgetNetwork(ssid);
    }

    function runSpeedtest() {
        NetworkSpeed.run();
    }

    function resetNetworkLayoutOverrides() {
        root.detailsOverride = "";
        root.wifiOverride = "";
        root.wiredOverride = "";
    }

    function toggleDetailsCollapsed() {
        const next = !root.detailsCollapsed;
        root.detailsOverride = next ? "collapsed" : "expanded";
        root.detailsCollapsed = next;
        root.recomputeNetworkLayout();
    }

    function toggleWifiCollapsed() {
        const next = !root.wifiCollapsed;
        root.wifiOverride = next ? "collapsed" : "expanded";
        root.wifiCollapsed = next;
        root.recomputeNetworkLayout();
    }

    function toggleWiredCollapsed() {
        if (root.wiredCollapsed) {
            root.wiredOverride = "expanded";
            root.wiredCollapsed = false;
            root.wiredTitleOnly = false;
        } else {
            root.wiredOverride = "collapsed";
            root.wiredCollapsed = true;
        }
        root.recomputeNetworkLayout();
    }

    function recomputeNetworkLayout() {
        if (root.layoutComputing || !flickable || flickable.height <= 0)
            return;
        if (!detailsCard || !wifiCard || !wiredCard || !wifiList || !wifiOffText || !wifiEmptyText)
            return;
        root.layoutComputing = true;
        try {
            const spacing = contentColumn.spacing;
            const avail = flickable.height;
            const detailsVisible = detailsCard.visible;
            const wifiVisible = wifiCard.visible;
            const wiredCollapsible = wiredCard.visible && wiredCard.collapsible;
            let othersH = 0;
            let othersN = 0;
            const children = contentColumn.children;
            for (let i = 0; i < children.length; ++i) {
                const child = children[i];
                if (!child || child === detailsCard || child === wifiCard)
                    continue;
                if (child === wiredCard && wiredCollapsible)
                    continue;
                if (!child.visible)
                    continue;
                othersH += child.implicitHeight;
                othersN += 1;
            }
            const baseOthers = othersH + Math.max(0, othersN - 1) * spacing;
            const detailsExpandedH = 24 + detailsCard.headerHeight + 8 + detailsCard.contentHeight;
            const detailsCollapsedH = 24 + detailsCard.headerHeight;
            const wifiCollapsedH = 24 + wifiCard.headerHeight
                + ((Network.wifi && wifiCard.previewHeight > 0) ? 8 + wifiCard.previewHeight : 0);
            const wiredExpandedH = 24 + wiredCard.headerHeight + 8 + wiredCard.contentHeight;
            const wiredCollapsedH = 24 + wiredCard.headerHeight
                + (wiredCard.previewHeight > 0 ? 8 + wiredCard.previewHeight : 0);
            const wiredTitleOnlyH = 24 + wiredCard.headerHeight;
            const wifiListShown = Network.wifiEnabled && Network.wifiNetworks.length > 0;
            const wifiTextH = !Network.wifiEnabled
                ? wifiOffText.implicitHeight
                : (Network.wifiNetworks.length === 0 ? wifiEmptyText.implicitHeight : 0);
            const wifiChromeH = 24 + wifiCard.headerHeight + 8;
            const naturalListH = wifiList.count > 0
                ? (wifiList.contentHeight > 0 ? wifiList.contentHeight : wifiList.count * 46)
                : 0;
            const rowH = wifiList.count > 0 ? naturalListH / wifiList.count : 46;
            const minListH = Math.min(naturalListH, Math.max(1, rowH));

            const heightFor = (detailsExpanded, wifiExpanded, listH, wiredState) => {
                let h = baseOthers;
                let n = othersN;
                const add = (itemH) => {
                    h += (n > 0 ? spacing : 0) + itemH;
                    n += 1;
                };
                if (detailsVisible)
                    add(detailsExpanded ? detailsExpandedH : detailsCollapsedH);
                if (wiredCollapsible)
                    add(wiredState === "expanded" ? wiredExpandedH
                        : wiredState === "collapsed" ? wiredCollapsedH
                        : wiredTitleOnlyH);
                if (wifiVisible) {
                    if (!wifiExpanded)
                        add(wifiCollapsedH);
                    else
                        add(wifiChromeH + (wifiListShown ? listH : wifiTextH));
                }
                return h;
            };

            const dOptions = !detailsVisible
                ? [false]
                : root.detailsOverride === "expanded"
                    ? [true]
                    : root.detailsOverride === "collapsed"
                        ? [false]
                        : [true, false];
            const wOptions = !wifiVisible
                ? [false]
                : root.wifiOverride === "expanded"
                    ? [true]
                    : root.wifiOverride === "collapsed"
                        ? [false]
                        : Network.connected
                            ? [false, true]
                            : [true, false];
            const wiredOptions = !wiredCollapsible
                ? ["fixed"]
                : root.wiredOverride === "expanded"
                    ? ["expanded"]
                    : root.wiredOverride === "collapsed"
                        ? ["collapsed", "titleOnly"]
                        : Network.ethernet
                            ? ["collapsed", "titleOnly"]
                            : ["expanded", "collapsed"];

            let chosen = null;
            for (let di = 0; di < dOptions.length && !chosen; ++di) {
                for (let wi = 0; wi < wOptions.length && !chosen; ++wi) {
                    for (let wri = 0; wri < wiredOptions.length && !chosen; ++wri) {
                        const dExp = dOptions[di];
                        const wExp = wOptions[wi];
                        const wiredState = wiredOptions[wri];
                        if (!wExp) {
                            if (heightFor(dExp, false, 0, wiredState) <= avail)
                                chosen = { detailsExpanded: dExp, wifiExpanded: false, listH: 0, wiredState: wiredState };
                        } else if (wifiListShown) {
                            const availableList = avail - heightFor(dExp, true, 0, wiredState);
                            const listH = Math.min(naturalListH, Math.max(0, availableList));
                            const manualWifiExpandNeedsRoom = root.wifiOverride === "expanded"
                                && root.detailsOverride === ""
                                && dExp
                                && listH < naturalListH - 0.5;
                            if (!manualWifiExpandNeedsRoom
                                    && listH >= minListH - 0.5
                                    && heightFor(dExp, true, listH, wiredState) <= avail + 0.5)
                                chosen = { detailsExpanded: dExp, wifiExpanded: true, listH: listH, wiredState: wiredState };
                        } else if (heightFor(dExp, true, 0, wiredState) <= avail) {
                            chosen = { detailsExpanded: dExp, wifiExpanded: true, listH: 0, wiredState: wiredState };
                        }
                    }
                }
            }

            if (!chosen) {
                const dExp = detailsVisible && root.detailsOverride !== "collapsed";
                const wExp = wifiVisible && root.wifiOverride === "expanded";
                const wiredState = wiredCollapsible
                    ? (root.wiredOverride === "expanded" ? "expanded"
                        : root.wiredOverride === "collapsed" || Network.ethernet ? "collapsed" : "expanded")
                    : "fixed";
                let listH = 0;
                if (wExp && wifiListShown) {
                    const availableList = avail - heightFor(dExp, true, 0, wiredState);
                    listH = Math.min(naturalListH, Math.max(minListH, availableList));
                }
                chosen = { detailsExpanded: dExp, wifiExpanded: wExp, listH: listH, wiredState: wiredState };
            }

            const newDetailsCollapsed = detailsVisible ? !chosen.detailsExpanded : false;
            const newWifiCollapsed = wifiVisible ? !chosen.wifiExpanded : false;
            const newWiredCollapsed = wiredCollapsible ? chosen.wiredState !== "expanded" : false;
            const newWiredTitleOnly = wiredCollapsible ? chosen.wiredState === "titleOnly" : false;
            if (root.detailsCollapsed !== newDetailsCollapsed)
                root.detailsCollapsed = newDetailsCollapsed;
            if (root.wifiCollapsed !== newWifiCollapsed)
                root.wifiCollapsed = newWifiCollapsed;
            if (root.wiredCollapsed !== newWiredCollapsed)
                root.wiredCollapsed = newWiredCollapsed;
            if (root.wiredTitleOnly !== newWiredTitleOnly)
                root.wiredTitleOnly = newWiredTitleOnly;
            if (Math.abs(root.wifiListMaxHeight - chosen.listH) > 0.5)
                root.wifiListMaxHeight = chosen.listH;
        } finally {
            root.layoutComputing = false;
        }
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
        if (!Network.networkingEnabled)
            return qsTr("Networking off");
        if (Network.networkState.startsWith("connecting") || Network.wifiStatus === "connecting")
            return qsTr("Connecting...");
        if (Network.ethernet && Network.wifi)
            return qsTr("Connected · Wired and Wi-Fi");
        if (Network.connected)
            return qsTr("Connected");
        return qsTr("Disconnected");
    }

    function connectionTitle(): string {
        if (!Network.networkingEnabled)
            return qsTr("Networking off");
        if (!Network.connected)
            return qsTr("Not connected");
        return Network.networkName.length > 0 ? Network.networkName : qsTr("Connected");
    }

    function connectionTypeLabel(): string {
        if (!Network.connected)
            return "";
        return Network.activeType === "ethernet" ? qsTr("Wired") : qsTr("Wi-Fi");
    }

    function openNetworkManager() {
        const command = Network.activeType === "ethernet"
            ? (Config.options?.apps?.networkEthernet || Config.options?.apps?.network || "nm-connection-editor")
            : (Config.options?.apps?.network || Config.options?.apps?.networkEthernet || "nm-connection-editor");
        Quickshell.execDetached(["bash", "-c", command]);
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
                if (Network.wifiEnabled)
                    Network.rescanWifi();
                root.closePrompt();
                root.resetNetworkLayoutOverrides();
                flickable.contentY = 0;
                root.resetStats();
                Qt.callLater(() => root.recomputeNetworkLayout());
                if (Network.connected)
                    NetworkSpeed.runIfDue(NetworkSpeed.panelOpenIntervalMs);
                if (Network.connected
                        && (Network.publicIp.length === 0
                            || Date.now() - Network.publicIpFetchedAt > 5 * 60 * 1000))
                    Network.refreshPublicIp();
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
                if (root.open
                        && (Network.publicIp.length === 0
                            || Date.now() - Network.publicIpFetchedAt > 5 * 60 * 1000))
                    Network.refreshPublicIp();
            }
            root.recomputeNetworkLayout();
        }
        function onInterfaceNameChanged() {
            root.resetStats();
            if (root.open && Network.connected)
                Network.refreshPublicIp();
        }
        function onWifiChanged() {
            root.maybeClosePrompt();
            root.recomputeNetworkLayout();
        }
        function onWifiConnectionNameChanged() {
            root.maybeClosePrompt();
        }
        function onEthernetChanged() {
            root.recomputeNetworkLayout();
        }
        function onWiredDevicesChanged() {
            root.recomputeNetworkLayout();
        }
        function onNetworkingEnabledChanged() {
            root.recomputeNetworkLayout();
        }
        function onWifiEnabledChanged() {
            root.recomputeNetworkLayout();
        }
        function onWifiAvailableChanged() {
            root.recomputeNetworkLayout();
        }
        function onWifiNetworksChanged() {
            root.recomputeNetworkLayout();
        }
        function onWifiScanningChanged() {
            root.recomputeNetworkLayout();
        }
    }

    Timer {
        interval: 20000
        running: root.open && Network.wifiEnabled
        repeat: true
        onTriggered: Network.rescanWifi()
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
                onHeightChanged: root.recomputeNetworkLayout()
                onWidthChanged: root.recomputeNetworkLayout()

                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                }

                ColumnLayout {
                    id: contentColumn
                    width: flickable.width
                    spacing: 12
                    onImplicitHeightChanged: root.recomputeNetworkLayout()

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
                            radius: 16
                            color: Appearance.colors.colSecondaryContainer

                            MaterialSymbol {
                                anchors.centerIn: parent
                                text: Network.materialSymbol
                                iconSize: Appearance.sizes.sidebarHeroIconSize
                                color: Appearance.m3colors.m3onSecondaryContainer
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            StyledText {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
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

                        RowLayout {
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 6

                            RippleButton {
                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: 34
                                implicitHeight: 34
                                buttonRadius: Appearance.rounding.full
                                onClicked: root.openNetworkManager()

                                contentItem: MaterialSymbol {
                                    anchors.centerIn: parent
                                    text: "settings"
                                    iconSize: Appearance.font.pixelSize.larger
                                    color: Appearance.colors.colOnLayer0
                                }

                            }

                            Item {
                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: networkingSwitch.implicitWidth
                                implicitHeight: networkingSwitch.implicitHeight

                                HoverHandler {
                                    id: networkingHover
                                }

                                StyledSwitch {
                                    id: networkingSwitch
                                    anchors.centerIn: parent
                                    checked: Network.networkingEnabled
                                    enabled: !Network.networkingPending
                                    opacity: Network.networkingPending ? 0.5 : 1
                                    onClicked: Network.setNetworkingEnabled(!Network.networkingEnabled)
                                }

                            }
                        }
                    }

                    // Connectivity warnings / errors (outside the boxes)
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                        visible: Network.connected && Network.restricted
                        spacing: 8

                        MaterialSymbol {
                            Layout.alignment: Qt.AlignVCenter
                            text: "warning"
                            iconSize: Appearance.font.pixelSize.normal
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
                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                        visible: Network.lastError.length > 0 && root.promptSsid.length === 0
                        wrapMode: Text.Wrap
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.m3colors.m3error
                        text: Network.lastError
                    }

                    // Principal connection info (same open section style as Audio Output/Input)
                    PanelCard {
                        fillColor: Appearance.colors.colLayer1

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            StyledText {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: root.connectionTitle()
                                font.pixelSize: Appearance.font.pixelSize.larger
                                color: Network.connected
                                    ? Appearance.colors.colOnLayer1
                                    : Appearance.colors.colSubtext
                            }

                            StyledText {
                                Layout.fillWidth: true
                                visible: Network.connected
                                elide: Text.ElideRight
                                text: root.connectionTypeLabel()
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.colors.colSubtext
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            implicitHeight: 4
                            visible: Network.connected

                            Rectangle {
                                id: trafficTrack
                                anchors.fill: parent
                                radius: height / 2
                                clip: true
                                color: ColorUtils.transparentize(Appearance.colors.colSecondaryContainer, 0.7)

                                Rectangle {
                                    id: trafficSegment
                                    height: parent.height
                                    width: parent.width / 3
                                    radius: height / 2
                                    color: Appearance.colors.colPrimary

                                    SequentialAnimation on x {
                                        running: root.open && Network.connected
                                        loops: Animation.Infinite
                                        NumberAnimation {
                                            from: -trafficSegment.width
                                            to: trafficTrack.width
                                            duration: 1800
                                            easing.type: Easing.Linear
                                        }
                                    }
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            visible: Network.connected
                            spacing: 6

                            QuickStat {
                                iconName: "public"
                                value: Network.publicIp.length > 0
                                    ? Network.publicIp
                                    : (Network.publicIpLoading ? qsTr("Checking...") : "—")
                                copyable: Network.publicIp.length > 0
                            }
                            QuickStat {
                                iconName: "lan"
                                value: Network.ipAddress.length > 0 ? Network.ipAddress : "—"
                                copyable: Network.ipAddress.length > 0
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                QuickStat {
                                    iconName: "download"
                                    value: root.formatRate(root.downloadRate)
                                }
                                QuickStat {
                                    iconName: "upload"
                                    value: root.formatRate(root.uploadRate)
                                }
                                QuickStat {
                                    iconName: "timer"
                                    value: root.formatPing()
                                    valueColor: root.hasPingSamples && root.pingLatency < 0
                                        ? Appearance.m3colors.m3error
                                        : Appearance.colors.colOnLayer1
                                }
                            }
                        }

                    }

                    // Connection details (boxed extra info)
                    CollapsibleSectionCard {
                        id: detailsCard
                        visible: Network.connected
                        title: qsTr("Connection details")
                        iconName: "info"
                        collapsed: root.detailsCollapsed
                        contentSpacing: 10
                        onToggleRequested: root.toggleDetailsCollapsed()

                        GridLayout {
                            Layout.fillWidth: true
                            columns: 2
                            columnSpacing: 12
                            rowSpacing: 10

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
                                visible: Network.ipPrefix.length > 0
                                Layout.columnSpan: 2
                                label: qsTr("Subnet prefix")
                                value: `/${Network.ipPrefix}`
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

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 1
                            color: Appearance.colors.colOutlineVariant
                        }

                        GridLayout {
                            Layout.fillWidth: true
                            columns: 3
                            columnSpacing: 12
                            rowSpacing: 10

                            StatCell {
                                label: qsTr("Packet loss")
                                value: root.formatPacketLoss()
                                valueColor: root.hasPingSamples && root.packetLoss > 0
                                    ? Appearance.m3colors.m3error
                                    : Appearance.colors.colOnLayer2
                            }
                            StatCell {
                                label: qsTr("Downloaded")
                                value: root.formatBytes(root.rxBytes)
                            }
                            StatCell {
                                label: qsTr("Uploaded")
                                value: root.formatBytes(root.txBytes)
                            }
                        }
                    }

                    // Wired: title + content row like Wi-Fi; only collapsible
                    // when more than one wired device exists.
                    CollapsibleSectionCard {
                        id: wiredCard
                        visible: Network.ethernetAvailable && Network.networkingEnabled
                        title: qsTr("Wired")
                        iconName: "lan"
                        collapsible: Network.wiredDevices.length > 1
                        collapsed: root.wiredCollapsed
                        previewHidden: root.wiredTitleOnly
                        contentSpacing: 2
                        onToggleRequested: root.toggleWiredCollapsed()

                        collapsedPreview: Repeater {
                            model: Network.connectedWiredDevices

                            WiredRow {
                                required property var modelData
                                deviceInfo: modelData
                                Layout.fillWidth: true
                            }
                        }

                        Repeater {
                            model: Network.wiredDevices

                            WiredRow {
                                required property var modelData
                                deviceInfo: modelData
                                Layout.fillWidth: true
                            }
                        }
                    }

                    // Wi-Fi
                    CollapsibleSectionCard {
                        id: wifiCard
                        visible: Network.networkingEnabled
                            && (Network.wifiAvailable || Network.wifiNetworks.length > 0)
                        title: qsTr("Wi-Fi")
                        iconName: "wifi"
                        collapsed: root.wifiCollapsed
                        contentSpacing: 4
                        onToggleRequested: root.toggleWifiCollapsed()

                        headerActions: StyledSwitch {
                            checked: Network.wifiEnabled
                            enabled: Network.wifiAvailable && !Network.wifiPending
                            opacity: enabled ? 1 : 0.55
                            onClicked: Network.enableWifi(!Network.wifiEnabled)
                        }

                        collapsedPreview: Repeater {
                            model: Network.activeWifiNetwork ? [Network.activeWifiNetwork] : []

                            WifiRow {
                                required property var modelData
                                network: modelData
                                Layout.fillWidth: true
                            }
                        }

                        StyledText {
                            id: wifiOffText
                            Layout.fillWidth: true
                            visible: !Network.wifiEnabled
                            font.pixelSize: Appearance.font.pixelSize.small
                            color: Appearance.colors.colSubtext
                            text: qsTr("Wi-Fi is turned off.")
                        }

                        StyledText {
                            id: wifiEmptyText
                            Layout.fillWidth: true
                            visible: Network.wifiEnabled && Network.wifiNetworks.length === 0
                            font.pixelSize: Appearance.font.pixelSize.small
                            color: Appearance.colors.colSubtext
                            text: Network.wifiScanning ? qsTr("Scanning...") : qsTr("No networks found.")
                        }

                        ListView {
                            id: wifiList
                            visible: Network.wifiEnabled && Network.wifiNetworks.length > 0
                            Layout.fillWidth: true
                            Layout.preferredHeight: visible
                                ? Math.min(contentHeight, Math.max(0, root.wifiListMaxHeight))
                                : 0
                            clip: true
                            spacing: 2
                            boundsBehavior: Flickable.StopAtBounds
                            interactive: contentHeight > height + 0.5
                            model: Network.wifiNetworks
                            ScrollBar.vertical: ScrollBar {
                                policy: ScrollBar.AsNeeded
                            }

                            delegate: WifiRow {
                                required property var modelData
                                width: ListView.view.width
                                height: implicitHeight
                                network: modelData
                            }
                        }
                    }

                    // Speed test: auto-runs when the panel opens. The body has a
                    // fixed height so running/done/error never resize the card.
                    CollapsibleSectionCard {
                        visible: Network.connected
                        title: qsTr("Speed test")
                        iconName: "speed"
                        collapsible: false
                        contentSpacing: 0

                        headerActions: RippleButton {
                            implicitWidth: 30
                            implicitHeight: 30
                            buttonRadius: Appearance.rounding.full
                            enabled: !root.speedtestRunning
                            opacity: enabled ? 1 : 0.55
                            colBackground: Appearance.colors.colLayer3Hover
                            colBackgroundHover: Appearance.colors.colLayer3Active
                            colRipple: Appearance.colors.colLayer3Active
                            onClicked: root.runSpeedtest()

                            contentItem: MaterialSymbol {
                                text: root.speedtestRunning ? "hourglass_top" : "play_arrow"
                                iconSize: Appearance.font.pixelSize.larger
                                horizontalAlignment: Text.AlignHCenter
                                color: Appearance.colors.colOnLayer1
                            }

                        }

                        Item {
                            id: speedtestBody
                            readonly property real bodyHeight: 46
                            Layout.fillWidth: true
                            Layout.preferredHeight: bodyHeight

                            Row {
                                id: speedtestResults
                                anchors.fill: parent
                                spacing: 16
                                visible: root.speedtestPhase === "done"

                                SpeedResult {
                                    width: (speedtestResults.width - speedtestResults.spacing) / 2
                                    height: speedtestResults.height
                                    iconName: "download"
                                    label: qsTr("Download")
                                    value: root.speedtestDownload
                                }
                                SpeedResult {
                                    width: (speedtestResults.width - speedtestResults.spacing) / 2
                                    height: speedtestResults.height
                                    iconName: "upload"
                                    label: qsTr("Upload")
                                    value: root.speedtestUpload
                                }
                            }

                            Rectangle {
                                id: speedtestBar
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                height: 6
                                radius: height / 2
                                clip: true
                                visible: root.speedtestRunning
                                color: ColorUtils.transparentize(Appearance.colors.colSecondaryContainer, 0.7)

                                Rectangle {
                                    id: speedtestFill
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    height: parent.height
                                    width: 0
                                    radius: height / 2
                                    color: Appearance.colors.colAccent

                                    NumberAnimation on width {
                                        running: root.speedtestRunning
                                        from: 0
                                        to: speedtestBar.width
                                        duration: 1400
                                        loops: Animation.Infinite
                                        easing.type: Easing.InOutSine
                                    }
                                }
                            }

                            StyledText {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                visible: root.speedtestPhase === "error" && root.speedtestError.length > 0
                                wrapMode: Text.Wrap
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.m3colors.m3error
                                text: root.speedtestError
                            }
                        }
                    }
                }
            }
        }
    }

    component QuickStat: RowLayout {
        id: stat
        property string iconName: ""
        property string value: ""
        property bool copyable: false
        property color valueColor: Appearance.colors.colOnLayer1

        Layout.fillWidth: true
        spacing: 8

        MaterialSymbol {
            Layout.alignment: Qt.AlignVCenter
            text: stat.iconName
            iconSize: Appearance.font.pixelSize.small
            color: Appearance.colors.colSubtext
        }

        StyledText {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: stat.value.length > 0 ? stat.value : "—"
            font.pixelSize: Appearance.font.pixelSize.normal
            color: stat.valueColor
        }

        RippleButton {
            Layout.alignment: Qt.AlignVCenter
            visible: stat.copyable && stat.value.length > 0
            implicitWidth: 28
            implicitHeight: 28
            buttonRadius: Appearance.rounding.full
            onClicked: root.copyText(stat.value)

            contentItem: MaterialSymbol {
                anchors.centerIn: parent
                text: "content_copy"
                iconSize: Appearance.font.pixelSize.normal
                color: Appearance.colors.colSubtext
            }
        }
    }

    component SpeedResult: ColumnLayout {
        id: result
        property string iconName: ""
        property string label: ""
        property string value: ""

        spacing: 2

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                text: result.iconName
                iconSize: Appearance.font.pixelSize.small
                color: Appearance.colors.colSubtext
            }

            StyledText {
                Layout.fillWidth: true
                text: result.label
                font.pixelSize: Appearance.font.pixelSize.small
                color: Appearance.colors.colSubtext
            }
        }

        StyledText {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: result.value.length > 0 ? result.value : "—"
            font.pixelSize: Appearance.font.pixelSize.normal
            color: result.value.length > 0
                ? Appearance.colors.colOnLayer2
                : Appearance.colors.colSubtext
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

    component WiredRow: Rectangle {
        id: wiredRow
        required property var deviceInfo
        readonly property bool connected: !!deviceInfo?.connected
        readonly property bool connecting: Network.connectingWired
            && Network.connectingWiredDevice === deviceInfo?.device
        readonly property bool disconnecting: Network.disconnectingDevice === deviceInfo?.device
        readonly property bool busy: Network.connectingWired
            || Network.disconnectingDevice.length > 0

        implicitHeight: wiredLayout.implicitHeight + 14
        radius: Appearance.rounding.small
        color: connected ? Appearance.colors.colSecondaryContainer : "transparent"

        Behavior on color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }

        RowLayout {
            id: wiredLayout
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 8

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: wiredRow.connected
                        ? Appearance.colors.colOnSecondaryContainer
                        : Appearance.colors.colOnLayer2
                    text: {
                        const connection = String(wiredRow.deviceInfo?.connection ?? "");
                        if (connection.length > 0)
                            return connection;
                        if (Network.wiredDevices.length === 1
                                && Network.wiredProfiles.length > 0)
                            return Network.wiredProfiles[0];
                        return qsTr("Wired connection");
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: Appearance.colors.colSubtext
                    text: String(wiredRow.deviceInfo?.device ?? "")
                }
            }

            PanelPillButton {
                Layout.alignment: Qt.AlignVCenter
                active: wiredRow.connected
                enabled: Network.networkingEnabled && !wiredRow.busy
                    && String(wiredRow.deviceInfo?.device ?? "").length > 0
                label: wiredRow.connecting
                    ? qsTr("Connecting...")
                    : wiredRow.disconnecting
                        ? qsTr("Disconnecting...")
                        : wiredRow.connected
                            ? qsTr("Disconnect")
                            : qsTr("Connect")
                onClicked: {
                    const device = String(wiredRow.deviceInfo?.device ?? "");
                    if (device.length === 0)
                        return;
                    if (wiredRow.connected)
                        Network.disconnectDevice(device);
                    else
                        Network.connectWiredDevice(device);
                }
            }
        }
    }

    component WifiRow: Rectangle {
        id: wifiRow
        required property var network
        readonly property bool active: !!network.active
        readonly property bool secured: (network.security ?? "").length > 0
        readonly property bool saved: Network.isSavedNetwork(network.ssid)
        readonly property bool prompting: root.promptSsid === network.ssid
        readonly property bool connecting: Network.wifiConnecting && Network.connectingSsid === network.ssid
        readonly property bool disconnecting: wifiRow.active
            && Network.disconnectingDevice === Network.wifiDevice
        readonly property bool forgetting: Network.forgettingSsid === network.ssid
        readonly property bool pending: Network.wifiConnecting || Network.wifiPending
            || Network.disconnectingDevice.length > 0 || Network.forgettingSsid.length > 0
        readonly property bool hovered: rowHover.hovered
        readonly property bool clickEnabled: !wifiRow.active && !wifiRow.prompting
            && !wifiRow.pending && Network.wifiEnabled

        implicitHeight: rowColumn.implicitHeight + 14
        color: wifiRow.active
            ? Appearance.colors.colSecondaryContainer
            : (wifiRow.hovered && wifiRow.clickEnabled) || wifiRow.prompting
                ? Appearance.colors.colLayer2Hover
                : "transparent"
        radius: Appearance.rounding.small

        Behavior on color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }

        onPromptingChanged: {
            if (wifiRow.prompting) {
                passwordField.text = "";
                root.showPassword = false;
                Qt.callLater(() => passwordField.forceActiveFocus());
            }
        }

        HoverHandler {
            id: rowHover
        }

        MouseArea {
            anchors.fill: parent
            enabled: wifiRow.clickEnabled
            acceptedButtons: Qt.LeftButton
            cursorShape: wifiRow.clickEnabled ? Qt.PointingHandCursor : Qt.ArrowCursor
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
                    Layout.alignment: Qt.AlignVCenter
                    text: root.signalIcon(wifiRow.network.strength ?? 0)
                    iconSize: Appearance.font.pixelSize.larger
                    fill: wifiRow.active ? 1 : 0
                    color: wifiRow.active
                        ? Appearance.colors.colOnSecondaryContainer
                        : Appearance.colors.colAccent
                }

                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: wifiRow.active
                        ? Appearance.colors.colOnSecondaryContainer
                        : Appearance.colors.colOnLayer2
                    text: wifiRow.network.ssid
                }

                StyledText {
                    visible: wifiRow.connecting
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: Appearance.colors.colSubtext
                    text: qsTr("Connecting...")
                }

                MaterialSymbol {
                    Layout.alignment: Qt.AlignVCenter
                    visible: wifiRow.secured && !wifiRow.active && !wifiRow.connecting
                    text: "lock"
                    iconSize: Appearance.font.pixelSize.small
                    color: Appearance.colors.colSubtext
                }

                PanelPillButton {
                    Layout.alignment: Qt.AlignVCenter
                    visible: (wifiRow.active || wifiRow.saved) && !wifiRow.connecting
                    enabled: !wifiRow.pending && !wifiRow.prompting
                    active: wifiRow.active
                    label: wifiRow.forgetting ? qsTr("Forgetting...") : qsTr("Forget")
                    onClicked: root.forgetNetwork(wifiRow.network.ssid)
                }

                PanelPillButton {
                    Layout.alignment: Qt.AlignVCenter
                    visible: wifiRow.active && !wifiRow.connecting
                    enabled: !wifiRow.pending
                    active: true
                    label: wifiRow.disconnecting ? qsTr("Disconnecting...") : qsTr("Disconnect")
                    onClicked: Network.disconnectWifi()
                }
            }

            // Password prompt
            ColumnLayout {
                visible: wifiRow.prompting && !wifiRow.connecting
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
                            border.color: passwordField.activeFocus
                                ? Appearance.colors.colPrimary
                                : Appearance.colors.colOutlineVariant
                            color: "transparent"
                        }
                    }

                    RippleButton {
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        Layout.alignment: Qt.AlignVCenter
                        buttonRadius: Appearance.rounding.full
                        enabled: !Network.wifiConnecting
                        onClicked: root.showPassword = !root.showPassword

                        contentItem: MaterialSymbol {
                            text: root.showPassword ? "visibility_off" : "visibility"
                            iconSize: Appearance.font.pixelSize.normal
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            color: Appearance.colors.colOnLayer2
                        }
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: Network.lastError.length > 0
                    wrapMode: Text.Wrap
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: Appearance.m3colors.m3error
                    text: Network.lastError
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Item { Layout.fillWidth: true }

                    PanelPillButton {
                        label: qsTr("Cancel")
                        onClicked: root.closePrompt()
                    }
                    PanelPillButton {
                        label: Network.wifiConnecting ? qsTr("Connecting...") : qsTr("Connect")
                        enabled: !Network.wifiConnecting && root.password.length > 0
                        active: enabled
                        onClicked: root.submitPassword(wifiRow.network.ssid)
                    }
                }
            }
        }
    }
}
