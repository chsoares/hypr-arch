import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/modules/common/functions/color_utils.js" as ColorUtils
import "root:/modules/sidebarRight/calendar"
import "root:/modules/sidebarRight/calendar/calendar_layout.js" as CalendarLayout
import "root:/services"
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: root

    Layout.fillWidth: true
    spacing: 4

    property bool hideYearProgress: false
    property int monthShift: 0

    function contentHeight(hideYearProgress) {
        let total = headerRow.implicitHeight + weekdayRow.implicitHeight
            + 6 * root.cellHeight;
        let count = 1 + 1 + 6;
        if (!hideYearProgress) {
            total += yearProgressRow.implicitHeight + 10; // top/bottom margins (5 + 5)
            count += 1;
        }
        return total + Math.max(0, count - 1) * root.spacing;
    }
    property var viewingDate: CalendarLayout.getDateInXMonthsTime(monthShift)
    property var calendarLayout: CalendarLayout.getCalendarLayout(viewingDate, monthShift === 0)
    readonly property int weekColumnWidth: 34
    readonly property int gutterWidth: 16
    readonly property int cellSpacing: 4
    readonly property int cellHeight: 42
    readonly property real cellWidth: Math.max(0, (width - weekColumnWidth - gutterWidth - cellSpacing * 6) / 7)
    readonly property var firstOfMonth: new Date(viewingDate.getFullYear(), viewingDate.getMonth(), 1, 12)
    readonly property var gridStart: new Date(firstOfMonth.getFullYear(), firstOfMonth.getMonth(), 1 - firstOfMonth.getDay(), 12)
    readonly property real yearProgress: {
        const now = DateTime.clock.date;
        const start = new Date(now.getFullYear(), 0, 1);
        const end = new Date(now.getFullYear() + 1, 0, 1);
        return Math.max(0, Math.min(1, (now.getTime() - start.getTime()) / (end.getTime() - start.getTime())));
    }
    readonly property int yearProgressPercent: Math.round(root.yearProgress * 100)

    function isoWeekNumber(date) {
        const d = new Date(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()));
        const dayNum = d.getUTCDay() || 7;
        d.setUTCDate(d.getUTCDate() + 4 - dayNum);
        const yearStart = new Date(Date.UTC(d.getUTCFullYear(), 0, 1));
        return Math.ceil((((d - yearStart) / 86400000) + 1) / 7);
    }

    function weekNumberForRow(row) {
        const thursday = new Date(
            root.gridStart.getFullYear(),
            root.gridStart.getMonth(),
            root.gridStart.getDate() + row * 7 + 4,
            12
        );
        return root.isoWeekNumber(thursday);
    }

    function stepMonth(direction) {
        root.monthShift += direction;
    }

    function resetMonth() {
        root.monthShift = 0;
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: (event) => {
            if (event.angleDelta.y > 0)
                root.stepMonth(-1);
            else if (event.angleDelta.y < 0)
                root.stepMonth(1);
            event.accepted = true;
        }
    }

    // Header: month pill on the left, navigation chevrons on the right.
    RowLayout {
        id: headerRow
        Layout.fillWidth: true
        spacing: 5

        CalendarHeaderButton {
            clip: true
            buttonText: `${root.monthShift != 0 ? "• " : ""}${root.viewingDate.toLocaleDateString(Qt.locale(), "MMMM yyyy")}`
            colBackground: "transparent"
            colBackgroundHover: root.monthShift !== 0 ? Appearance.colors.colLayer3Hover : "transparent"
            colRipple: root.monthShift !== 0 ? Appearance.colors.colLayer3Active : "transparent"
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
            colBackground: Appearance.colors.colLayer3Hover
            colBackgroundHover: Appearance.colors.colLayer3Active
            colRipple: Appearance.colors.colLayer3Active
            onClicked: root.stepMonth(-1)
            contentItem: MaterialSymbol {
                text: "chevron_left"
                iconSize: Appearance.font.pixelSize.larger
                horizontalAlignment: Text.AlignHCenter
                color: Appearance.colors.colOnLayer1
            }
        }

        CalendarHeaderButton {
            forceCircle: true
            colBackground: Appearance.colors.colLayer3Hover
            colBackgroundHover: Appearance.colors.colLayer3Active
            colRipple: Appearance.colors.colLayer3Active
            onClicked: root.stepMonth(1)
            contentItem: MaterialSymbol {
                text: "chevron_right"
                iconSize: Appearance.font.pixelSize.larger
                horizontalAlignment: Text.AlignHCenter
                color: Appearance.colors.colOnLayer1
            }
        }
    }

    // Year progress.
    RowLayout {
        id: yearProgressRow
        Layout.fillWidth: true
        Layout.topMargin: 5
        Layout.bottomMargin: 5
        visible: !root.hideYearProgress
        spacing: 8

        StyledText {
            Layout.alignment: Qt.AlignVCenter
            text: `${DateTime.clock.date.getFullYear()}`
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: Appearance.colors.colSubtext
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            implicitHeight: 6
            radius: height / 2
            color: ColorUtils.transparentize(Appearance.colors.colOutlineVariant, 0.65)

            Rectangle {
                width: parent.width * root.yearProgress
                height: parent.height
                radius: parent.radius
                color: Appearance.colors.colAccent

                Behavior on width {
                    NumberAnimation {
                        duration: Appearance.animation.elementMoveFast.duration
                        easing.type: Appearance.animation.elementMoveFast.type
                        easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
                    }
                }
            }
        }

        StyledText {
            Layout.alignment: Qt.AlignVCenter
            text: `${root.yearProgressPercent}%`
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: Appearance.colors.colOnLayer1
        }
    }

    // Weekday header with the week-number gutter.
    Row {
        id: weekdayRow
        Layout.alignment: Qt.AlignHCenter
        spacing: 0

        Item {
            width: root.weekColumnWidth
            height: 18

            StyledText {
                anchors.centerIn: parent
                text: "W"
                font.pixelSize: Appearance.font.pixelSize.smaller
                font.weight: Font.DemiBold
                color: Appearance.colors.colSubtext
            }
        }

        Item {
            width: root.gutterWidth
            height: 18
        }

        Row {
            spacing: root.cellSpacing

            Repeater {
                model: CalendarLayout.weekDays

                StyledText {
                    required property var modelData

                    width: root.cellWidth
                    height: 18
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: modelData.day
                    font.pixelSize: Appearance.font.pixelSize.small
                    font.weight: Font.DemiBold
                    color: Appearance.colors.colOnLayer1
                }
            }
        }
    }

    // Six week rows: week number gutter + near-square day cells.
    Repeater {
        model: 6

        Row {
            id: weekRow
            required property int index

            Layout.alignment: Qt.AlignHCenter
            spacing: 0

            StyledText {
                width: root.weekColumnWidth
                height: root.cellHeight
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: root.weekNumberForRow(weekRow.index)
                font.pixelSize: Appearance.font.pixelSize.smaller
                color: Appearance.colors.colSubtext
            }

            Item {
                width: root.gutterWidth
                height: root.cellHeight
            }

            Row {
                spacing: root.cellSpacing

                Repeater {
                    model: 7

                    CalendarDayButton {
                        readonly property var dayData: root.calendarLayout[weekRow.index][index]

                        width: root.cellWidth
                        height: root.cellHeight
                        day: dayData.day
                        isToday: dayData.today
                    }
                }
            }
        }
    }
}
