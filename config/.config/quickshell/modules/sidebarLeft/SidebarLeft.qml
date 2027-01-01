import "root:/"
import "root:/services"
import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/modules/sidebar"
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Scope {
    id: root

    readonly property bool open: GlobalStates.activeLeftSidebar === "clock"
    readonly property var panelMonitor: {
        const monitors = Hyprland.monitors?.values ?? [];
        return monitors.find(monitor => monitor.name === GlobalStates.panelScreenName) ?? null;
    }
    readonly property real monitorLogicalHeight: panelMonitor
        ? Number(panelMonitor.height) / Math.max(1, Number(panelMonitor.scale))
        : 0
    readonly property bool showProductivity: root.monitorLogicalHeight <= 0
        || root.monitorLogicalHeight >= 1079.5

    // Fit solver, in priority order:
    // 1) below 1080 effective height, hide the productivity panel;
    // 2) if weather + calendar still do not fit, trim weather forecast days;
    // 3) then the calendar year-progress bar;
    // 4) then the weather city picker;
    // 5) if it still does not fit, the sidebar Flickable scrolls.
    function fitsWithCuts(hideForecast, hideYearProgress, hideCity) {
        if (leftFlickable.height <= 0)
            return true;
        let total = heroRow.implicitHeight + 2;
        total += weatherCard.padding * 2
            + weatherPanel.contentHeight(hideForecast, hideCity);
        total += calendarCard.padding * 2
            + calendarPanel.contentHeight(hideYearProgress);
        if (root.showProductivity)
            total += 220;
        const itemCount = 3 + (root.showProductivity ? 1 : 0);
        total += Math.max(0, itemCount - 1) * contentColumn.spacing;
        return total <= leftFlickable.height + 0.5;
    }

    readonly property bool hideForecast: leftFlickable.height > 0
        && !root.fitsWithCuts(false, false, false)
    readonly property bool hideYearProgress: root.hideForecast
        && !root.fitsWithCuts(true, false, false)
    readonly property bool hideCity: root.hideYearProgress
        && !root.fitsWithCuts(true, true, false)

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

        Flickable {
            id: leftFlickable
            anchors.fill: parent
            contentWidth: width
            contentHeight: Math.max(height, contentColumn.implicitHeight)
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
            }

            ColumnLayout {
                id: contentColumn
                width: leftFlickable.width
                height: root.showProductivity
                    ? Math.max(leftFlickable.height, implicitHeight)
                    : implicitHeight
                spacing: 12

                // Hero
                RowLayout {
                    id: heroRow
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
                    id: weatherCard
                    WeatherPanel {
                        id: weatherPanel
                        hideCity: root.hideCity
                        hideForecast: root.hideForecast
                    }
                }

                // Calendar
                SidebarCard {
                    id: calendarCard
                    CalendarPanel {
                        id: calendarPanel
                        hideYearProgress: root.hideYearProgress
                    }
                }

                // Productivity: only shown on >= 1080 effective height
                ProductivityPanel {
                    id: productivityPanel
                    visible: root.showProductivity
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredHeight: 220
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

    GlobalShortcut {
        name: "sidebarLeftToggle"
        description: qsTr("Toggles left sidebar on press")

        onPressed: {
            GlobalStates.toggleLeftSidebar("clock");
        }
    }
}
