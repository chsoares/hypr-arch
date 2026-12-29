import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/modules/sidebarRight/calendar/calendar_layout.js" as CalendarLayout
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: root

    Layout.fillWidth: true
    spacing: 8

    property int monthShift: 0
    property var viewingDate: CalendarLayout.getDateInXMonthsTime(monthShift)
    property var calendarLayout: CalendarLayout.getCalendarLayout(viewingDate, monthShift === 0)
    readonly property string monthLabel: viewingDate.toLocaleDateString(Qt.locale(), "MMMM yyyy")

    function previousMonth() {
        monthShift--;
    }

    function nextMonth() {
        monthShift++;
    }

    component CalendarNavButton: RippleButton {
        id: navButton
        property string iconName: ""

        implicitWidth: 30
        implicitHeight: 30
        buttonRadius: Appearance.rounding.full
        colBackground: "transparent"
        colBackgroundHover: Appearance.colors.colLayer3Hover
        colRipple: Appearance.colors.colLayer3Active

        contentItem: MaterialSymbol {
            anchors.centerIn: parent
            text: navButton.iconName
            iconSize: Appearance.font.pixelSize.larger
            color: Appearance.colors.colOnLayer1
        }
    }

    // Month header: title centered, navigation chevrons at the grid edges.
    RowLayout {
        Layout.fillWidth: true
        spacing: 4

        CalendarNavButton {
            iconName: "chevron_left"
            onClicked: root.previousMonth()

            StyledToolTip {
                content: qsTr("Previous month")
            }
        }

        RippleButton {
            Layout.fillWidth: true
            implicitHeight: 30
            buttonRadius: Appearance.rounding.small
            colBackground: "transparent"
            colBackgroundHover: Appearance.colors.colLayer3Hover
            colRipple: Appearance.colors.colLayer3Active
            onClicked: {
                if (root.monthShift !== 0)
                    root.monthShift = 0;
            }

            contentItem: StyledText {
                horizontalAlignment: Text.AlignHCenter
                text: (root.monthShift !== 0 ? "• " : "") + root.monthLabel
                font.pixelSize: Appearance.font.pixelSize.large
                color: Appearance.colors.colOnLayer1
            }

            StyledToolTip {
                content: qsTr("Jump to current month")
                extraVisibleCondition: root.monthShift !== 0
            }
        }

        CalendarNavButton {
            iconName: "chevron_right"
            onClicked: root.nextMonth()

            StyledToolTip {
                content: qsTr("Next month")
            }
        }
    }

    // Weekday labels: equal columns matching the day grid.
    RowLayout {
        Layout.fillWidth: true
        spacing: 0

        Repeater {
            model: CalendarLayout.weekDays

            StyledText {
                required property var modelData

                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: modelData.day.toUpperCase()
                font.pixelSize: Appearance.font.pixelSize.smaller
                font.letterSpacing: 1
                font.weight: Font.DemiBold
                color: Appearance.colors.colSubtext
            }
        }
    }

    // Month grid: full-width, 7 equal columns.
    Repeater {
        model: 6

        RowLayout {
            id: weekRow
            required property int index

            Layout.fillWidth: true
            spacing: 0

            Repeater {
                model: 7

                RippleButton {
                    id: dayButton
                    required property int index

                    readonly property var dayData: root.calendarLayout[weekRow.index][dayButton.index]

                    Layout.fillWidth: true
                    implicitHeight: 34
                    buttonRadius: Appearance.rounding.small
                    toggled: dayData.today === 1
                    colBackground: "transparent"
                    colBackgroundHover: Appearance.colors.colLayer3Hover
                    colRipple: Appearance.colors.colLayer3Active
                    colBackgroundToggled: Appearance.colors.colPrimary
                    colBackgroundToggledHover: Appearance.colors.colPrimaryHover
                    colRippleToggled: Appearance.colors.colPrimaryActive

                    contentItem: StyledText {
                        anchors.fill: parent
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: dayButton.dayData.day
                        font.pixelSize: Appearance.font.pixelSize.normal
                        font.weight: dayButton.dayData.today === 1 ? Font.DemiBold : Font.Normal
                        color: dayButton.dayData.today === 1
                            ? Appearance.m3colors.m3onPrimary
                            : dayButton.dayData.today === -1
                                ? Appearance.colors.colOutlineVariant
                                : Appearance.colors.colOnLayer1
                    }
                }
            }
        }
    }
}
