import "root:/"
import "root:/services"
import "root:/modules/common/"
import "root:/modules/common/widgets"
import "root:/modules/common/functions/color_utils.js" as ColorUtils
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower

Scope {
    id: bar

    readonly property int osdHideMouseMoveThreshold: 20
    property bool showBarBackground: {
        // If cornerStyle is 3 (Invisible), force background off
        if (Config.options.bar.cornerStyle === 3) {
            return false;
        }
        // Otherwise, use the showBackground setting
        return Config.options.bar.showBackground;
    }

    component VerticalBarSeparator: Rectangle {
        Layout.topMargin: Appearance.sizes.baseBarHeight / 3
        Layout.bottomMargin: Appearance.sizes.baseBarHeight / 3
        Layout.fillHeight: true
        implicitWidth: 1
        color: Appearance.colors.colOutlineVariant
    }

    Variants { // For each monitor
        model: {
            const screens = Quickshell.screens;
            const list = Config.options.bar.screenList;
            if (!list || list.length === 0)
                return screens;
            return screens.filter(screen => list.includes(screen.name));
        }

        PanelWindow { // Bar window
            id: barRoot
            required property ShellScreen modelData
            screen: modelData
            readonly property bool onPanelScreen: modelData.name === GlobalStates.panelScreenName

            Component.onCompleted: GlobalStates.registerBarWindow(barRoot)
            Component.onDestruction: GlobalStates.unregisterBarWindow(barRoot)

            property var brightnessMonitor: Brightness.getMonitorForScreen(modelData)
            property real useShortenedForm: (Appearance.sizes.barHellaShortenScreenWidthThreshold >= screen.width) ? 2 :
                (Appearance.sizes.barShortenScreenWidthThreshold >= screen.width) ? 1 : 0
            property bool isPrimaryMonitor: {
                // Se o modo multi-monitor não está ativado, todos os monitores mostram tudo
                const multiMonitorMode = Config.options.bar && Config.options.bar.multiMonitorMode;
                if (!multiMonitorMode) {
                    return true;
                }
                
                // Se não há configuração de monitor primário, use o primeiro monitor
                const primaryMonitor = Config.options.bar && Config.options.bar.primaryMonitor;
                if (!primaryMonitor || primaryMonitor === "") {
                    const allScreens = Quickshell.screens;
                    return allScreens.length > 0 && allScreens[0].name === screen.name;
                }
                return primaryMonitor === screen.name;
            }
            readonly property bool simplified: Config.options.bar.multiMonitorMode && !isPrimaryMonitor
            readonly property bool showMedia: Config.options.bar.media.enable && MprisController.isPlaying
            readonly property bool hasUtilButtons: {
                const buttons = Config.options.bar.utilButtons;
                return !!buttons && (buttons.showScreenSnip || buttons.showColorPicker
                    || buttons.showKeyboardToggle || buttons.showMicToggle || buttons.showDarkModeToggle);
            }

            WlrLayershell.namespace: "quickshell:bar"
            // Overlay keeps the bar above sidebar/overview dim; fullscreen is
            // handled by hiding the bar per monitor/workspace below (Overlay
            // itself would otherwise stay above a fullscreen window).
            WlrLayershell.layer: WlrLayer.Overlay
            readonly property var monitorData: (HyprlandData.monitors ?? []).find(
                monitor => monitor.name === modelData.name) ?? null
            readonly property bool fullscreenOnScreen: {
                const monitor = barRoot.monitorData;
                if (!monitor)
                    return false;
                const activeWorkspaceId = monitor.activeWorkspace?.id ?? -1;
                return (HyprlandData.windowList ?? []).some(win =>
                    Number(win.fullscreen ?? 0) >= 2
                    && win.monitor === monitor.id
                    && (win.workspace?.id ?? -1) === activeWorkspaceId);
            }
            visible: !barRoot.fullscreenOnScreen
            implicitHeight: Appearance.sizes.barHeight + Appearance.rounding.screenRounding
            exclusiveZone: Appearance.sizes.baseBarHeight + (Config.options.bar.cornerStyle === 1 ? Appearance.sizes.hyprlandGapsOut : 0)
            mask: Region {
                item: barContent
            }
            color: "transparent"

            anchors {
                top: !Config.options.bar.bottom
                bottom: Config.options.bar.bottom
                left: true
                right: true
            }

            Item { // Bar content region
                id: barContent
                anchors {
                    right: parent.right
                    left: parent.left
                    top: parent.top
                    bottom: undefined
                }
                implicitHeight: Appearance.sizes.barHeight
                height: Appearance.sizes.barHeight

                states: State {
                    name: "bottom"
                    when: Config.options.bar.bottom
                    AnchorChanges {
                        target: barContent
                        anchors {
                            right: parent.right
                            left: parent.left
                            top: undefined
                            bottom: parent.bottom
                        }
                    }
                }
                
                // Background shadow
                Loader {
                    active: showBarBackground && Config.options.bar.cornerStyle === 1
                    anchors.fill: barBackground
                    sourceComponent: StyledRectangularShadow {
                        anchors.fill: undefined // The loader's anchors act on this, and this should not have any anchor
                        target: barBackground
                    }
                }
                // Background
                Rectangle {
                    id: barBackground
                    anchors {
                        fill: parent
                        margins: Config.options.bar.cornerStyle === 1 ? (Appearance.sizes.hyprlandGapsOut) : 0 // idk why but +1 is needed
                    }
                    color: showBarBackground ? Appearance.colors.colLayer0 : "transparent"
                    radius: Config.options.bar.cornerStyle === 1 ? Appearance.rounding.windowRounding : 0
                }
                
                MouseArea { // Left side | scroll to change brightness
                    id: barLeftSideMouseArea
                    anchors.left: parent.left
                    implicitHeight: Appearance.sizes.baseBarHeight
                    height: Appearance.sizes.barHeight
                    width: (barRoot.width - middleSection.width) / 2
                    property bool hovered: false
                    property real lastScrollX: 0
                    property real lastScrollY: 0
                    property bool trackingScroll: false
                    acceptedButtons: Qt.LeftButton
                    hoverEnabled: true
                    propagateComposedEvents: true
                    onEntered: (event) => {
                        barLeftSideMouseArea.hovered = true
                    }
                    onExited: (event) => {
                        barLeftSideMouseArea.hovered = false
                        barLeftSideMouseArea.trackingScroll = false
                    }
                    onPressed: (event) => {
                        if (GlobalStates.sidebarRightOpen)
                            GlobalStates.closeRightSidebar();
                        if (GlobalStates.sidebarLeftOpen)
                            GlobalStates.closeLeftSidebar();
                    }
                    // Scroll to change brightness
                    WheelHandler {
                        onWheel: (event) => {
                            if (event.angleDelta.y < 0)
                                barRoot.brightnessMonitor.setBrightness(barRoot.brightnessMonitor.brightness - 0.05);
                            else if (event.angleDelta.y > 0)
                                barRoot.brightnessMonitor.setBrightness(barRoot.brightnessMonitor.brightness + 0.05);
                            // Store the mouse position and start tracking
                            barLeftSideMouseArea.lastScrollX = event.x;
                            barLeftSideMouseArea.lastScrollY = event.y;
                            barLeftSideMouseArea.trackingScroll = true;
                        }
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    }
                    onPositionChanged: (mouse) => {
                        if (barLeftSideMouseArea.trackingScroll) {
                            const dx = mouse.x - barLeftSideMouseArea.lastScrollX;
                            const dy = mouse.y - barLeftSideMouseArea.lastScrollY;
                            if (Math.sqrt(dx*dx + dy*dy) > osdHideMouseMoveThreshold) {
                                Hyprland.dispatch('hl.dsp.global("quickshell:osdBrightnessHide")')
                                barLeftSideMouseArea.trackingScroll = false;
                            }
                        }
                    }
                    Item {  // Left section
                        anchors.fill: parent
                        implicitHeight: leftSectionRowLayout.implicitHeight
                        implicitWidth: leftSectionRowLayout.implicitWidth

                        ScrollHint {
                            reveal: barLeftSideMouseArea.hovered
                            icon: "light_mode"
                            side: "left"
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            
                        }
                        
                        RowLayout { // Content
                            id: leftSectionRowLayout
                            anchors.fill: parent
                            spacing: 10

                            RippleButton { // Clickable ClockWidget with toggled highlight
                                Layout.leftMargin: Appearance.rounding.screenRounding - 2
                                Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                                implicitWidth: barClockWidget.implicitWidth + leftPadding + rightPadding
                                implicitHeight: Math.max(30, barClockWidget.implicitHeight)
                                leftPadding: 8
                                rightPadding: 8
                                topPadding: 0
                                bottomPadding: 0
                                buttonRadius: Math.min(implicitWidth, implicitHeight) / 3
                                toggled: GlobalStates.activeLeftSidebar === "clock" && barRoot.onPanelScreen
                                colBackground: ColorUtils.transparentize(Appearance.colors.colLayer1Hover, 1)
                                colBackgroundHover: Appearance.colors.colLayer1Hover
                                colRipple: Appearance.colors.colLayer1Active
                                colBackgroundToggled: Appearance.colors.colSecondaryContainer
                                colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
                                colRippleToggled: Appearance.colors.colSecondaryContainerActive
                                onClicked: GlobalStates.toggleLeftSidebar("clock")

                                contentItem: ClockWidget {
                                    id: barClockWidget
                                    showDate: (Config.options.bar.verbose && barRoot.useShortenedForm < 2)
                                }
                            }

                            Item { // Left widget slot | Counters over Media over Resources
                                id: leftWidgetSlot
                                readonly property bool countersShown: !barRoot.simplified
                                    && ((Stopwatch.showInBar && Stopwatch.running)
                                        || (CountdownTimer.running && CountdownTimer.showInBar)
                                        || (Pomodoro.running && Pomodoro.showInBar))
                                readonly property bool mediaShown: !barRoot.simplified && !countersShown && barRoot.showMedia
                                readonly property bool resourcesShown: !barRoot.simplified
                                    && (Config.options?.bar?.resources?.enable ?? true)
                                    && !countersShown
                                    && !barRoot.showMedia
                                    && resourcesWidget.anyConfigured
                                readonly property real countersWidth: timeCounters.implicitWidth
                                readonly property real mediaWidth: mediaLoader.item ? mediaLoader.item.implicitWidth : 0
                                readonly property real resourcesWidth: resourcesWidget.implicitWidth

                                Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                                Layout.rightMargin: Appearance.rounding.screenRounding
                                Layout.preferredWidth: implicitWidth
                                implicitWidth: countersShown ? countersWidth : (mediaShown ? mediaWidth : (resourcesShown ? resourcesWidth : 0))
                                implicitHeight: Appearance.sizes.barHeight

                                Behavior on implicitWidth {
                                    NumberAnimation {
                                        duration: Appearance.animation.elementMove.duration
                                        easing.type: Appearance.animation.elementMove.type
                                        easing.bezierCurve: Appearance.animation.elementMove.bezierCurve
                                    }
                                }

                                TimeCounters {
                                    id: timeCounters
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    opacity: leftWidgetSlot.countersShown ? 1 : 0
                                    visible: opacity > 0

                                    Behavior on opacity {
                                        NumberAnimation {
                                            duration: leftWidgetSlot.countersShown
                                                ? Appearance.animation.elementMoveEnter.duration
                                                : Appearance.animation.elementMoveExit.duration
                                            easing.type: leftWidgetSlot.countersShown
                                                ? Appearance.animation.elementMoveEnter.type
                                                : Appearance.animation.elementMoveExit.type
                                            easing.bezierCurve: leftWidgetSlot.countersShown
                                                ? Appearance.animation.elementMoveEnter.bezierCurve
                                                : Appearance.animation.elementMoveExit.bezierCurve
                                        }
                                    }
                                }

                                Resources {
                                    id: resourcesWidget
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    opacity: leftWidgetSlot.resourcesShown ? 1 : 0
                                    visible: opacity > 0

                                    Behavior on opacity {
                                        NumberAnimation {
                                            duration: leftWidgetSlot.resourcesShown
                                                ? Appearance.animation.elementMoveEnter.duration
                                                : Appearance.animation.elementMoveExit.duration
                                            easing.type: leftWidgetSlot.resourcesShown
                                                ? Appearance.animation.elementMoveEnter.type
                                                : Appearance.animation.elementMoveExit.type
                                            easing.bezierCurve: leftWidgetSlot.resourcesShown
                                                ? Appearance.animation.elementMoveEnter.bezierCurve
                                                : Appearance.animation.elementMoveExit.bezierCurve
                                        }
                                    }
                                }

                                Loader {
                                    id: mediaLoader
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    active: !barRoot.simplified && Config.options.bar.media.enable
                                    opacity: leftWidgetSlot.mediaShown ? 1 : 0
                                    visible: opacity > 0
                                    sourceComponent: Media {
                                        maxWidth: Math.max(80, barLeftSideMouseArea.width * 2 / 3 - barClockWidget.implicitWidth - Appearance.rounding.screenRounding - 10)
                                    }

                                    Behavior on opacity {
                                        NumberAnimation {
                                            duration: leftWidgetSlot.mediaShown
                                                ? Appearance.animation.elementMoveEnter.duration
                                                : Appearance.animation.elementMoveExit.duration
                                            easing.type: leftWidgetSlot.mediaShown
                                                ? Appearance.animation.elementMoveEnter.type
                                                : Appearance.animation.elementMoveExit.type
                                            easing.bezierCurve: leftWidgetSlot.mediaShown
                                                ? Appearance.animation.elementMoveEnter.bezierCurve
                                                : Appearance.animation.elementMoveExit.bezierCurve
                                        }
                                    }

                                    transform: Translate {
                                        x: leftWidgetSlot.mediaShown ? 0 : -10
                                        Behavior on x {
                                            NumberAnimation {
                                                duration: leftWidgetSlot.mediaShown
                                                    ? Appearance.animation.elementMoveEnter.duration
                                                    : Appearance.animation.elementMoveExit.duration
                                                easing.type: leftWidgetSlot.mediaShown
                                                    ? Appearance.animation.elementMoveEnter.type
                                                    : Appearance.animation.elementMoveExit.type
                                                easing.bezierCurve: leftWidgetSlot.mediaShown
                                                    ? Appearance.animation.elementMoveEnter.bezierCurve
                                                    : Appearance.animation.elementMoveExit.bezierCurve
                                            }
                                        }
                                    }
                                }
                            }

                            Item {
                                Layout.fillWidth: true
                            }
                        }
                    }
                }

                RowLayout { // Middle section
                    id: middleSection
                    anchors.centerIn: parent
                    spacing: Config.options?.bar.borderless ? 4 : 8

                    BarGroup {
                        id: middleCenterGroup
                        padding: workspacesWidget.widgetPadding
                        Layout.fillHeight: true
                        
                        Workspaces {
                            id: workspacesWidget
                            bar: barRoot
                            Layout.fillHeight: true
                            MouseArea { // Right-click to toggle overview
                                anchors.fill: parent
                                acceptedButtons: Qt.RightButton
                                
                                onPressed: (event) => {
                                    if (event.button === Qt.RightButton) {
                                        Hyprland.dispatch('hl.dsp.global("quickshell:overviewToggle")')
                                    }
                                }
                            }
                        }
                    }

                    VerticalBarSeparator {visible: Config.options?.bar.borderless && barRoot.isPrimaryMonitor && !barRoot.simplified && middleButtonsGroup.visible}

                    BarGroup {
                        id: middleButtonsGroup
                        visible: barRoot.isPrimaryMonitor && !barRoot.simplified && Config.options.bar.verbose && barRoot.useShortenedForm === 0 && barRoot.hasUtilButtons
                        Layout.fillHeight: true

                        UtilButtons {
                            Layout.alignment: Qt.AlignVCenter
                        }
                    }

                }

                MouseArea { // Right side | scroll to change volume
                    id: barRightSideMouseArea

                    anchors.right: parent.right
                    implicitHeight: Appearance.sizes.baseBarHeight
                    height: Appearance.sizes.barHeight
                    width: (barRoot.width - middleSection.width) / 2

                    property bool hovered: false
                    property real lastScrollX: 0
                    property real lastScrollY: 0
                    property bool trackingScroll: false
                    
                    acceptedButtons: Qt.LeftButton
                    hoverEnabled: true
                    propagateComposedEvents: true
                    onEntered: (event) => {
                        barRightSideMouseArea.hovered = true
                    }
                    onExited: (event) => {
                        barRightSideMouseArea.hovered = false
                        barRightSideMouseArea.trackingScroll = false
                    }
                    onPressed: (event) => {
                        if (event.button === Qt.RightButton) {
                            MprisController.activePlayer.next()
                        } else {
                            if (GlobalStates.sidebarRightOpen)
                                GlobalStates.closeRightSidebar();
                            if (GlobalStates.sidebarLeftOpen)
                                GlobalStates.closeLeftSidebar();
                        }
                    }
                    // Scroll to change volume
                    WheelHandler {
                        onWheel: (event) => {
                            const currentVolume = Audio.value;
                            const step = currentVolume < 0.1 ? 0.01 : 0.02 || 0.2;
                            if (event.angleDelta.y < 0)
                                Audio.sink.audio.volume -= step;
                            else if (event.angleDelta.y > 0)
                                Audio.sink.audio.volume = Math.min(1, Audio.sink.audio.volume + step);
                            // Store the mouse position and start tracking
                            barRightSideMouseArea.lastScrollX = event.x;
                            barRightSideMouseArea.lastScrollY = event.y;
                            barRightSideMouseArea.trackingScroll = true;
                        }
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    }
                    onPositionChanged: (mouse) => {
                        if (barRightSideMouseArea.trackingScroll) {
                            const dx = mouse.x - barRightSideMouseArea.lastScrollX;
                            const dy = mouse.y - barRightSideMouseArea.lastScrollY;
                            if (Math.sqrt(dx*dx + dy*dy) > osdHideMouseMoveThreshold) {
                                Hyprland.dispatch('hl.dsp.global("quickshell:osdVolumeHide")')
                                barRightSideMouseArea.trackingScroll = false;
                            }
                        }
                    }

                    Item {
                        anchors.fill: parent
                        implicitHeight: rightSectionRowLayout.implicitHeight
                        implicitWidth: rightSectionRowLayout.implicitWidth
                        
                        ScrollHint {
                            reveal: barRightSideMouseArea.hovered
                            icon: "volume_up"
                            side: "right"
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        RowLayout {
                            id: rightSectionRowLayout
                            anchors.fill: parent
                            spacing: 5
                            layoutDirection: Qt.RightToLeft
                    
                            BarPanelButton { // Main sidebar
                                Layout.rightMargin: Appearance.rounding.screenRounding + 2
                                iconSource: SystemInfo.distroIcon
                                toggled: GlobalStates.activeRightSidebar === "main" && barRoot.onPanelScreen
                                onClicked: {
                                    GlobalStates.toggleRightSidebar("main");
                                    if (GlobalStates.activeRightSidebar === "main")
                                        Notifications.timeoutAll();
                                }
                            }

                            BarPanelButton { // Audio
                                iconName: "volume_mute"
                                iconSize: 25
                                toggled: GlobalStates.activeRightSidebar === "audio" && barRoot.onPanelScreen
                                onClicked: GlobalStates.toggleRightSidebar("audio")
                                altAction: () => Audio.toggleAllMuted()
                            }

                            BarPanelButton { // Battery
                                visible: Battery.available
                                iconName: {
                                    if (Battery.isCharging)
                                        return "battery_charging_full";
                                    const p = Battery.percentage;
                                    if (p >= 0.95) return "battery_full";
                                    if (p >= 0.8) return "battery_6_bar";
                                    if (p >= 0.65) return "battery_5_bar";
                                    if (p >= 0.5) return "battery_4_bar";
                                    if (p >= 0.35) return "battery_3_bar";
                                    if (p >= 0.2) return "battery_2_bar";
                                    return "battery_1_bar";
                                }
                                toggled: GlobalStates.activeRightSidebar === "battery" && barRoot.onPanelScreen
                                onClicked: GlobalStates.toggleRightSidebar("battery")
                            }

                            BarPanelButton { // Network
                                iconName: Network.materialSymbol
                                toggled: GlobalStates.activeRightSidebar === "network" && barRoot.onPanelScreen
                                onClicked: GlobalStates.toggleRightSidebar("network")
                            }

                            BarPanelButton { // Bluetooth
                                visible: BluetoothStatus.bluetoothEnabled
                                iconName: BluetoothStatus.bluetoothConnected ? "bluetooth_connected" : "bluetooth"
                                toggled: GlobalStates.activeRightSidebar === "bluetooth" && barRoot.onPanelScreen
                                onClicked: GlobalStates.toggleRightSidebar("bluetooth")
                            }

                            SysTray {
                                bar: barRoot
                                visible: Config.options.bar.tray.enabled && barRoot.useShortenedForm === 0
                                Layout.fillWidth: false
                                Layout.fillHeight: true
                            }

                            Revealer { // Passwordless sudo
                                reveal: PasswordlessSudo.active && !barRoot.simplified
                                Layout.alignment: Qt.AlignVCenter
                                Layout.rightMargin: reveal ? 10 : 0
                                RowLayout {
                                    spacing: 4

                                    MaterialSymbol {
                                        Layout.alignment: Qt.AlignVCenter
                                        text: PasswordlessSudo.iconName
                                        iconSize: Appearance.font.pixelSize.larger
                                        fill: 0
                                        color: PasswordlessSudo.rebootActive
                                            ? Appearance.colors.colDanger
                                            : Appearance.colors.colWarning
                                    }

                                    StyledText {
                                        visible: PasswordlessSudo.temporaryActive
                                        Layout.alignment: Qt.AlignVCenter
                                        text: PasswordlessSudo.remainingText
                                        font.pixelSize: Appearance.font.pixelSize.normal
                                        color: Appearance.colors.colOnLayer0
                                    }
                                }
                            }

                            Revealer { // Microphone muted
                                reveal: Audio.sourceMuted && !barRoot.simplified
                                Layout.alignment: Qt.AlignVCenter
                                Layout.rightMargin: reveal ? 10 : 0
                                MaterialSymbol {
                                    Layout.alignment: Qt.AlignVCenter
                                    text: "mic_off"
                                    iconSize: Appearance.font.pixelSize.larger
                                    fill: 0
                                    color: Appearance.colors.colOnLayer0
                                }
                            }

                            Revealer { // Output sound muted
                                reveal: Audio.sinkMuted && !barRoot.simplified
                                Layout.alignment: Qt.AlignVCenter
                                Layout.rightMargin: reveal ? 10 : 0
                                MaterialSymbol {
                                    Layout.alignment: Qt.AlignVCenter
                                    text: "volume_off"
                                    iconSize: Appearance.font.pixelSize.larger
                                    fill: 0
                                    color: Appearance.colors.colOnLayer0
                                }
                            }

                            Revealer { // Package updates
                                reveal: Updates.hasUpdates && !barRoot.simplified
                                Layout.alignment: Qt.AlignVCenter
                                Layout.rightMargin: reveal ? 10 : 0
                                RowLayout {
                                    spacing: 4

                                    MaterialSymbol {
                                        Layout.alignment: Qt.AlignVCenter
                                        text: "package_2"
                                        iconSize: Appearance.font.pixelSize.larger
                                        fill: 0
                                        color: Appearance.colors.colOnLayer0
                                    }

                                    StyledText {
                                        Layout.alignment: Qt.AlignVCenter
                                        text: Updates.updateCount
                                        font.pixelSize: Appearance.font.pixelSize.normal
                                        color: Appearance.colors.colOnLayer0
                                    }
                                }
                            }

                            Revealer { // VPN IP
                                reveal: VpnIp.tun0IsUp && !barRoot.simplified
                                Layout.alignment: Qt.AlignVCenter
                                RowLayout {
                                    spacing: 4

                                    MaterialSymbol {
                                        Layout.alignment: Qt.AlignVCenter
                                        text: "vpn_lock"
                                        iconSize: Appearance.font.pixelSize.larger
                                        fill: 0
                                        color: Appearance.colors.colOnLayer0
                                    }

                                    StyledText {
                                        Layout.alignment: Qt.AlignVCenter
                                        text: VpnIp.ipAddress
                                        font.pixelSize: Appearance.font.pixelSize.normal
                                        color: Appearance.colors.colOnLayer0
                                    }
                                }
                            }

                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                            }
                        }
                    }
                }
            }

            // Round decorators
            Loader {
                id: roundDecorators
                anchors {
                    left: parent.left
                    right: parent.right
                }
                y: Appearance.sizes.barHeight
                width: parent.width
                height: Appearance.rounding.screenRounding
                active: showBarBackground && Config.options.bar.cornerStyle === 0 // Hug

                states: State {
                    name: "bottom"
                    when: Config.options.bar.bottom
                    PropertyChanges {
                        roundDecorators.y: 0
                    }
                }

                sourceComponent: Item {
                    implicitHeight: Appearance.rounding.screenRounding
                    RoundCorner {
                        id: leftCorner
                        anchors {
                            top: parent.top
                            bottom: parent.bottom
                            left: parent.left
                        }

                        size: Appearance.rounding.screenRounding
                        color: showBarBackground ? Appearance.colors.colLayer0 : "transparent"
                        opacity: 1.0 - Appearance.transparency

                        corner: RoundCorner.CornerEnum.TopLeft
                        states: State {
                            name: "bottom"
                            when: Config.options.bar.bottom
                            PropertyChanges {
                                leftCorner.corner: RoundCorner.CornerEnum.BottomLeft
                            }
                        }
                    }
                    RoundCorner {
                        id: rightCorner
                        anchors {
                            right: parent.right
                            top: !Config.options.bar.bottom ? parent.top : undefined
                            bottom: Config.options.bar.bottom ? parent.bottom : undefined
                        }
                        size: Appearance.rounding.screenRounding
                        color: showBarBackground ? Appearance.colors.colLayer0 : "transparent"
                        opacity: 1.0 - Appearance.transparency

                        corner: RoundCorner.CornerEnum.TopRight
                        states: State {
                            name: "bottom"
                            when: Config.options.bar.bottom
                            PropertyChanges {
                                rightCorner.corner: RoundCorner.CornerEnum.BottomRight
                            }
                        }
                    }
                }
            }

        }

    }

}
