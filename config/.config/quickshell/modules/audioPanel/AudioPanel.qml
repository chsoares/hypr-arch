import "root:/"
import "root:/services"
import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/modules/common/functions/color_utils.js" as ColorUtils
import "root:/modules/common/functions/file_utils.js" as FileUtils
import "root:/modules/mediaControls"
import "root:/modules/sidebar"
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire

Scope {
    id: root

    readonly property bool open: GlobalStates.activeRightSidebar === "audio"
    readonly property bool outputMuted: Audio.sink?.audio?.muted ?? false
    readonly property bool outputHasAudio: !!(Audio.sink?.audio)
    readonly property real outputVolume: Audio.sink?.audio?.volume ?? 0
    readonly property bool inputUntyped: Audio.sourceUntyped
    readonly property bool inputHasAudio: Audio.sourceHasAudio
    readonly property bool inputMuted: Audio.sourceMuted
    readonly property real inputVolume: Audio.sourceVolume
    readonly property bool anyAudible: (outputHasAudio && !outputMuted) || (inputHasAudio && !inputMuted)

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
    readonly property bool hasPlasmaIntegration: false
    readonly property var meaningfulPlayers: {
        const realPlayers = (Mpris.players.values ?? []).filter(player => isRealPlayer(player));
        return filterDuplicatePlayers(realPlayers);
    }
    property list<real> visualizerPoints: []

    readonly property bool appsCollapsed: Persistent.states.sidebar.audio.appsCollapsed
    readonly property bool mediaCollapsed: Persistent.states.sidebar.audio.mediaCollapsed
    property bool outputListManuallyExpanded: false
    property bool inputListManuallyExpanded: false
    property bool hasSavedMuteState: false
    property bool savedOutputMuted: false
    property bool savedInputMuted: false
    readonly property var selectedOutputDevice: {
        const current = Pipewire.defaultAudioSink;
        if (!current) return null;
        return root.outputDevices.find(node => node.id === current.id) ?? current;
    }
    readonly property var selectedInputDevice: {
        const current = Pipewire.defaultAudioSource;
        if (!current) return null;
        return root.inputDevices.find(node => node.id === current.id) ?? current;
    }
    readonly property int playerCount: meaningfulPlayers.length
    function toggleAppsCollapsed() {
        Persistent.states.sidebar.audio.appsCollapsed = !Persistent.states.sidebar.audio.appsCollapsed;
    }
    function toggleMediaCollapsed() {
        Persistent.states.sidebar.audio.mediaCollapsed = !Persistent.states.sidebar.audio.mediaCollapsed;
    }
    readonly property real playersSpacing: 10
    readonly property real mediaAvailableHeight: Math.max(0, flickable.height - (
        heroRow.implicitHeight + outputCard.implicitHeight + inputCard.implicitHeight + appsCard.implicitHeight
        + contentColumn.spacing * 4 + 16
    ))
    readonly property real minMediaPlayerHeight: 92
    readonly property real expandedOutputCardHeight: 24
        + outputHeaderRow.implicitHeight + 8 + 4 + 8 + outputSliderRow.implicitHeight
        + 8 + outputSelector.collapsedHeight + outputSelector.expandedExtraHeight
    readonly property real expandedInputCardHeight: 24
        + inputHeaderRow.implicitHeight + 8 + 4 + 8 + inputSliderRow.implicitHeight
        + 8 + inputSelector.collapsedHeight + inputSelector.expandedExtraHeight
    readonly property real minMediaCardHeight: {
        if (playerCount <= 0)
            return 0;
        if (mediaCollapsed)
            return 24 + mediaCard.headerHeight;
        return 24 + 8 + mediaCard.headerHeight + playersSpacing * (playerCount - 1) + playerCount * minMediaPlayerHeight;
    }
    readonly property real expandedListsRequiredHeight: heroRow.implicitHeight
        + expandedOutputCardHeight + expandedInputCardHeight + appsCard.implicitHeight
        + minMediaCardHeight + contentColumn.spacing * (playerCount > 0 ? 4 : 3) + 16
    readonly property bool listsAutoExpanded: expandedListsRequiredHeight <= flickable.height
    readonly property real playerHeight: {
        if (playerCount <= 0 || mediaCollapsed)
            return 0;
        const chrome = 24 + 8 + mediaCard.headerHeight + playersSpacing * (playerCount - 1);
        const perPlayer = (mediaAvailableHeight - chrome) / playerCount;
        return Math.max(92, Math.min(150, perPlayer));
    }

    function isRealPlayer(player) {
        return (
            !(hasPlasmaIntegration && player.dbusName?.startsWith('org.mpris.MediaPlayer2.firefox')) &&
            !(hasPlasmaIntegration && player.dbusName?.startsWith('org.mpris.MediaPlayer2.chromium')) &&
            !player.dbusName?.startsWith('org.mpris.MediaPlayer2.playerctld') &&
            !(player.dbusName?.endsWith('.mpd') && !player.dbusName?.endsWith('MediaPlayer2.mpd'))
        );
    }

    function filterDuplicatePlayers(players) {
        let filtered = [];
        let used = new Set();
        for (let i = 0; i < players.length; ++i) {
            if (used.has(i)) continue;
            const p1 = players[i];
            const group = [i];
            for (let j = i + 1; j < players.length; ++j) {
                const p2 = players[j];
                const titlesMatch = p1.trackTitle && p2.trackTitle &&
                    (p1.trackTitle.includes(p2.trackTitle) || p2.trackTitle.includes(p1.trackTitle));
                const progressMatch = Math.abs((p1.position ?? 0) - (p2.position ?? 0)) <= 2 &&
                    Math.abs((p1.length ?? 0) - (p2.length ?? 0)) <= 2;
                if (titlesMatch || progressMatch)
                    group.push(j);
            }
            let chosenIdx = group.find(idx => players[idx].trackArtUrl && players[idx].trackArtUrl.length > 0);
            if (chosenIdx === undefined)
                chosenIdx = group[0];
            filtered.push(players[chosenIdx]);
            group.forEach(idx => used.add(idx));
        }
        return filtered;
    }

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
        Audio.setSourceMuted(muted);
    }

    function forgetGlobalMuteMemory() {
        root.hasSavedMuteState = false;
    }

    function toggleOutputMute() {
        root.forgetGlobalMuteMemory();
        setOutputMuted(!root.outputMuted);
    }

    function toggleInputMute() {
        root.forgetGlobalMuteMemory();
        setInputMuted(!root.inputMuted);
    }

    function setInputVolume(value: real) {
        Audio.setSourceVolume(value);
    }

    function toggleAllMuted() {
        if (root.anyAudible) {
            root.savedOutputMuted = root.outputMuted;
            root.savedInputMuted = root.inputMuted;
            root.hasSavedMuteState = true;
            setOutputMuted(true);
            setInputMuted(true);
            return;
        }
        if (root.hasSavedMuteState) {
            const outputWasMuted = root.savedOutputMuted;
            const inputWasMuted = root.savedInputMuted;
            root.hasSavedMuteState = false;
            setOutputMuted(outputWasMuted);
            setInputMuted(inputWasMuted);
            return;
        }
        setOutputMuted(false);
        setInputMuted(false);
    }

    function setOutputDevice(node) {
        if (!node)
            return;
        Pipewire.preferredDefaultAudioSink = node;
        root.outputListManuallyExpanded = false;
    }

    function setInputDevice(node) {
        if (!node)
            return;
        if (node.audio)
            Pipewire.preferredDefaultAudioSource = node;
        if (node.id !== undefined && node.id !== null)
            Quickshell.execDetached(["wpctl", "set-default", String(node.id)]);
        root.inputListManuallyExpanded = false;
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


    Process {
        id: cavaProc
        running: root.open && root.meaningfulPlayers.length > 0
        onRunningChanged: {
            if (!cavaProc.running)
                root.visualizerPoints = [];
        }
        command: ["cava", "-p", `${FileUtils.trimFileProtocol(Directories.config)}/quickshell/scripts/cava/raw_output_config.txt`]
        stdout: SplitParser {
            onRead: data => {
                let points = data.split(";").map(p => parseFloat(p.trim())).filter(p => !isNaN(p));
                root.visualizerPoints = points;
            }
        }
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

                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                }

                ColumnLayout {
                    id: contentColumn
                    width: flickable.width
                    spacing: 12

                    // Hero
                    RowLayout {
                        id: heroRow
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
                        id: outputCard
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            RowLayout {
                                id: outputHeaderRow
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
                                id: outputSliderRow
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

                            DeviceSelector {
                                id: outputSelector
                                Layout.fillWidth: true
                                devices: root.outputDevices
                                selectedDevice: root.selectedOutputDevice
                                isInput: false
                                autoExpanded: root.listsAutoExpanded
                                expanded: root.listsAutoExpanded || root.outputListManuallyExpanded
                                onToggleRequested: {
                                    if (!root.listsAutoExpanded)
                                        root.outputListManuallyExpanded = !root.outputListManuallyExpanded;
                                }
                            }
                        }
                    }

                    // Input
                    SectionCard {
                        id: inputCard
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            RowLayout {
                                id: inputHeaderRow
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
                                id: inputSliderRow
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

                            DeviceSelector {
                                id: inputSelector
                                Layout.fillWidth: true
                                devices: root.inputDevices
                                selectedDevice: root.selectedInputDevice
                                isInput: true
                                autoExpanded: root.listsAutoExpanded
                                expanded: root.listsAutoExpanded || root.inputListManuallyExpanded
                                onToggleRequested: {
                                    if (!root.listsAutoExpanded)
                                        root.inputListManuallyExpanded = !root.inputListManuallyExpanded;
                                }
                            }
                        }
                    }

                    // Per-app mixer
                    CollapsibleSectionCard {
                        id: appsCard
                        title: qsTr("Applications")
                        iconName: "apps"
                        collapsed: root.appsCollapsed
                        contentSpacing: 4
                        onToggleRequested: root.toggleAppsCollapsed()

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

                    // Media players
                    CollapsibleSectionCard {
                        id: mediaCard
                        visible: root.playerCount > 0
                        title: qsTr("Media")
                        iconName: "music_note"
                        collapsed: root.mediaCollapsed
                        contentSpacing: root.playersSpacing
                        onToggleRequested: root.toggleMediaCollapsed()

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: root.playersSpacing

                            Repeater {
                                model: root.meaningfulPlayers

                                PlayerControl {
                                    required property MprisPlayer modelData
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: root.playerHeight
                                    player: modelData
                                    embedded: true
                                    visualizerPoints: root.visualizerPoints
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    component CollapsibleSectionCard: Rectangle {
        id: card
        property string title: ""
        property string iconName: ""
        property bool collapsed: false
        property real contentSpacing: 4
        readonly property real headerHeight: headerRow.implicitHeight
        readonly property real contentHeight: contentColumn.implicitHeight
        signal toggleRequested()
        default property alias content: contentColumn.data

        Layout.fillWidth: true
        color: Appearance.colors.colLayer2
        radius: Appearance.rounding.normal
        clip: true
        implicitHeight: 24 + headerHeight + (collapsed ? 0 : 8 + contentHeight)

        Behavior on implicitHeight {
            NumberAnimation {
                duration: Appearance.animation.elementMove.duration
                easing.type: Appearance.animation.elementMove.type
                easing.bezierCurve: Appearance.animation.elementMove.bezierCurve
            }
        }

        RowLayout {
            id: headerRow
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                topMargin: 12
                leftMargin: 12
                rightMargin: 12
            }
            spacing: 8

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                visible: card.iconName.length > 0
                text: card.iconName
                iconSize: Appearance.font.pixelSize.larger
                color: Appearance.colors.colOnLayer1
            }

            StyledText {
                Layout.fillWidth: true
                font.pixelSize: Appearance.font.pixelSize.large
                color: Appearance.colors.colOnLayer1
                text: card.title
            }

            RippleButton {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 30
                implicitHeight: 30
                buttonRadius: Appearance.rounding.full
                colBackground: Appearance.colors.colLayer3Hover
                colBackgroundHover: Appearance.colors.colLayer3Active
                colRipple: Appearance.colors.colLayer3Active
                onClicked: card.toggleRequested()

                contentItem: MaterialSymbol {
                    text: card.collapsed ? "keyboard_arrow_up" : "keyboard_arrow_down"
                    iconSize: Appearance.font.pixelSize.larger
                    horizontalAlignment: Text.AlignHCenter
                    color: Appearance.colors.colOnLayer1
                }
            }
        }

        Item {
            id: contentArea
            anchors {
                top: headerRow.bottom
                topMargin: 8
                left: parent.left
                right: parent.right
                leftMargin: 12
                rightMargin: 12
            }
            height: contentColumn.implicitHeight
            opacity: card.collapsed ? 0 : 1
            Behavior on opacity {
                NumberAnimation {
                    duration: Appearance.animation.elementMove.duration / 2
                    easing.type: Appearance.animation.elementMove.type
                    easing.bezierCurve: Appearance.animation.elementMove.bezierCurve
                }
            }

            ColumnLayout {
                id: contentColumn
                width: parent.width
                spacing: card.contentSpacing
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
                color: ColorUtils.mix(Appearance.colors.colPrimary, Appearance.colors.colLayer1, 0.5)

                Behavior on width {
                    NumberAnimation { duration: 60 }
                }
            }
        }
    }

    component DeviceSelector: Item {
        id: selector
        property var devices: []
        property var selectedDevice: null
        property bool isInput: false
        property bool expanded: false
        property bool autoExpanded: false
        signal toggleRequested()

        readonly property bool showPlus: canExpand && !autoExpanded && !expanded
        readonly property real collapsedHeight: selectedRow.height
        readonly property real expandedExtraHeight: 8 + listColumn.implicitHeight
        readonly property var otherDevices: {
            const currentId = selector.selectedDevice?.id;
            return (selector.devices ?? []).filter(node => !currentId || node.id !== currentId);
        }
        readonly property bool canExpand: otherDevices.length > 0
        readonly property bool isOpen: expanded && canExpand

        implicitHeight: collapsedHeight + (isOpen ? expandedExtraHeight : 0)
        clip: true

        Behavior on implicitHeight {
            NumberAnimation {
                duration: Appearance.animation.elementMove.duration
                easing.type: Appearance.animation.elementMove.type
                easing.bezierCurve: Appearance.animation.elementMove.bezierCurve
            }
        }

        Rectangle {
            id: selectedRow
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: selectedRowContent.implicitHeight + 14
            radius: Appearance.rounding.small
            color: Appearance.colors.colSecondaryContainer

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: (selector.canExpand && !selector.autoExpanded) ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: {
                    if (selector.canExpand && !selector.autoExpanded)
                        selector.toggleRequested();
                }
            }

            RowLayout {
                id: selectedRowContent
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                spacing: 8

                MaterialSymbol {
                    Layout.alignment: Qt.AlignVCenter
                    text: root.deviceIcon(selector.selectedDevice, selector.isInput)
                    iconSize: Appearance.font.pixelSize.larger
                    color: Appearance.colors.colOnSecondaryContainer
                }

                StyledText {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: Appearance.colors.colOnSecondaryContainer
                    text: selector.selectedDevice
                        ? root.deviceLabel(selector.selectedDevice)
                        : (selector.isInput ? qsTr("No input device") : qsTr("No output device"))
                }

                RippleButton {
                    Layout.alignment: Qt.AlignVCenter
                    visible: selector.showPlus
                    implicitWidth: 30
                    implicitHeight: 30
                    buttonRadius: Appearance.rounding.full
                    colBackground: Appearance.colors.colLayer1
                    colBackgroundHover: Appearance.colors.colLayer1Hover
                    colRipple: Appearance.colors.colLayer1Active
                    onClicked: selector.toggleRequested()

                    contentItem: MaterialSymbol {
                        text: "add"
                        iconSize: Appearance.font.pixelSize.larger
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        color: Appearance.colors.colOnLayer1
                    }
                }
            }
        }

        Item {
            id: expandedList
            anchors.top: selectedRow.bottom
            anchors.topMargin: 8
            anchors.left: parent.left
            anchors.right: parent.right
            height: listColumn.implicitHeight
            opacity: selector.isOpen ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Appearance.animation.elementMove.duration / 2
                    easing.type: Appearance.animation.elementMove.type
                    easing.bezierCurve: Appearance.animation.elementMove.bezierCurve
                }
            }

            ColumnLayout {
                id: listColumn
                width: parent.width
                spacing: 4

                Repeater {
                    model: selector.otherDevices

                    DeviceRow {
                        required property var modelData
                        Layout.fillWidth: true
                        node: modelData
                        isInput: selector.isInput
                    }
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
