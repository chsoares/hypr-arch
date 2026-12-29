import "root:/"
import "root:/services"
import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/modules/sidebar"
import "root:/modules/sidebarRight/todo"
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Scope {
    id: root

    readonly property bool open: GlobalStates.activeLeftSidebar === "clock"
    property string currentTime: root.formatTime(new Date())
    property string currentDate: Qt.locale().toString(DateTime.clock.date, "dddd, d MMMM yyyy")

    function formatTime(now) {
        const format = Config.options?.time?.format ?? "hh:mm";
        let withSeconds;
        if (format.includes(" AP")) {
            withSeconds = format.replace(" AP", ":ss AP");
        } else if (format.includes(" ap")) {
            withSeconds = format.replace(" ap", ":ss ap");
        } else {
            withSeconds = format + ":ss";
        }
        return Qt.locale().toString(now, withSeconds);
    }

    Timer {
        interval: 100
        running: true
        repeat: true
        onTriggered: {
            const now = new Date();
            root.currentTime = root.formatTime(now);
            root.currentDate = Qt.locale().toString(now, "dddd, d MMMM yyyy");
        }
    }

    SidebarPanel {
        panelId: "clock"
        side: "left"
        onNavigate: (direction) => {
            if (direction === 0)
                calendarPanel.resetMonth();
            else
                calendarPanel.stepMonth(direction);
        }

        ColumnLayout {
            id: contentColumn
            anchors.fill: parent
            spacing: 12

            // Hero
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 12
                Layout.rightMargin: 12
                Layout.topMargin: 2
                spacing: 12

                Rectangle {
                    Layout.preferredWidth: 48
                    Layout.preferredHeight: 48
                    radius: 16
                    color: Appearance.colors.colSecondaryContainer

                    MaterialSymbol {
                        anchors.centerIn: parent
                        text: "today"
                        iconSize: Appearance.sizes.sidebarHeroIconSize
                        color: Appearance.m3colors.m3onSecondaryContainer
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: root.currentTime
                        font.family: Appearance.font.family.title
                        font.pixelSize: Appearance.font.pixelSize.huge * 1.5
                        color: Appearance.colors.colOnLayer0
                    }

                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: root.currentDate
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.colors.colSubtext
                    }
                }
            }

            // Weather
            SidebarCard {
                WeatherPanel {}
            }

            // Calendar
            SidebarCard {
                CalendarPanel {
                    id: calendarPanel
                }
            }

            // To Do: takes the remaining vertical space
            SidebarCard {
                Layout.fillHeight: true
                title: qsTr("To Do")
                iconName: "checklist"
                trailingText: {
                    const remaining = Todo.list.filter(task => !task.done).length;
                    return remaining === 0 ? qsTr("All done") : `${remaining} ${qsTr("open")}`;
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredHeight: 180

                    TodoWidget {
                        anchors.fill: parent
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
