import "root:/"
import "root:/modules/common"
import "root:/modules/common/widgets"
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
                    iconName: modelData.icon
                    label: modelData.label
                    active: root.mode === modelData.id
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
                    anchors.centerIn: parent
                    spacing: 12

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Stopwatch.formattedLong
                        font.family: Appearance.font.family.monospace
                        font.pixelSize: Appearance.font.pixelSize.huge * 2
                        color: Appearance.colors.colOnLayer1
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 10

                        RippleButton {
                            implicitWidth: 34
                            implicitHeight: 34
                            buttonRadius: Appearance.rounding.full
                            onClicked: Stopwatch.reset()
                            contentItem: MaterialSymbol {
                                text: "restart_alt"
                                iconSize: Appearance.font.pixelSize.larger
                                color: Appearance.colors.colOnLayer1
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }

                            StyledToolTip {
                                content: qsTr("Reset stopwatch")
                            }
                        }

                        RippleButton {
                            implicitWidth: 44
                            implicitHeight: 44
                            buttonRadius: Appearance.rounding.full
                            colBackground: Appearance.colors.colSecondaryContainer
                            colBackgroundHover: Appearance.colors.colSecondaryContainerHover
                            colRipple: Appearance.colors.colSecondaryContainerActive
                            onClicked: Stopwatch.toggle()
                            contentItem: MaterialSymbol {
                                text: Stopwatch.running ? "pause" : "play_arrow"
                                iconSize: Appearance.font.pixelSize.huge
                                fill: 1
                                color: Appearance.colors.colOnSecondaryContainer
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }

                            StyledToolTip {
                                content: Stopwatch.running ? qsTr("Pause") : qsTr("Start")
                            }
                        }

                        RippleButton {
                            implicitWidth: 34
                            implicitHeight: 34
                            buttonRadius: Appearance.rounding.full
                            onClicked: Stopwatch.toggleBar()
                            contentItem: MaterialSymbol {
                                text: Stopwatch.showInBar ? "visibility" : "visibility_off"
                                iconSize: Appearance.font.pixelSize.larger
                                color: Stopwatch.showInBar ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }

                            StyledToolTip {
                                content: Stopwatch.showInBar ? qsTr("Hide from bar") : qsTr("Show in bar")
                            }
                        }
                    }
                }
            }

            // Timer
            Item {
                anchors.fill: parent
                visible: root.mode === 1

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 12

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        visible: CountdownTimer.active
                        text: CountdownTimer.formattedRemaining
                        font.family: Appearance.font.family.monospace
                        font.pixelSize: Appearance.font.pixelSize.huge * 2
                        color: Appearance.colors.colOnLayer1
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        visible: !CountdownTimer.active
                        spacing: 8

                        TextField {
                            id: minutesField
                            Layout.preferredWidth: 96
                            implicitHeight: 38
                            padding: 10
                            color: Appearance.m3colors.m3onSurface
                            placeholderText: qsTr("Minutes")
                            placeholderTextColor: Appearance.m3colors.m3outline
                            validator: IntValidator { bottom: 1 }
                            text: String(Math.max(1, Math.round(CountdownTimer.configuredSeconds / 60)))
                            background: Rectangle {
                                anchors.fill: parent
                                radius: Appearance.rounding.small
                                border.width: 2
                                border.color: minutesField.activeFocus ? Appearance.colors.colPrimary : Appearance.m3colors.m3outline
                                color: "transparent"
                            }
                        }

                        PanelPillButton {
                            iconName: "play_arrow"
                            label: qsTr("Start")
                            active: true
                            onClicked: {
                                const minutes = Number(minutesField.text);
                                if (isFinite(minutes) && minutes > 0)
                                    CountdownTimer.start(minutes * 60);
                            }
                        }
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        visible: CountdownTimer.active
                        spacing: 10

                        RippleButton {
                            implicitWidth: 34
                            implicitHeight: 34
                            buttonRadius: Appearance.rounding.full
                            onClicked: CountdownTimer.reset()
                            contentItem: MaterialSymbol {
                                text: "restart_alt"
                                iconSize: Appearance.font.pixelSize.larger
                                color: Appearance.colors.colOnLayer1
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }

                            StyledToolTip {
                                content: qsTr("Reset timer")
                            }
                        }

                        RippleButton {
                            implicitWidth: 44
                            implicitHeight: 44
                            buttonRadius: Appearance.rounding.full
                            colBackground: Appearance.colors.colSecondaryContainer
                            colBackgroundHover: Appearance.colors.colSecondaryContainerHover
                            colRipple: Appearance.colors.colSecondaryContainerActive
                            onClicked: CountdownTimer.toggle()
                            contentItem: MaterialSymbol {
                                text: CountdownTimer.running ? "pause" : "play_arrow"
                                iconSize: Appearance.font.pixelSize.huge
                                fill: 1
                                color: Appearance.colors.colOnSecondaryContainer
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }

                            StyledToolTip {
                                content: CountdownTimer.running ? qsTr("Pause") : qsTr("Resume")
                            }
                        }
                    }
                }
            }

            // Pomodoro placeholder
            Item {
                anchors.fill: parent
                visible: root.mode === 2

                ColumnLayout {
                    anchors.centerIn: parent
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

                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 10

                        RippleButton {
                            implicitWidth: 34
                            implicitHeight: 34
                            buttonRadius: Appearance.rounding.full
                            contentItem: MaterialSymbol {
                                text: "restart_alt"
                                iconSize: Appearance.font.pixelSize.larger
                                color: Appearance.colors.colOnLayer1
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }

                            StyledToolTip {
                                content: qsTr("Reset (placeholder)")
                            }
                        }

                        RippleButton {
                            implicitWidth: 44
                            implicitHeight: 44
                            buttonRadius: Appearance.rounding.full
                            colBackground: Appearance.colors.colSecondaryContainer
                            colBackgroundHover: Appearance.colors.colSecondaryContainerHover
                            colRipple: Appearance.colors.colSecondaryContainerActive
                            contentItem: MaterialSymbol {
                                text: "play_arrow"
                                iconSize: Appearance.font.pixelSize.huge
                                fill: 1
                                color: Appearance.colors.colOnSecondaryContainer
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }

                            StyledToolTip {
                                content: qsTr("Start (placeholder)")
                            }
                        }

                        RippleButton {
                            implicitWidth: 34
                            implicitHeight: 34
                            buttonRadius: Appearance.rounding.full
                            contentItem: MaterialSymbol {
                                text: "skip_next"
                                iconSize: Appearance.font.pixelSize.larger
                                color: Appearance.colors.colOnLayer1
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }

                            StyledToolTip {
                                content: qsTr("Skip (placeholder)")
                            }
                        }
                    }
                }
            }
        }
    }
}
