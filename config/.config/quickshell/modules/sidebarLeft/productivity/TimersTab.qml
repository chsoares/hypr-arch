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
    property bool pomodoroShowInBar: false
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

    component TimerControls: Item {
        id: controls
        property bool playing: false
        property bool showReset: true
        property bool showSkip: false
        property bool eyeActive: false
        signal playClicked()
        signal resetClicked()
        signal skipClicked()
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
            id: resetButton
            visible: controls.showReset
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: playButton.left
            anchors.rightMargin: 16
            implicitWidth: 34
            implicitHeight: 34
            buttonRadius: Appearance.rounding.full
            onClicked: controls.resetClicked()

            contentItem: MaterialSymbol {
                text: "restart_alt"
                iconSize: Appearance.font.pixelSize.larger
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: Appearance.colors.colOnLayer1
            }

        }

        RippleButton {
            id: skipButton
            visible: controls.showSkip
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: playButton.right
            anchors.leftMargin: 16
            implicitWidth: 34
            implicitHeight: 34
            buttonRadius: Appearance.rounding.full
            onClicked: controls.skipClicked()

            contentItem: MaterialSymbol {
                text: "skip_next"
                iconSize: Appearance.font.pixelSize.larger
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: Appearance.colors.colOnLayer1
            }

        }

        RippleButton {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: controls.showSkip ? skipButton.right : playButton.right
            anchors.leftMargin: controls.showSkip ? 12 : 16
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

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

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

            // Stopwatch
            Item {
                anchors.fill: parent
                visible: root.mode === 0

                ColumnLayout {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 12

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Stopwatch.formattedLong
                        font.family: Appearance.font.family.monospace
                        font.pixelSize: Appearance.font.pixelSize.huge * 2
                        color: Appearance.colors.colOnLayer1
                    }

                    TimerControls {
                        Layout.fillWidth: true
                        playing: Stopwatch.running
                        showReset: true
                        showSkip: false
                        eyeActive: Stopwatch.showInBar
                        onPlayClicked: Stopwatch.toggle()
                        onResetClicked: Stopwatch.reset()
                        onEyeClicked: Stopwatch.toggleBar()
                    }
                }
            }

            // Timer
            Item {
                anchors.fill: parent
                visible: root.mode === 1

                ColumnLayout {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 12

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        visible: CountdownTimer.active
                        text: CountdownTimer.formattedRemaining
                        font.family: Appearance.font.family.monospace
                        font.pixelSize: Appearance.font.pixelSize.huge * 2
                        color: Appearance.colors.colOnLayer1
                    }

                    TextField {
                        id: minutesField
                        visible: !CountdownTimer.active
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 96
                        implicitHeight: 38
                        padding: 10
                        color: Appearance.m3colors.m3onSurface
                        placeholderText: qsTr("Minutes")
                        placeholderTextColor: Appearance.m3colors.m3outline
                        validator: IntValidator { bottom: 1 }
                        text: String(Math.max(1, Math.round(CountdownTimer.configuredSeconds / 60)))
                        onAccepted: {
                            const minutes = Number(minutesField.text);
                            if (isFinite(minutes) && minutes > 0)
                                CountdownTimer.start(minutes * 60);
                        }
                        background: Rectangle {
                            anchors.fill: parent
                            radius: Appearance.rounding.small
                            border.width: 2
                            border.color: minutesField.activeFocus ? Appearance.colors.colPrimary : Appearance.m3colors.m3outline
                            color: "transparent"
                        }
                    }

                    TimerControls {
                        Layout.fillWidth: true
                        playing: CountdownTimer.running
                        showReset: CountdownTimer.active
                        showSkip: false
                        eyeActive: CountdownTimer.showInBar
                        onPlayClicked: {
                            if (CountdownTimer.active) {
                                CountdownTimer.toggle();
                            } else {
                                const minutes = Number(minutesField.text);
                                if (isFinite(minutes) && minutes > 0)
                                    CountdownTimer.start(minutes * 60);
                            }
                        }
                        onResetClicked: CountdownTimer.reset()
                        onEyeClicked: CountdownTimer.toggleBar()
                    }
                }
            }

            // Pomodoro placeholder
            Item {
                anchors.fill: parent
                visible: root.mode === 2

                ColumnLayout {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: qsTr("Focus")
                        font.pixelSize: Appearance.font.pixelSize.normal
                        color: Appearance.colors.colSubtext
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.formatSeconds(Config.options?.time?.pomodoro?.focus ?? 1500)
                        font.family: Appearance.font.family.monospace
                        font.pixelSize: Appearance.font.pixelSize.huge * 2
                        color: Appearance.colors.colOnLayer1
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 6

                        Repeater {
                            model: Config.options?.time?.pomodoro?.cyclesBeforeLongBreak ?? 4
                            Rectangle {
                                width: 6
                                height: 6
                                radius: width / 2
                                color: index === 0
                                    ? Appearance.colors.colPrimary
                                    : Appearance.colors.colSecondaryContainer
                            }
                        }
                    }

                    TimerControls {
                        Layout.fillWidth: true
                        playing: false
                        showReset: true
                        showSkip: true
                        eyeActive: root.pomodoroShowInBar
                        onEyeClicked: root.pomodoroShowInBar = !root.pomodoroShowInBar
                    }
                }
            }
        }
    }
}
