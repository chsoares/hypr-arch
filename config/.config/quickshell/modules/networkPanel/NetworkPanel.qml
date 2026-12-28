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
    property bool speedtestRunning: false
    property string speedtestResult: ""
    property bool speedtestError: false

    function selectNetwork(network) {
        if (!network)
            return;
        if (network.active)
            return;
        if ((network.security ?? "").length > 0) {
            root.promptSsid = network.ssid;
            root.password = "";
        } else {
            Network.connectToWifi(network.ssid, "");
        }
    }

    function closePrompt() {
        root.promptSsid = "";
        root.password = "";
    }

    function submitPassword(ssid) {
        if (root.password.length === 0)
            return;
        Network.connectToWifi(ssid, root.password);
        root.closePrompt();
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

    Connections {
        target: GlobalStates
        function onActiveRightSidebarChanged() {
            if (root.open) {
                Network.refreshAll();
                root.closePrompt();
            }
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

                ColumnLayout {
                    id: contentColumn
                    width: flickable.width
                    spacing: 12

                    // Connection summary
                    SectionCard {
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                MaterialSymbol {
                                    text: Network.materialSymbol
                                    iconSize: 32
                                    color: Network.connected ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2

                                    StyledText {
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                        font.pixelSize: Appearance.font.pixelSize.large
                                        color: Appearance.colors.colOnLayer1
                                        text: Network.connected ? (Network.networkName.length > 0 ? Network.networkName : qsTr("Connected")) : qsTr("Not connected")
                                    }
                                    StyledText {
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                        font.pixelSize: Appearance.font.pixelSize.small
                                        color: Appearance.colors.colSubtext
                                        text: Network.activeType === "ethernet" ? qsTr("Wired connection")
                                            : Network.activeType === "wifi" ? qsTr("Wi-Fi connection")
                                            : Network.wifiEnabled ? qsTr("Wi-Fi enabled") : qsTr("Offline")
                                    }
                                }

                                RippleButton {
                                    Layout.preferredWidth: 30
                                    Layout.preferredHeight: 30
                                    buttonRadius: Appearance.rounding.full
                                    onClicked: Network.refreshAll()
                                    contentItem: MaterialSymbol {
                                        anchors.centerIn: parent
                                        text: "refresh"
                                        iconSize: Appearance.font.pixelSize.larger
                                        color: Appearance.colors.colOnLayer1
                                    }
                                    StyledToolTip {
                                        content: qsTr("Refresh network state")
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                PillButton {
                                    visible: Network.wifiAvailable
                                    iconName: Network.wifiEnabled ? "wifi" : "wifi_off"
                                    label: Network.wifiEnabled ? qsTr("Wi-Fi on") : qsTr("Wi-Fi off")
                                    active: Network.wifiEnabled
                                    onClicked: Network.toggleWifi()
                                }

                                PillButton {
                                    visible: Network.connected
                                    iconName: "link_off"
                                    label: qsTr("Disconnect")
                                    onClicked: Network.disconnectActive()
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
                        }
                    }

                    // Wi-Fi networks
                    SectionCard {
                        visible: Network.wifiAvailable || Network.wifiNetworks.length > 0

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                MaterialSymbol {
                                    text: "wifi"
                                    iconSize: Appearance.font.pixelSize.larger
                                    color: Appearance.colors.colOnLayer1
                                }
                                StyledText {
                                    Layout.fillWidth: true
                                    font.pixelSize: Appearance.font.pixelSize.large
                                    color: Appearance.colors.colOnLayer1
                                    text: qsTr("Wi-Fi")
                                }
                                StyledText {
                                    visible: Network.wifiScanning
                                    font.pixelSize: Appearance.font.pixelSize.small
                                    color: Appearance.colors.colSubtext
                                    text: qsTr("Scanning...")
                                }
                                RippleButton {
                                    visible: Network.wifiEnabled
                                    Layout.preferredWidth: 28
                                    Layout.preferredHeight: 28
                                    buttonRadius: 14
                                    onClicked: Network.rescanWifi()
                                    contentItem: MaterialSymbol {
                                        anchors.centerIn: parent
                                        text: "refresh"
                                        iconSize: Appearance.font.pixelSize.large
                                        color: Appearance.colors.colOnLayer1
                                    }
                                    StyledToolTip {
                                        content: qsTr("Scan for Wi-Fi networks")
                                    }
                                }
                            }

                            StyledText {
                                Layout.fillWidth: true
                                visible: !Network.wifiEnabled
                                Layout.topMargin: 4
                                Layout.bottomMargin: 4
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.colors.colSubtext
                                text: qsTr("Wi-Fi is turned off")
                            }

                            StyledText {
                                Layout.fillWidth: true
                                visible: Network.wifiEnabled && Network.wifiNetworks.length === 0
                                Layout.topMargin: 4
                                Layout.bottomMargin: 4
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.colors.colSubtext
                                text: Network.wifiScanning ? qsTr("Scanning...") : qsTr("No networks found")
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
                    }

                    // Connection details
                    SectionCard {
                        visible: Network.connected

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                MaterialSymbol {
                                    text: "info"
                                    iconSize: Appearance.font.pixelSize.larger
                                    color: Appearance.colors.colOnLayer1
                                }
                                StyledText {
                                    font.pixelSize: Appearance.font.pixelSize.large
                                    color: Appearance.colors.colOnLayer1
                                    text: qsTr("Connection details")
                                }
                            }

                            InfoRow {
                                label: qsTr("Interface")
                                value: `${Network.interfaceName}${Network.activeType.length > 0 ? ` (${Network.activeType})` : ""}`
                            }
                            InfoRow {
                                label: qsTr("IP address")
                                value: Network.ipAddress.length > 0 ? Network.ipAddress : "—"
                            }
                            InfoRow {
                                label: qsTr("Gateway")
                                value: Network.gateway.length > 0 ? Network.gateway : "—"
                            }
                            InfoRow {
                                label: qsTr("DNS")
                                value: Network.dnsServers.length > 0 ? Network.dnsServers.join(", ") : "—"
                            }
                            InfoRow {
                                label: qsTr("MAC address")
                                value: Network.macAddress.length > 0 ? Network.macAddress : "—"
                            }
                            InfoRow {
                                label: qsTr("Link speed")
                                visible: Network.linkSpeed.length > 0
                                value: `${Network.linkSpeed} Mbps`
                            }
                        }
                    }

                    // Quick speed test
                    SectionCard {
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                MaterialSymbol {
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
                                DialogButton {
                                    buttonText: root.speedtestRunning ? qsTr("Testing...") : qsTr("Run")
                                    enabled: !root.speedtestRunning
                                    onClicked: root.runSpeedtest()
                                }
                            }

                            StyledText {
                                Layout.fillWidth: true
                                visible: root.speedtestResult.length > 0
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: root.speedtestError ? Appearance.m3colors.m3error : Appearance.colors.colSubtext
                                text: root.speedtestResult.length > 0 ? `${qsTr("Download estimate:")} ${root.speedtestResult}` : ""
                            }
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

    component PillButton: RippleButton {
        id: button
        property string iconName: ""
        property string label: ""
        property bool active: false
        implicitHeight: 32
        implicitWidth: row.implicitWidth + 24
        buttonRadius: Appearance.rounding.full
        colBackground: active ? Appearance.colors.colSecondaryContainer : Appearance.colors.colLayer2
        colBackgroundHover: active ? Appearance.colors.colSecondaryContainerHover : Appearance.colors.colLayer2Hover
        colRipple: active ? Appearance.colors.colSecondaryContainerActive : Appearance.colors.colLayer2Active
        contentItem: RowLayout {
            id: row
            spacing: 6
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
            wrapMode: Text.Wrap
            font.pixelSize: Appearance.font.pixelSize.small
            color: Appearance.colors.colOnLayer1
            text: row.value
        }
    }

    component WifiRow: Rectangle {
        id: wifiRow
        required property var network
        readonly property bool prompting: root.promptSsid === network.ssid

        implicitHeight: rowColumn.implicitHeight + 16
        color: Appearance.colors.colLayer2
        radius: Appearance.rounding.small
        clip: true

        onPromptingChanged: {
            if (prompting) {
                passwordField.text = "";
                Qt.callLater(() => passwordField.forceActiveFocus());
            }
        }

        ColumnLayout {
            id: rowColumn
            anchors.fill: parent
            anchors.margins: 8
            spacing: 8

            Item {
                Layout.fillWidth: true
                implicitHeight: headerRow.implicitHeight

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: wifiRow.network.active ? Qt.ArrowCursor : Qt.PointingHandCursor
                    onClicked: root.selectNetwork(wifiRow.network)
                }

                RowLayout {
                    id: headerRow
                    anchors.fill: parent
                    spacing: 8

                    MaterialSymbol {
                        text: root.signalIcon(wifiRow.network.strength ?? 0)
                        iconSize: Appearance.font.pixelSize.larger
                        color: wifiRow.network.active ? Appearance.colors.colPrimary : Appearance.colors.colOnLayer2
                    }
                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        font.pixelSize: Appearance.font.pixelSize.normal
                        color: Appearance.colors.colOnLayer2
                        text: wifiRow.network.ssid
                    }
                    MaterialSymbol {
                        visible: (wifiRow.network.security ?? "").length > 0
                        text: wifiRow.network.active ? "check_circle" : "lock"
                        iconSize: Appearance.font.pixelSize.normal
                        color: wifiRow.network.active ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
                    }
                    StyledText {
                        visible: wifiRow.network.active
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.colors.colSubtext
                        text: `${wifiRow.network.strength ?? 0}%`
                    }
                    RippleButton {
                        visible: wifiRow.network.active
                        Layout.preferredWidth: 26
                        Layout.preferredHeight: 26
                        buttonRadius: 13
                        onClicked: Network.disconnectActive()
                        contentItem: MaterialSymbol {
                            anchors.centerIn: parent
                            text: "link_off"
                            iconSize: Appearance.font.pixelSize.normal
                            color: Appearance.colors.colOnLayer2
                        }
                        StyledToolTip {
                            content: qsTr("Disconnect")
                        }
                    }
                }
            }

            // Password prompt
            ColumnLayout {
                visible: wifiRow.prompting
                Layout.fillWidth: true
                spacing: 6

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 38
                    radius: Appearance.rounding.small
                    color: Appearance.colors.colLayer3

                    TextInput {
                        id: passwordField
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password
                        passwordCharacter: "•"
                        inputMethodHints: Qt.ImhSensitiveData
                        font.family: Appearance.font.family.main
                        font.pixelSize: Appearance.font.pixelSize.normal
                        color: Appearance.colors.colOnLayer3
                        selectByMouse: true
                        onTextChanged: {
                            if (wifiRow.prompting)
                                root.password = text;
                        }
                        onAccepted: root.submitPassword(wifiRow.network.ssid)
                    }

                    StyledText {
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        visible: passwordField.text.length === 0
                        font.pixelSize: Appearance.font.pixelSize.normal
                        color: Appearance.colors.colSubtext
                        text: qsTr("Password")
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Item { Layout.fillWidth: true }

                    DialogButton {
                        buttonText: qsTr("Cancel")
                        onClicked: root.closePrompt()
                    }
                    DialogButton {
                        buttonText: Network.wifiConnecting ? qsTr("Connecting...") : qsTr("Connect")
                        enabled: !Network.wifiConnecting && root.password.length > 0
                        onClicked: root.submitPassword(wifiRow.network.ssid)
                    }
                }
            }
        }
    }
}
