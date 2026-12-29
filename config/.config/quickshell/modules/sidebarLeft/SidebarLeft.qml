import "root:/"
import "root:/services"
import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/modules/sidebar"
import "root:/modules/sidebarRight/calendar"
import "root:/modules/sidebarRight/todo"
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Scope {
    id: root

    readonly property bool open: GlobalStates.activeLeftSidebar === "clock"

    SidebarPanel {
        panelId: "clock"
        side: "left"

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
                                text: "schedule"
                                iconSize: 28
                                color: Appearance.m3colors.m3onSecondaryContainer
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            StyledText {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: qsTr("Clock")
                                font.family: Appearance.font.family.title
                                font.pixelSize: Appearance.font.pixelSize.huge
                                color: Appearance.colors.colOnLayer0
                            }

                            StyledText {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: Qt.locale().toString(DateTime.clock.date, "dddd, d MMMM yyyy")
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.colors.colSubtext
                            }
                        }
                    }

                    // Clock
                    SidebarCard {
                        title: qsTr("Clock")
                        iconName: "schedule"

                        ClockPanel {}
                    }

                    // Weather
                    SidebarCard {
                        title: qsTr("Weather")
                        iconName: "partly_cloudy_day"

                        WeatherPanel {}
                    }

                    // Calendar
                    SidebarCard {
                        title: qsTr("Calendar")
                        iconName: "calendar_month"

                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: calendarWidget.implicitHeight

                            CalendarWidget {
                                id: calendarWidget
                                anchors.horizontalCenter: parent.horizontalCenter
                                height: implicitHeight
                            }
                        }
                    }

                    // To Do
                    SidebarCard {
                        title: qsTr("To Do")
                        iconName: "checklist"
                        trailingText: {
                            const remaining = Todo.list.filter(task => !task.done).length;
                            return remaining === 0 ? qsTr("All done") : `${remaining} ${qsTr("open")}`;
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 260

                            TodoWidget {
                                anchors.fill: parent
                            }
                        }
                    }

                    Item {
                        Layout.preferredHeight: 4
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "sidebarLeft"

        function toggle(): void {
            GlobalStates.toggleLeftSidebar("clock");
        }

        function open(): void {
            GlobalStates.openLeftSidebar("clock");
        }

        function close(): void {
            GlobalStates.closeLeftSidebar();
        }
    }
}
