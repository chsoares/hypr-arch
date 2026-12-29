import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/modules/sidebarRight/calendar"
import "root:/modules/sidebarRight/calendar/calendar_layout.js" as CalendarLayout
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: root

    Layout.fillWidth: true
    spacing: 5

    property int monthShift: 0
    property var viewingDate: CalendarLayout.getDateInXMonthsTime(monthShift)
    property var calendarLayout: CalendarLayout.getCalendarLayout(viewingDate, monthShift === 0)
    readonly property real cellSpacing: 5
    readonly property real cellWidth: Math.max(0, (width - cellSpacing * 6) / 7)

    MouseArea {
        anchors.fill: parent
        onWheel: (event) => {
            if (event.angleDelta.y > 0)
                root.monthShift--;
            else if (event.angleDelta.y < 0)
                root.monthShift++;
        }
    }

    // Header: month pill on the left, navigation chevrons on the right,
    // spanning the same width as the full-width grid below.
    RowLayout {
        Layout.fillWidth: true
        spacing: 5

        CalendarHeaderButton {
            clip: true
            buttonText: `${root.monthShift != 0 ? "• " : ""}${root.viewingDate.toLocaleDateString(Qt.locale(), "MMMM yyyy")}`
            tooltipText: (root.monthShift === 0) ? "" : qsTr("Jump to current month")
            onClicked: {
                root.monthShift = 0;
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: false
        }

        CalendarHeaderButton {
            forceCircle: true
            onClicked: root.monthShift--
            contentItem: MaterialSymbol {
                text: "chevron_left"
                iconSize: Appearance.font.pixelSize.larger
                horizontalAlignment: Text.AlignHCenter
                color: Appearance.colors.colOnLayer1
            }
        }

        CalendarHeaderButton {
            forceCircle: true
            onClicked: root.monthShift++
            contentItem: MaterialSymbol {
                text: "chevron_right"
                iconSize: Appearance.font.pixelSize.larger
                horizontalAlignment: Text.AlignHCenter
                color: Appearance.colors.colOnLayer1
            }
        }
    }

    // Weekday row: old day-button look, width distributed equally.
    Row {
        Layout.alignment: Qt.AlignHCenter
        spacing: root.cellSpacing

        Repeater {
            model: CalendarLayout.weekDays

            CalendarDayButton {
                required property var modelData

                width: root.cellWidth
                height: 38
                day: modelData.day
                isToday: 0
                bold: true
                enabled: false
            }
        }
    }

    // Six week rows: equal-width cells spanning the card width.
    Repeater {
        model: 6

        Row {
            id: weekRow
            required property int index

            Layout.alignment: Qt.AlignHCenter
            spacing: root.cellSpacing

            Repeater {
                model: 7

                CalendarDayButton {
                    readonly property var dayData: root.calendarLayout[weekRow.index][index]

                    width: root.cellWidth
                    height: 38
                    day: dayData.day
                    isToday: dayData.today
                }
            }
        }
    }
}
