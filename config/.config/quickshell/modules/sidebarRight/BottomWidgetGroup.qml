import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/services"
import "./updates"
import "./resources"
import "./system"
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

Rectangle {
    id: root
    radius: Appearance.rounding.normal
    color: Appearance.colors.colLayer2

    property int selectedTab: 0
    property var tabButtonList: [
        {"icon": "computer", "name": qsTr("System")},
        {"icon": "memory", "name": qsTr("Resources")},
        {"icon": "package_2", "name": qsTr("Updates")}
    ]

    implicitHeight: 338

    ColumnLayout {
        anchors.margins: 12
        anchors.fill: parent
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
            layer.enabled: true
            layer.effect: OpacityMask {
                maskSource: Rectangle {
                    width: swipeView.width
                    height: swipeView.height
                    radius: Appearance.rounding.small
                }
            }

            SystemWidget {}
            ResourceWidget {}
            UpdatesList {}
        }
    }
}
