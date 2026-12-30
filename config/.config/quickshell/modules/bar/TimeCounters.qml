import "root:/"
import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/services"
import QtQuick
import QtQuick.Layouts

/**
 * Bar overlay for running time counters: stopwatch (when visible via its eye
 * toggle) and the single countdown timer. Media/resources are hidden while
 * this is visible.
 */
Item {
    id: root

    implicitHeight: 32
    implicitWidth: rowLayout.implicitWidth

    function openTimers(mode: int) {
        GlobalStates.leftSidebarTab = 2;
        GlobalStates.leftSidebarTimerMode = mode;
        GlobalStates.openLeftSidebar("clock");
    }

    RowLayout {
        id: rowLayout
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12

        Item {
            visible: Stopwatch.showInBar && Stopwatch.running
            implicitWidth: stopwatchRow.implicitWidth
            implicitHeight: stopwatchRow.implicitHeight

            RowLayout {
                id: stopwatchRow
                spacing: 4

                MaterialSymbol {
                    text: "timer"
                    iconSize: Appearance.font.pixelSize.larger
                    fill: 0
                    color: Appearance.colors.colOnLayer0
                }

                StyledText {
                    text: Stopwatch.formattedShort
                    font.family: Appearance.font.family.monospace
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: Appearance.colors.colOnLayer0
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.openTimers(0)
            }
        }

        Item {
            visible: CountdownTimer.running && CountdownTimer.showInBar
            implicitWidth: timerRow.implicitWidth
            implicitHeight: timerRow.implicitHeight

            RowLayout {
                id: timerRow
                spacing: 4

                MaterialSymbol {
                    text: "hourglass_empty"
                    iconSize: Appearance.font.pixelSize.larger
                    fill: 0
                    color: Appearance.colors.colOnLayer0
                }

                StyledText {
                    text: CountdownTimer.formattedRemaining
                    font.family: Appearance.font.family.monospace
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: Appearance.colors.colOnLayer0
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.openTimers(1)
            }
        }

        Item {
            visible: Pomodoro.running && Pomodoro.showInBar
            implicitWidth: pomodoroRow.implicitWidth
            implicitHeight: pomodoroRow.implicitHeight

            RowLayout {
                id: pomodoroRow
                spacing: 4

                MaterialSymbol {
                    text: "self_improvement"
                    iconSize: Appearance.font.pixelSize.larger
                    fill: 0
                    color: Appearance.colors.colOnLayer0
                }

                StyledText {
                    text: Pomodoro.formattedRemaining
                    font.family: Appearance.font.family.monospace
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: Appearance.colors.colOnLayer0
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.openTimers(2)
            }
        }
    }
}
