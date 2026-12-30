import "root:/"
import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/modules/common/functions/color_utils.js" as ColorUtils
import "root:/services"
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root

    property int mode: GlobalStates.leftSidebarTimerMode
    readonly property var modes: [
        {"id": 0, "label": qsTr("Stopwatch"), "icon": "timer"},
        {"id": 1, "label": qsTr("Timer"), "icon": "hourglass_empty"},
        {"id": 2, "label": qsTr("Pomodoro"), "icon": "self_improvement"}
    ]

    onModeChanged: GlobalStates.leftSidebarTimerMode = mode

    function formatSeconds(seconds: real): string {
        const total = Math.max(0, Math.round(seconds));
        const h = Math.floor(total / 3600);
        const m = Math.floor((total % 3600) / 60);
        const s = total % 60;
        const mm = String(m).padStart(2, "0");
        const ss = String(s).padStart(2, "0");
        return h > 0 ? `${h}:${mm}:${ss}` : `${mm}:${ss}`;
    }

    function durationSeconds(): int {
        return Math.max(0, Math.round(Number(hoursField.text) || 0) * 3600
            + Math.round(Number(minsField.text) || 0) * 60
            + Math.round(Number(secsField.text) || 0));
    }

    function fillDurationFields() {
        const total = Math.max(60, Math.round(CountdownTimer.configuredSeconds || 300));
        hoursField.text = String(Math.floor(total / 3600));
        minsField.text = String(Math.floor((total % 3600) / 60));
        secsField.text = String(total % 60);
    }

    function startTimerFromFields() {
        const total = root.durationSeconds();
        if (total > 0)
            CountdownTimer.start(total);
    }

    Connections {
        target: CountdownTimer
        function onActiveChanged() {
            if (!CountdownTimer.active)
                root.fillDurationFields();
        }
    }

    Component.onCompleted: root.fillDurationFields()

    component TimerControls: Item {
        id: controls
        property bool playing: false
        property bool eyeActive: false
        property bool canReset: true
        signal playClicked()
        signal resetClicked()
        signal eyeClicked()

        implicitHeight: 44
        height: 44

        RippleButton {
            id: playButton
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: 44
            implicitHeight: 44
            buttonRadius: Appearance.rounding.full
            colBackground: Appearance.colors.colAccent
            colBackgroundHover: ColorUtils.mix(Appearance.colors.colAccent, Appearance.m3colors.m3onAccent, 0.90)
            colRipple: ColorUtils.mix(Appearance.colors.colAccent, Appearance.m3colors.m3onAccent, 0.80)
            onClicked: controls.playClicked()

            contentItem: MaterialSymbol {
                text: controls.playing ? "pause" : "play_arrow"
                iconSize: Appearance.font.pixelSize.huge
                fill: 1
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: Appearance.m3colors.m3onAccent
            }
        }

        RippleButton {
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: playButton.left
            anchors.rightMargin: 16
            implicitWidth: 34
            implicitHeight: 34
            buttonRadius: Appearance.rounding.full
            enabled: controls.canReset
            onClicked: controls.resetClicked()

            contentItem: MaterialSymbol {
                text: "restart_alt"
                iconSize: Appearance.font.pixelSize.larger
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: controls.canReset ? Appearance.colors.colOnLayer1 : Appearance.colors.colSubtext
            }
        }

        RippleButton {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: playButton.right
            anchors.leftMargin: 16
            implicitWidth: 34
            implicitHeight: 34
            buttonRadius: Appearance.rounding.full
            onClicked: controls.eyeClicked()

            contentItem: MaterialSymbol {
                text: controls.eyeActive ? "visibility" : "visibility_off"
                iconSize: Appearance.font.pixelSize.larger
                fill: 0
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: controls.eyeActive ? Appearance.colors.colOnLayer1 : Appearance.colors.colSubtext
            }
        }
    }

    component PhaseNavButton: RippleButton {
        id: button
        property string iconName: ""
        implicitWidth: 28
        implicitHeight: 28
        buttonRadius: Appearance.rounding.full
        contentItem: MaterialSymbol {
            text: button.iconName
            iconSize: Appearance.font.pixelSize.normal
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: Appearance.colors.colOnLayer1
        }
    }

    component UnitField: Rectangle {
        id: unitRoot
        property string unit: ""
        property string placeholder: ""
        property int maxValue: 59
        property alias text: field.text
        property alias input: field
        width: 74
        height: 48
        radius: Appearance.rounding.small
        color: Appearance.colors.colSecondaryContainer

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 6
            spacing: 3

            TextField {
                id: field
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
                placeholderText: unitRoot.placeholder
                placeholderTextColor: ColorUtils.transparentize(Appearance.colors.colOnSecondaryContainer, 0.5)
                color: Appearance.colors.colOnSecondaryContainer
                selectionColor: Appearance.colors.colSecondaryContainerActive
                selectedTextColor: Appearance.colors.colOnSecondaryContainer
                font.pixelSize: Appearance.font.pixelSize.large
                font.family: Appearance.font.family.monospace
                background: null
                padding: 0
                validator: IntValidator { bottom: 0; top: unitRoot.maxValue }
                onAccepted: root.startTimerFromFields()
            }

            StyledText {
                Layout.alignment: Qt.AlignVCenter
                text: unitRoot.unit
                font.pixelSize: Appearance.font.pixelSize.small
                color: ColorUtils.transparentize(Appearance.colors.colOnSecondaryContainer, 0.3)
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            spacing: 4

            Repeater {
                model: root.modes
                delegate: PanelPillButton {
                    required property var modelData
                    Layout.fillWidth: true
                    focusPolicy: Qt.NoFocus
                    iconName: modelData.icon
                    label: modelData.label
                    active: root.mode === modelData.id
                    activeBackground: Appearance.colors.colPrimary
                    activeBackgroundHover: Appearance.colors.colPrimaryHover
                    activeBackgroundActive: Appearance.colors.colPrimaryActive
                    activeForeground: Appearance.m3colors.m3onPrimary
                    onClicked: root.mode = modelData.id
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                Item {
                    Layout.fillHeight: true
                    Layout.minimumHeight: 0
                }

                // Shared header slot: Pomodoro phase title + prev/next
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 24

                    RowLayout {
                        anchors.centerIn: parent
                        visible: root.mode === 2
                        spacing: 8

                        PhaseNavButton {
                            iconName: "skip_previous"
                            onClicked: Pomodoro.skipPrevious()
                        }

                        StyledText {
                            Layout.alignment: Qt.AlignVCenter
                            text: Pomodoro.phaseLabel()
                            font.pixelSize: Appearance.font.pixelSize.normal
                            color: Appearance.colors.colSubtext
                        }

                        PhaseNavButton {
                            iconName: "skip_next"
                            onClicked: Pomodoro.skipNext()
                        }
                    }
                }

                // Shared number/input slot
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 60

                    // Stopwatch number
                    StyledText {
                        anchors.centerIn: parent
                        visible: root.mode === 0
                        text: Stopwatch.formattedLong
                        font.family: Appearance.font.family.monospace
                        font.pixelSize: Appearance.font.pixelSize.huge * 2
                        color: Appearance.colors.colOnLayer1
                    }

                    // Timer number
                    StyledText {
                        anchors.centerIn: parent
                        visible: root.mode === 1 && CountdownTimer.active
                        text: CountdownTimer.formattedRemaining
                        font.family: Appearance.font.family.monospace
                        font.pixelSize: Appearance.font.pixelSize.huge * 2
                        color: Appearance.colors.colOnLayer1
                    }

                    // Timer input (idle)
                    RowLayout {
                        anchors.centerIn: parent
                        visible: root.mode === 1 && !CountdownTimer.active
                        spacing: 6

                        UnitField {
                            id: hoursField
                            unit: qsTr("h")
                            placeholder: "HH"
                            maxValue: 99
                        }
                        UnitField {
                            id: minsField
                            unit: qsTr("m")
                            placeholder: "MM"
                            maxValue: 59
                        }
                        UnitField {
                            id: secsField
                            unit: qsTr("s")
                            placeholder: "SS"
                            maxValue: 59
                        }
                    }

                    // Pomodoro number
                    StyledText {
                        anchors.centerIn: parent
                        visible: root.mode === 2
                        text: Pomodoro.formattedRemaining
                        font.family: Appearance.font.family.monospace
                        font.pixelSize: Appearance.font.pixelSize.huge * 2
                        color: Appearance.colors.colOnLayer1
                    }
                }

                // Shared dots slot (used by Pomodoro)
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 20

                    RowLayout {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -7
                        visible: root.mode === 2
                        spacing: 6

                        Repeater {
                            model: Pomodoro.cycles
                            Rectangle {
                                width: 6
                                height: 6
                                radius: width / 2
                                color: index < Pomodoro.completedFocuses
                                    ? Appearance.colors.colPrimary
                                    : Appearance.colors.colSecondaryContainer
                            }
                        }
                    }
                }

                // Shared controls slot
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 44

                    TimerControls {
                        anchors.fill: parent
                        visible: root.mode === 0
                        playing: Stopwatch.running
                        eyeActive: Stopwatch.showInBar
                        canReset: Stopwatch.running || Stopwatch.elapsedMs > 0
                        onPlayClicked: Stopwatch.toggle()
                        onResetClicked: Stopwatch.reset()
                        onEyeClicked: Stopwatch.toggleBar()
                    }

                    TimerControls {
                        anchors.fill: parent
                        visible: root.mode === 1
                        playing: CountdownTimer.running
                        eyeActive: CountdownTimer.showInBar
                        canReset: CountdownTimer.active
                        onPlayClicked: {
                            if (CountdownTimer.active)
                                CountdownTimer.toggle();
                            else
                                root.startTimerFromFields();
                        }
                        onResetClicked: CountdownTimer.reset()
                        onEyeClicked: CountdownTimer.toggleBar()
                    }

                    TimerControls {
                        anchors.fill: parent
                        visible: root.mode === 2
                        playing: Pomodoro.running
                        eyeActive: Pomodoro.showInBar
                        canReset: Pomodoro.active || Pomodoro.completedFocuses > 0 || Pomodoro.phase !== "focus"
                        onPlayClicked: Pomodoro.toggle()
                        onResetClicked: Pomodoro.reset()
                        onEyeClicked: Pomodoro.toggleBar()
                    }
                }

                Item {
                    Layout.fillHeight: true
                    Layout.minimumHeight: 0
                }
            }
        }
    }
}
