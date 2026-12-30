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
            visible: Stopwatch.showInBar
            implicitWidth: stopwatchRow.implicitWidth
            implicitHeight: stopwatchRow.implicitHeight

            RowLayout {
                id: stopwatchRow
                spacing: 4

                MaterialSymbol {
                    text: "av_timer"
                    iconSize: Appearance.font.pixelSize.larger
                    color: Appearance.colors.colSubtext
                }

                StyledText {
                    text: Stopwatch.formattedShort
                    font.family: Appearance.font.family.monospace
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: Appearance.colors.colOnLayer1
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.openTimers(0)
            }
        }

        Item {
            visible: CountdownTimer.active
            implicitWidth: timerRow.implicitWidth
            implicitHeight: timerRow.implicitHeight

            RowLayout {
                id: timerRow
                spacing: 4

                MaterialSymbol {
                    text: "timer"
                    iconSize: Appearance.font.pixelSize.larger
                    color: Appearance.colors.colSubtext
                }

                StyledText {
                    text: CountdownTimer.formattedRemaining
                    font.family: Appearance.font.family.monospace
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: Appearance.colors.colOnLayer1
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.openTimers(1)
            }
        }
    }
}
