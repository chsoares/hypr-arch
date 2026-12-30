import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/services"
import "./calendar"
import "./updates"
import "./resources"
import "./system"
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

Rectangle {
    id: root
    radius: Appearance.rounding.normal
    color: Appearance.colors.colLayer2
    clip: true

    // Updates/Resources fit the six 60px resource rows exactly; System gets a
    // little more height for the extra wrapped values.
    readonly property real expandedHeight: root.tabs[root.selectedTab]?.height ?? 382
    implicitHeight: collapsed ? collapsedBottomWidgetGroupRow.implicitHeight : expandedHeight
    property int selectedTab: 0
    property bool collapsed: Persistent.states.sidebar.bottomGroup.collapsed
    property var tabs: [
        {"type": "updates", "name": qsTr("Updates"), "icon": "package_2", "height": 382, "widget": updatesWidget},
        {"type": "resources", "name": qsTr("Resources"), "icon": "memory", "height": 382, "widget": resourcesWidget},
        {"type": "system", "name": qsTr("System"), "icon": "computer", "height": 454, "widget": systemWidget}
    ]

    Behavior on implicitHeight {
        NumberAnimation {
            duration: Appearance.animation.elementMove.duration
            easing.type: Appearance.animation.elementMove.type
            easing.bezierCurve: Appearance.animation.elementMove.bezierCurve
        }
    }

    function setCollapsed(state) {
        Persistent.states.sidebar.bottomGroup.collapsed = state
        if (collapsed) {
            bottomWidgetGroupRow.opacity = 0
        }
        else {
            collapsedBottomWidgetGroupRow.opacity = 0
        }
        collapseCleanFadeTimer.start()
    }

    function collapsedSummary(): string {
        const tab = root.tabs[root.selectedTab];
        if (!tab)
            return "";
        if (tab.type === "updates") {
            if (Updates.isLoading)
                return `${tab.name} • ${qsTr("Checking...")}`;
            const count = Updates.packagesList.length;
            return count > 0
                ? `${tab.name} • ${count} ${qsTr("updates")}`
                : `${tab.name} • ${qsTr("Up to date")}`;
        }
        if (tab.type === "resources") {
            const cpu = Math.round((ResourceUsage.cpuUsage ?? 0) * 100);
            const ram = Math.round((ResourceUsage.memoryUsedPercentage ?? 0) * 100);
            return `${tab.name} • ${qsTr("CPU")} ${cpu}% • ${qsTr("RAM")} ${ram}%`;
        }
        return tab.name;
    }

    Timer {
        id: collapseCleanFadeTimer
        interval: Appearance.animation.elementMove.duration / 2
        repeat: false
        onTriggered: {
            if(collapsed) collapsedBottomWidgetGroupRow.opacity = 1
            else bottomWidgetGroupRow.opacity = 1
        }
    }

    Keys.onPressed: (event) => {
        if ((event.key === Qt.Key_PageDown || event.key === Qt.Key_PageUp)
            && event.modifiers === Qt.ControlModifier) {
            if (event.key === Qt.Key_PageDown)
                root.selectedTab = Math.min(root.selectedTab + 1, root.tabs.length - 1);
            else if (event.key === Qt.Key_PageUp)
                root.selectedTab = Math.max(root.selectedTab - 1, 0);
            event.accepted = true;
        }
    }

    // Collapsed summary row
    RowLayout {
        id: collapsedBottomWidgetGroupRow
        opacity: collapsed ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation {
                id: collapsedBottomWidgetGroupRowFade
                duration: Appearance.animation.elementMove.duration / 2
                easing.type: Appearance.animation.elementMove.type
                easing.bezierCurve: Appearance.animation.elementMove.bezierCurve
            }
        }

        spacing: 15

        CalendarHeaderButton {
            Layout.margins: 10
            Layout.rightMargin: 0
            forceCircle: true
            onClicked: {
                root.setCollapsed(false)
            }
            contentItem: MaterialSymbol {
                text: "keyboard_arrow_up"
                iconSize: Appearance.font.pixelSize.larger
                horizontalAlignment: Text.AlignHCenter
                color: Appearance.colors.colOnLayer1
            }
        }

        StyledText {
            Layout.margins: 10
            Layout.leftMargin: 0
            text: root.collapsedSummary()
            font.pixelSize: Appearance.font.pixelSize.large
            color: Appearance.colors.colOnLayer1
        }
    }

    // Expanded tabs row
    RowLayout {
        id: bottomWidgetGroupRow

        opacity: collapsed ? 0 : 1
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation {
                id: bottomWidgetGroupRowFade
                duration: Appearance.animation.elementMove.duration / 2
                easing.type: Appearance.animation.elementMove.type
                easing.bezierCurve: Appearance.animation.elementMove.bezierCurve
            }
        }

        anchors.fill: parent
        spacing: 10

        // Navigation rail
        Item {
            Layout.fillHeight: true
            Layout.fillWidth: false
            Layout.leftMargin: 10
            Layout.topMargin: 10
            width: tabBar.width

            NavigationRailTabArray {
                id: tabBar
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 5
                currentIndex: root.selectedTab
                expanded: false
                Repeater {
                    model: root.tabs
                    NavigationRailButton {
                        showToggledHighlight: false
                        toggled: root.selectedTab == index
                        buttonText: modelData.name
                        buttonIcon: modelData.icon
                        onClicked: {
                            root.selectedTab = index
                        }
                    }
                }
            }

            // Collapse button
            CalendarHeaderButton {
                anchors.left: parent.left
                anchors.top: parent.top
                forceCircle: true
                onClicked: {
                    root.setCollapsed(true)
                }
                contentItem: MaterialSymbol {
                    text: "keyboard_arrow_down"
                    iconSize: Appearance.font.pixelSize.larger
                    horizontalAlignment: Text.AlignHCenter
                    color: Appearance.colors.colOnLayer1
                }
            }
        }

        // Content area: vertical slide between tabs.
        Item {
            id: tabStack
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            Repeater {
                id: tabRepeater
                model: tabs

                Item {
                    id: tabItem
                    property int tabIndex: index
                    property var tabLoader: tabLoader

                    width: tabStack.width
                    height: tabStack.height
                    opacity: root.selectedTab === tabIndex ? 1 : 0
                    y: root.selectedTab === tabIndex ? 0 : (tabIndex < root.selectedTab ? -tabStack.height : tabStack.height)

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 250
                            easing.type: Easing.OutCubic
                        }
                    }
                    Behavior on y {
                        NumberAnimation {
                            duration: 250
                            easing.type: Easing.OutCubic
                        }
                    }

                    Loader {
                        id: tabLoader
                        anchors.fill: parent
                        sourceComponent: modelData.widget
                        focus: root.selectedTab === tabItem.tabIndex
                    }
                }
            }
        }
    }

    Component {
        id: updatesWidget

        UpdatesList {
            anchors.fill: parent
        }
    }

    Component {
        id: resourcesWidget

        ResourceWidget {
            anchors.fill: parent
        }
    }

    Component {
        id: systemWidget

        SystemWidget {
            anchors.fill: parent
        }
    }
}
