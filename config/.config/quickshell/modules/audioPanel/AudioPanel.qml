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
import Quickshell.Widgets
import Quickshell.Services.Pipewire

Scope {
    id: root

    readonly property bool open: GlobalStates.activeRightSidebar === "audio"
    readonly property bool outputMuted: Audio.sink?.audio?.muted ?? false
    readonly property bool outputHasAudio: !!(Audio.sink?.audio)
    readonly property real outputVolume: Audio.sink?.audio?.volume ?? 0
    readonly property bool inputUntyped: !!Audio.source && !(Audio.source?.audio)
    readonly property bool inputHasAudio: !!(Audio.source?.audio) || inputUntyped
    readonly property bool inputMuted: Audio.source?.audio ? Audio.source.audio.muted : inputFallbackMuted
    readonly property real inputVolume: Audio.source?.audio ? Audio.source.audio.volume : inputFallbackVolume
    readonly property bool anyAudible: (outputHasAudio && !outputMuted) || (inputHasAudio && !inputMuted)
    property real inputFallbackVolume: 0
    property bool inputFallbackMuted: false

    readonly property var outputDevices: {
        return Pipewire.nodes.values.filter(node => {
            return !node.isStream && node.isSink && node.audio;
        });
    }
    readonly property var inputDevices: {
        return Pipewire.nodes.values.filter(node => {
            if (node.isStream || node.isSink || node.name === "quickshell")
                return false;
            const isCurrent = Pipewire.defaultAudioSource && Pipewire.defaultAudioSource.id === node.id;
            return !!node.audio || isCurrent;
        });
    }
    readonly property var appPwNodes: Pipewire.nodes.values.filter(node => {
        return node.isSink && node.isStream;
    });

    function volumeMood(volume: real, muted: bool): string {
        if (muted)
            return root.anyAudible ? qsTr("Output muted") : qsTr("Muted");
        const p = Math.round(volume * 100);
        if (p <= 0) return qsTr("Silenced");
        if (p >= 100) return qsTr("Concert hall");
        if (p >= 85) return qsTr("Party mode");
        if (p >= 70) return qsTr("Cranked up");
        if (p >= 50) return qsTr("Steady groove");
        if (p >= 30) return qsTr("Easy listening");
        if (p >= 15) return qsTr("Murmur");
        return qsTr("Whisper");
    }

    function setOutputMuted(muted: bool) {
        if (Audio.sink?.audio)
            Audio.sink.audio.muted = muted;
    }

    function setInputMuted(muted: bool) {
        if (Audio.source?.audio) {
            Audio.source.audio.muted = muted;
            return;
        }
        if (!root.inputUntyped)
            return;
        root.inputFallbackMuted = muted;
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_SOURCE@", muted ? "1" : "0"]);
    }

    function toggleOutputMute() {
        setOutputMuted(!root.outputMuted);
    }

    function toggleInputMute() {
        setInputMuted(!root.inputMuted);
    }

    function setInputVolume(value: real) {
        const volume = Math.max(0, Math.min(1, value));
        if (Audio.source?.audio) {
            Audio.source.audio.volume = volume;
            return;
        }
        if (!root.inputUntyped)
            return;
        root.inputFallbackVolume = volume;
        Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_SOURCE@", String(volume)]);
    }

    function refreshInputFallback() {
        if (!root.inputUntyped)
            return;
        inputVolumeRead.running = false;
        inputVolumeRead.running = true;
    }

    function toggleAllMuted() {
        const mute = root.anyAudible;
        setOutputMuted(mute);
        setInputMuted(mute);
    }

    function setOutputDevice(node) {
        if (!node)
            return;
        Pipewire.preferredDefaultAudioSink = node;
    }

    function setInputDevice(node) {
        if (!node)
            return;
        if (node.audio)
            Pipewire.preferredDefaultAudioSource = node;
        if (node.id !== undefined && node.id !== null)
            Quickshell.execDetached(["wpctl", "set-default", String(node.id)]);
    }

    function deviceLabel(node): string {
        if (!node)
            return qsTr("Unknown device");
        let label = node.nickname || node.description || node.name || qsTr("Unknown device");
        label = String(label);
        label = label.replace(/^Built-in Audio\s+/i, "");
        label = label.replace(/\s+(Output|Input)$/i, "");
        return label;
    }

    function deviceIcon(node, isInput: bool): string {
        if (!node)
            return isInput ? "mic" : "speaker";
        const blob = `${node.name ?? ""} ${node.description ?? ""} ${node.nickname ?? ""}`.toLowerCase();
        if (blob.includes("headphone") || blob.includes("headset") || blob.includes("earbud"))
            return "headphones";
        if (blob.includes("bluetooth"))
            return "bluetooth";
        if (blob.includes("hdmi") || blob.includes("display"))
            return "tv";
        if (blob.includes("webcam") || blob.includes("camera"))
            return "videocam";
        if (blob.includes("easy effects"))
            return isInput ? "tune" : "equalizer";
        return isInput ? "mic" : "speaker";
    }

    PwObjectTracker { objects: root.outputDevices }
    PwObjectTracker { objects: root.inputDevices }

    PwNodePeakMonitor {
        id: outputPeak
        node: Audio.sink
        enabled: root.open && !!Audio.sink
    }

    PwNodePeakMonitor {
        id: inputPeak
        node: Audio.source
        enabled: root.open && root.inputHasAudio && !root.inputUntyped && !!Audio.source
    }

    onInputUntypedChanged: {
        if (root.inputUntyped)
            root.refreshInputFallback();
    }

    Process {
        id: inputVolumeRead
        command: ["wpctl", "get-volume", "@DEFAULT_SOURCE@"]
        stdout: StdioCollector { id: inputVolumeReadStdout }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0 || !root.inputUntyped)
                return;
            const text = inputVolumeReadStdout.text;
            const match = text.match(/Volume:\s*([0-9.]+)/);
            if (match)
                root.inputFallbackVolume = Math.max(0, Math.min(1, parseFloat(match[1])));
            root.inputFallbackMuted = text.includes("[MUTED]");
        }
    }

    Timer {
        interval: 1500
        running: root.open && root.inputUntyped
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refreshInputFallback()
    }

    SidebarPanel {
        panelId: "audio"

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
                                text: root.outputMuted ? "volume_off" : "volume_up"
                                iconSize: 28
                                color: Appearance.colors.colOnSecondaryContainer
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            StyledText {
                                text: qsTr("Audio")
                                font.family: Appearance.font.family.title
                                font.pixelSize: Appearance.font.pixelSize.huge
                                color: Appearance.colors.colOnLayer0
                            }

                            StyledText {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: root.volumeMood(root.outputVolume, root.outputMuted).toUpperCase()
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                font.letterSpacing: 1.0
                                color: Appearance.colors.colSubtext
                            }
                        }

                        StyledSwitch {
                            Layout.alignment: Qt.AlignVCenter
                            checked: root.anyAudible
                            onClicked: root.toggleAllMuted()
                        }
                    }

                    // Output
                    SectionCard {
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                StyledText {
                                    Layout.fillWidth: true
                                    font.pixelSize: Appearance.font.pixelSize.large
                                    color: Appearance.colors.colOnLayer1
                                    text: qsTr("Output")
                                }
                                StyledText {
                                    font.pixelSize: Appearance.font.pixelSize.small
                                    color: Appearance.colors.colSubtext
                                    text: `${Math.round(root.outputVolume * 100)}%`
                                }
                            }

                            LevelMeter {
                                value: outputPeak.peak
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                RippleButton {
                                    Layout.preferredWidth: 28
                                    Layout.preferredHeight: 28
                                    buttonRadius: 14
                                    onClicked: root.toggleOutputMute()

                                    contentItem: MaterialSymbol {
                                        anchors.centerIn: parent
                                        text: root.outputMuted ? "volume_off" : "volume_up"
                                        iconSize: Appearance.font.pixelSize.large
                                        color: root.outputMuted ? Appearance.colors.colOnLayer1Inactive : Appearance.colors.colOnLayer1
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                    StyledToolTip {
                                        content: root.outputMuted ? qsTr("Unmute") : qsTr("Mute")
                                    }
                                }

                                StyledSlider {
                                    Layout.fillWidth: true
                                    scale: 0.85
                                    value: root.outputVolume
                                    enabled: root.outputHasAudio && !root.outputMuted
                                    opacity: root.outputMuted ? 0.5 : 1.0
                                    onValueChanged: {
                                        if (Audio.sink?.audio)
                                            Audio.sink.audio.volume = value;
                                    }
                                }
                            }

                            StyledText {
                                visible: root.outputDevices.length === 0
                                Layout.topMargin: 4
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.colors.colSubtext
                                text: qsTr("No output devices")
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                Layout.topMargin: 2

                                Repeater {
                                    model: root.outputDevices
                                    DeviceRow {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        node: modelData
                                        isInput: false
                                    }
                                }
                            }
                        }
                    }

                    // Input
                    SectionCard {
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                StyledText {
                                    Layout.fillWidth: true
                                    font.pixelSize: Appearance.font.pixelSize.large
                                    color: Appearance.colors.colOnLayer1
                                    text: qsTr("Input")
                                }
                                StyledText {
                                    font.pixelSize: Appearance.font.pixelSize.small
                                    color: Appearance.colors.colSubtext
                                    text: `${Math.round(root.inputVolume * 100)}%`
                                }
                            }

                            LevelMeter {
                                value: inputPeak.peak
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                RippleButton {
                                    Layout.preferredWidth: 28
                                    Layout.preferredHeight: 28
                                    buttonRadius: 14
                                    onClicked: root.toggleInputMute()

                                    contentItem: MaterialSymbol {
                                        anchors.centerIn: parent
                                        text: root.inputMuted ? "mic_off" : "mic"
                                        iconSize: Appearance.font.pixelSize.large
                                        color: root.inputMuted ? Appearance.colors.colOnLayer1Inactive : Appearance.colors.colOnLayer1
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                    StyledToolTip {
                                        content: root.inputMuted ? qsTr("Unmute microphone") : qsTr("Mute microphone")
                                    }
                                }

                                StyledSlider {
                                    Layout.fillWidth: true
                                    scale: 0.85
                                    value: root.inputVolume
                                    enabled: root.inputHasAudio && !root.inputMuted
                                    opacity: root.inputMuted ? 0.5 : 1.0
                                    onMoved: root.setInputVolume(value)
                                }
                            }

                            StyledText {
                                visible: root.inputDevices.length === 0
                                Layout.topMargin: 4
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.colors.colSubtext
                                text: qsTr("No input devices")
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                Layout.topMargin: 2

                                Repeater {
                                    model: root.inputDevices
                                    DeviceRow {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        node: modelData
                                        isInput: true
                                    }
                                }
                            }
                        }
                    }

                    // Per-app mixer
                    SectionCard {
                        fillColor: Appearance.colors.colLayer2

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                StyledText {
                                    Layout.fillWidth: true
                                    font.pixelSize: Appearance.font.pixelSize.large
                                    color: Appearance.colors.colOnLayer1
                                    text: qsTr("Applications")
                                }
                                StyledText {
                                    font.pixelSize: Appearance.font.pixelSize.small
                                    color: Appearance.colors.colSubtext
                                    text: `${root.appPwNodes.length}`
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4

                                Repeater {
                                    model: root.appPwNodes

                                    VolumeMixerEntry {
                                        Layout.fillWidth: true
                                        required property var modelData
                                        node: modelData
                                    }
                                }
                            }

                            ColumnLayout {
                                visible: root.appPwNodes.length === 0
                                Layout.fillWidth: true
                                Layout.topMargin: 8
                                Layout.bottomMargin: 8
                                spacing: 5

                                MaterialSymbol {
                                    Layout.alignment: Qt.AlignHCenter
                                    iconSize: 45
                                    color: Appearance.colors.colSubtext
                                    text: "brand_awareness"
                                }
                                StyledText {
                                    Layout.alignment: Qt.AlignHCenter
                                    font.pixelSize: Appearance.font.pixelSize.normal
                                    color: Appearance.colors.colSubtext
                                    horizontalAlignment: Text.AlignHCenter
                                    text: qsTr("No applications playing audio")
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    component SectionCard: Rectangle {
        id: card
        property color fillColor: Appearance.colors.colLayer1
        Layout.fillWidth: true
        implicitHeight: cardColumn.implicitHeight + 24
        color: fillColor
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

    component LevelMeter: Item {
        id: meter
        property real value: 0

        Layout.fillWidth: true
        Layout.preferredHeight: 4
        visible: true

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: ColorUtils.transparentize(Appearance.colors.colSecondaryContainer, 0.7)

            Rectangle {
                height: parent.height
                radius: height / 2
                width: parent.width * Math.max(0, Math.min(1, meter.value))
                color: Appearance.colors.colSecondaryContainer

                Behavior on width {
                    NumberAnimation { duration: 60 }
                }
            }
        }
    }

    component DeviceRow: Rectangle {
        id: row
        required property var node
        property bool isInput: false

        readonly property bool active: {
            if (!row.node)
                return false;
            const current = row.isInput ? Pipewire.defaultAudioSource : Pipewire.defaultAudioSink;
            return current !== null && current !== undefined && current.id === row.node.id;
        }
        readonly property bool hovered: rowMouse.containsMouse

        implicitHeight: rowContent.implicitHeight + 14
        radius: Appearance.rounding.small
        color: active ? Appearance.colors.colSecondaryContainer
            : (hovered ? Appearance.colors.colLayer2Hover : Appearance.colors.colLayer2)

        Behavior on color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }

        RowLayout {
            id: rowContent
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 8

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                text: root.deviceIcon(row.node, row.isInput)
                iconSize: Appearance.font.pixelSize.larger
                color: row.active ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer2
            }

            StyledText {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                elide: Text.ElideRight
                font.pixelSize: Appearance.font.pixelSize.small
                font.weight: row.active ? Font.DemiBold : Font.Normal
                color: row.active ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer2
                text: root.deviceLabel(row.node)
            }

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                visible: row.active
                text: "check"
                iconSize: Appearance.font.pixelSize.normal
                color: Appearance.colors.colOnSecondaryContainer
            }
        }

        MouseArea {
            id: rowMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (row.isInput)
                    root.setInputDevice(row.node);
                else
                    root.setOutputDevice(row.node);
            }
        }
    }
}
