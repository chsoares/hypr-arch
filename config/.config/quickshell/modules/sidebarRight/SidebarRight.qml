import "root:/"
import "root:/services"
import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/modules/common/functions/string_utils.js" as StringUtils
import "root:/modules/common/functions/file_utils.js" as FileUtils
import "root:/modules/sidebar"
import "./quickToggles/"
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects
import Qt5Compat.GraphicalEffects
import Quickshell.Io
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root
    property int sidebarPadding: 15
    property string settingsQmlPath: FileUtils.trimFileProtocol(`${Directories.config}/quickshell/settings.qml`)

    SidebarPanel {
        id: panel
        panelId: "main"

        ColumnLayout {
            anchors.fill: parent
            spacing: root.sidebarPadding

            RowLayout {
                Layout.fillHeight: false
                Layout.fillWidth: true
                spacing: 12
                Layout.topMargin: 2
                Layout.bottomMargin: 0

                Rectangle {
                    Layout.preferredWidth: 48
                    Layout.preferredHeight: 48
                    radius: 16
                    color: Appearance.colors.colSecondaryContainer

                    CustomIcon {
                        id: distroIcon
                        anchors.centerIn: parent
                        width: 32
                        height: 32
                        source: SystemInfo.distroIcon
                    }
                    ColorOverlay {
                        anchors.fill: distroIcon
                        source: distroIcon
                        color: Appearance.colors.colOnSecondaryContainer
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: SystemInfo.hostname
                        font.family: Appearance.font.family.title
                        font.pixelSize: Appearance.font.pixelSize.huge
                        color: Appearance.colors.colOnLayer0
                    }

                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: StringUtils.format(qsTr("Uptime: {0}"), DateTime.uptime)
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.colors.colSubtext
                    }
                }

                ButtonGroup {
                    Layout.alignment: Qt.AlignVCenter
                    QuickToggleButton {
                        baseWidth: 40
                        baseHeight: 40
                        iconSize: Appearance.font.pixelSize.larger
                        toggled: false
                        buttonIcon: "restart_alt"
                        onClicked: {
                            Hyprland.dispatch('reload')
                            Quickshell.reload(true)
                        }
                        StyledToolTip {
                            content: qsTr("Reload Hyprland & Quickshell")
                        }
                    }
                    QuickToggleButton {
                        baseWidth: 40
                        baseHeight: 40
                        iconSize: Appearance.font.pixelSize.larger
                        toggled: false
                        buttonIcon: "flare"
                        onClicked: {
                            Quickshell.execDetached(["kitty", "-e", "fish", "-c", "source ~/.config/quickshell/scripts/housekeeping.fish; read -P 'Press any key to continue...'"])
                            GlobalStates.closeRightSidebar()
                        }
                        StyledToolTip {
                            content: qsTr("Update & Housekeeping")
                        }
                    }
                    QuickToggleButton {
                        baseWidth: 40
                        baseHeight: 40
                        iconSize: Appearance.font.pixelSize.larger
                        toggled: false
                        buttonIcon: "settings"
                        onClicked: {
                            GlobalStates.closeRightSidebar()
                            Quickshell.execDetached(["qs", "-p", root.settingsQmlPath])
                        }
                        StyledToolTip {
                            content: qsTr("Settings")
                        }
                    }
                    QuickToggleButton {
                        baseWidth: 40
                        baseHeight: 40
                        iconSize: Appearance.font.pixelSize.larger
                        toggled: false
                        buttonIcon: "power_settings_new"
                        onClicked: {
                            Hyprland.dispatch('hl.dsp.global("quickshell:sessionOpen")')
                        }
                        StyledToolTip {
                            content: qsTr("Session")
                        }
                    }
                }
            }

            ButtonGroup {
                Layout.alignment: Qt.AlignHCenter
                spacing: 5
                padding: 5
                color: Appearance.colors.colLayer1

                NetworkToggle {}
                BluetoothToggle {}
                NightLight {}
                GameMode {}
                PasswordlessSudoToggle {}
                IdleInhibitor {}
            }

            // Center widget group
            CenterWidgetGroup {
                focus: panel.open
                Layout.fillHeight: true
                Layout.fillWidth: true
            }

            BottomWidgetGroup {
                Layout.fillHeight: false
                Layout.fillWidth: true
                Layout.preferredHeight: implicitHeight
            }
        }
    }


    IpcHandler {
        target: "sidebarPanels"

        function open(panel: string): void {
            GlobalStates.openRightSidebar(panel);
        }

        function closeAll(): void {
            GlobalStates.closeRightSidebar();
        }

        function toggle(panel: string): void {
            GlobalStates.toggleRightSidebar(panel);
        }
    }

    IpcHandler {
        target: "sidebarRight"

        function toggle(): void {
            if (GlobalStates.activeRightSidebar === "main") {
                GlobalStates.closeRightSidebar();
            } else {
                GlobalStates.openRightSidebar("main");
                Notifications.timeoutAll();
            }
        }

        function close(): void {
            GlobalStates.closeRightSidebar();
        }

        function open(): void {
            GlobalStates.openRightSidebar("main");
            Notifications.timeoutAll();
        }
    }

    GlobalShortcut {
        name: "sidebarRightToggle"
        description: qsTr("Toggles right sidebar on press")

        onPressed: {
            if (GlobalStates.activeRightSidebar === "main") {
                GlobalStates.closeRightSidebar();
            } else {
                GlobalStates.openRightSidebar("main");
                Notifications.timeoutAll();
            }
        }
    }
    GlobalShortcut {
        name: "sidebarRightOpen"
        description: qsTr("Opens right sidebar on press")

        onPressed: {
            GlobalStates.openRightSidebar("main");
            Notifications.timeoutAll();
        }
    }
    GlobalShortcut {
        name: "sidebarRightClose"
        description: qsTr("Closes right sidebar on press")

        onPressed: {
            GlobalStates.closeRightSidebar();
        }
    }

}
