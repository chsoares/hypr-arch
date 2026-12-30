import "root:/"
import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/services"
import "./productivity"
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

/**
 * Left sidebar productivity card: To Do / Alarms / Timers tabs.
 */
Rectangle {
    id: root
    radius: Appearance.rounding.normal
    color: Appearance.colors.colLayer2
    clip: true

    property int selectedTab: GlobalStates.leftSidebarTab
    readonly property var tabButtonList: [
        {"icon": "checklist", "name": qsTr("To Do")},
        {"icon": "reminder", "name": qsTr("Alarms")},
        {"icon": "timer", "name": qsTr("Timers")}
    ]

    onSelectedTabChanged: GlobalStates.leftSidebarTab = selectedTab

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 0

        PrimaryTabBar {
            id: tabBar
            tabButtonList: root.tabButtonList
            showLabels: false
            indicatorMinWidth: 56
            colIndicator: Appearance.colors.colAccent
            externalTrackedTab: root.selectedTab

            function onCurrentIndexChanged(currentIndex) {
                root.selectedTab = currentIndex;
            }
        }

        SwipeView {
            id: swipeView
            Layout.topMargin: 6
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10
            currentIndex: root.selectedTab
            onCurrentIndexChanged: {
                tabBar.enableIndicatorAnimation = true;
                root.selectedTab = currentIndex;
            }
            clip: true

            TodoTab {}
            RemindersTab {}
            TimersTab {}
        }
    }
}
