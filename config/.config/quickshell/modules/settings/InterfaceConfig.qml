import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "root:/services/"
import "root:/modules/common/"
import "root:/modules/common/widgets/"

ContentPage {
    id: root
    forceWidth: true
    property bool resourcesAdvanced: false

    ContentSection {
        title: "Bar"

        ContentSubsection {
            title: "Multi-monitor"
            ConfigSwitch {
                text: 'Simplified bars on secondary monitors'
                checked: Config.options.bar.multiMonitorMode ?? false
                onCheckedChanged: {
                    Config.options.bar.multiMonitorMode = checked;
                }
            }
            
            MaterialTextField {
                Layout.fillWidth: true
                placeholderText: "Primary monitor name (e.g., DP-1, HDMI-A-1)"
                text: Config.options.bar.primaryMonitor
                onTextChanged: {
                    Config.options.bar.primaryMonitor = text;
                }
                enabled: Config.options.bar.multiMonitorMode
                visible: Config.options.bar.multiMonitorMode
            }
        }

        ContentSubsection {
            title: "Buttons"
            ConfigRow {
                uniform: true
                ConfigSwitch {
                    text: "Screen snip"
                    checked: Config.options.bar.utilButtons.showScreenSnip
                    onCheckedChanged: {
                        Config.options.bar.utilButtons.showScreenSnip = checked;
                    }
                }
                ConfigSwitch {
                    text: "Color picker"
                    checked: Config.options.bar.utilButtons.showColorPicker
                    onCheckedChanged: {
                        Config.options.bar.utilButtons.showColorPicker = checked;
                    }
                }
            }
            ConfigRow {
                uniform: true
                ConfigSwitch {
                    text: "Mic toggle"
                    checked: Config.options.bar.utilButtons.showMicToggle
                    onCheckedChanged: {
                        Config.options.bar.utilButtons.showMicToggle = checked;
                    }
                }
                ConfigSwitch {
                    text: "Keyboard toggle"
                    checked: Config.options.bar.utilButtons.showKeyboardToggle
                    onCheckedChanged: {
                        Config.options.bar.utilButtons.showKeyboardToggle = checked;
                    }
                }
            }
            ConfigRow {
                uniform: true
                ConfigSwitch {
                    text: "Dark/Light toggle"
                    checked: Config.options.bar.utilButtons.showDarkModeToggle
                    onCheckedChanged: {
                        Config.options.bar.utilButtons.showDarkModeToggle = checked;
                    }
                }
                ConfigSwitch {
                    opacity: 0
                    enabled: false
                }
            }
        }

        ContentSubsection {
            title: "Resources"
            ConfigSwitch {
                text: "Enable resources in bar"
                checked: Config.options.bar.resources.enable
                onCheckedChanged: {
                    Config.options.bar.resources.enable = checked;
                    if (!checked)
                        root.resourcesAdvanced = false;
                }
            }
            ConfigSwitch {
                visible: Config.options.bar.resources.enable
                text: "Warning colors"
                checked: Config.options.bar.resources.warningColors
                onCheckedChanged: {
                    Config.options.bar.resources.warningColors = checked;
                }
            }
            RippleButton {
                visible: Config.options.bar.resources.enable
                Layout.fillWidth: true
                implicitHeight: 35
                buttonRadius: Appearance.rounding.small
                colBackground: "transparent"
                colBackgroundHover: Appearance.colors.colLayer2Hover
                colRipple: Appearance.colors.colLayer2Active
                onClicked: root.resourcesAdvanced = !root.resourcesAdvanced

                contentItem: RowLayout {
                    spacing: 10
                    StyledText {
                        Layout.fillWidth: true
                        text: "Advanced"
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.colors.colOnSecondaryContainer
                    }
                    MaterialSymbol {
                        text: root.resourcesAdvanced ? "keyboard_arrow_up" : "keyboard_arrow_down"
                        iconSize: Appearance.font.pixelSize.larger
                        color: Appearance.colors.colOnSecondaryContainer
                    }
                }
            }
        }

        ContentSubsection {
            visible: Config.options.bar.resources.enable && root.resourcesAdvanced
            title: "CPU"
            ResourceModeRow {
                currentMode: Config.options.bar.resources.cpu
                threshold: Config.options.bar.resources.cpuThreshold
                from: 1
                to: 100
                unit: "%"
                onModeSelected: (newValue) => {
                    Config.options.bar.resources.cpu = newValue;
                }
                onThresholdEdited: (newValue) => {
                    Config.options.bar.resources.cpuThreshold = newValue;
                }
            }
        }

        ContentSubsection {
            visible: Config.options.bar.resources.enable && root.resourcesAdvanced
            title: "Memory"
            ResourceModeRow {
                currentMode: Config.options.bar.resources.memory
                threshold: Config.options.bar.resources.memoryThreshold
                from: 1
                to: 100
                unit: "%"
                onModeSelected: (newValue) => {
                    Config.options.bar.resources.memory = newValue;
                }
                onThresholdEdited: (newValue) => {
                    Config.options.bar.resources.memoryThreshold = newValue;
                }
            }
        }

        ContentSubsection {
            visible: Config.options.bar.resources.enable && root.resourcesAdvanced
            title: "Disk"
            ResourceModeRow {
                currentMode: Config.options.bar.resources.disk
                threshold: Config.options.bar.resources.diskThreshold
                from: 1
                to: 100
                unit: "%"
                onModeSelected: (newValue) => {
                    Config.options.bar.resources.disk = newValue;
                }
                onThresholdEdited: (newValue) => {
                    Config.options.bar.resources.diskThreshold = newValue;
                }
            }
        }

        ContentSubsection {
            visible: Config.options.bar.resources.enable && root.resourcesAdvanced
            title: "GPU"
            ResourceModeRow {
                currentMode: Config.options.bar.resources.gpu
                threshold: Config.options.bar.resources.gpuThreshold
                from: 1
                to: 100
                unit: "%"
                onModeSelected: (newValue) => {
                    Config.options.bar.resources.gpu = newValue;
                }
                onThresholdEdited: (newValue) => {
                    Config.options.bar.resources.gpuThreshold = newValue;
                }
            }
        }

        ContentSubsection {
            visible: Config.options.bar.resources.enable && root.resourcesAdvanced
            title: "VRAM"
            ResourceModeRow {
                currentMode: Config.options.bar.resources.vram
                threshold: Config.options.bar.resources.vramThreshold
                from: 1
                to: 100
                unit: "%"
                onModeSelected: (newValue) => {
                    Config.options.bar.resources.vram = newValue;
                }
                onThresholdEdited: (newValue) => {
                    Config.options.bar.resources.vramThreshold = newValue;
                }
            }
        }

        ContentSubsection {
            visible: Config.options.bar.resources.enable && root.resourcesAdvanced
            title: "Temperature"
            ResourceModeRow {
                currentMode: Config.options.bar.resources.temperature
                threshold: Config.options.bar.resources.temperatureThreshold
                from: 30
                to: 100
                unit: "°C"
                onModeSelected: (newValue) => {
                    Config.options.bar.resources.temperature = newValue;
                }
                onThresholdEdited: (newValue) => {
                    Config.options.bar.resources.temperatureThreshold = newValue;
                }
            }
        }

        ContentSubsection {
            visible: Config.options.bar.resources.enable && root.resourcesAdvanced
            title: "Download"
            ResourceModeRow {
                currentMode: Config.options.bar.resources.download
                threshold: Config.options.bar.resources.downloadThreshold
                from: 1
                to: 100
                unit: "%"
                onModeSelected: (newValue) => {
                    Config.options.bar.resources.download = newValue;
                }
                onThresholdEdited: (newValue) => {
                    Config.options.bar.resources.downloadThreshold = newValue;
                }
            }
        }

        ContentSubsection {
            visible: Config.options.bar.resources.enable && root.resourcesAdvanced
            title: "Upload"
            ResourceModeRow {
                currentMode: Config.options.bar.resources.upload
                threshold: Config.options.bar.resources.uploadThreshold
                from: 1
                to: 100
                unit: "%"
                onModeSelected: (newValue) => {
                    Config.options.bar.resources.upload = newValue;
                }
                onThresholdEdited: (newValue) => {
                    Config.options.bar.resources.uploadThreshold = newValue;
                }
            }
        }

        ContentSubsection {
            title: "Media"
            ConfigSwitch {
                text: "Show media in bar"
                checked: Config.options.bar.media.enable
                onCheckedChanged: {
                    Config.options.bar.media.enable = checked;
                }
            }
        }

        ContentSubsection {
            title: "Tray"
            ConfigSwitch {
                text: "Show tray icons"
                checked: Config.options.bar.tray.enabled
                onCheckedChanged: {
                    Config.options.bar.tray.enabled = checked;
                }
            }
        }

        ContentSubsection {
            title: "Workspaces"

            ConfigRow {
                uniform: true
                ConfigSwitch {
                    text: 'Show app icons'
                    checked: Config.options.bar.workspaces.showAppIcons
                    onCheckedChanged: {
                        Config.options.bar.workspaces.showAppIcons = checked;
                    }
                }
                ConfigSwitch {
                    text: 'Always show numbers'
                    checked: Config.options.bar.workspaces.alwaysShowNumbers
                    onCheckedChanged: {
                        Config.options.bar.workspaces.alwaysShowNumbers = checked;
                    }
                }
            }
            ConfigSpinBox {
                text: "Workspaces shown"
                value: Config.options.bar.workspaces.shown
                from: 1
                to: 30
                stepSize: 1
                onValueChanged: {
                    Config.options.bar.workspaces.shown = value;
                }
            }
            ConfigSpinBox {
                text: "Number show delay when pressing Super (ms)"
                value: Config.options.bar.workspaces.showNumberDelay
                from: 0
                to: 1000
                stepSize: 50
                onValueChanged: {
                    Config.options.bar.workspaces.showNumberDelay = value;
                }
            }
        }   
    }


    ContentSection {
        title: "Overview"
        ConfigSpinBox {
            text: "Scale (%)"
            value: Config.options.overview.scale * 100
            from: 1
            to: 100
            stepSize: 1
            onValueChanged: {
                Config.options.overview.scale = value / 100;
            }
        }
        ConfigRow {
            uniform: true
            ConfigSpinBox {
                text: "Rows"
                value: Config.options.overview.rows
                from: 1
                to: 20
                stepSize: 1
                onValueChanged: {
                    Config.options.overview.rows = value;
                }
            }
            ConfigSpinBox {
                text: "Columns"
                value: Config.options.overview.columns
                from: 1
                to: 20
                stepSize: 1
                onValueChanged: {
                    Config.options.overview.columns = value;
                }
            }
        }
        
    }

    component ResourceModeRow: RowLayout {
        id: row
        property string currentMode: "always"
        property int threshold: 80
        property int from: 1
        property int to: 100
        property string unit: "%"

        signal modeSelected(string newValue)
        signal thresholdEdited(int newValue)

        Layout.fillWidth: true
        spacing: 8

        ConfigSelectionArray {
            Layout.fillWidth: true
            currentValue: row.currentMode
            onSelected: (newValue) => row.modeSelected(newValue)
            options: [
                {"value": "always", "displayName": "Always"},
                {"value": "threshold", "displayName": "Threshold"},
                {"value": "off", "displayName": "Off"}
            ]
        }

        RowLayout {
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            visible: row.currentMode === "threshold"
            spacing: 5

            StyledSpinBox {
                Layout.alignment: Qt.AlignVCenter
                from: row.from
                to: row.to
                stepSize: 1
                value: row.threshold
                onValueChanged: row.thresholdEdited(value)
            }

            StyledText {
                Layout.alignment: Qt.AlignVCenter
                text: row.unit
                font.pixelSize: Appearance.font.pixelSize.small
                color: Appearance.colors.colOnSecondaryContainer
            }
        }
    }
}