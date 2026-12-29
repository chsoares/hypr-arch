import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "root:/services/"
import "root:/modules/common/"
import "root:/modules/common/widgets/"

ContentPage {
    forceWidth: true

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
                StyledToolTip {
                    content: "Hide resources, media, extra buttons and right-side indicators on secondary monitors"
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
                }
            }
        }

        ContentSubsection {
            title: "CPU"
            ConfigSelectionArray {
                currentValue: Config.options.bar.resources.cpu
                configOptionName: "bar.resources.cpu"
                onSelected: (newValue) => {
                    Config.options.bar.resources.cpu = newValue;
                }
                options: [
                    {"value": "always", "displayName": "Always"},
                    {"value": "threshold", "displayName": "Threshold"},
                    {"value": "off", "displayName": "Off"}
                ]
            }
            ConfigSpinBox {
                text: "Threshold (%)"
                value: Config.options.bar.resources.cpuThreshold
                from: 1
                to: 100
                stepSize: 1
                enabled: Config.options.bar.resources.cpu === "threshold"
                onValueChanged: {
                    Config.options.bar.resources.cpuThreshold = value;
                }
            }
        }

        ContentSubsection {
            title: "Memory"
            ConfigSelectionArray {
                currentValue: Config.options.bar.resources.memory
                configOptionName: "bar.resources.memory"
                onSelected: (newValue) => {
                    Config.options.bar.resources.memory = newValue;
                }
                options: [
                    {"value": "always", "displayName": "Always"},
                    {"value": "threshold", "displayName": "Threshold"},
                    {"value": "off", "displayName": "Off"}
                ]
            }
            ConfigSpinBox {
                text: "Threshold (%)"
                value: Config.options.bar.resources.memoryThreshold
                from: 1
                to: 100
                stepSize: 1
                enabled: Config.options.bar.resources.memory === "threshold"
                onValueChanged: {
                    Config.options.bar.resources.memoryThreshold = value;
                }
            }
        }

        ContentSubsection {
            title: "Disk"
            ConfigSelectionArray {
                currentValue: Config.options.bar.resources.disk
                configOptionName: "bar.resources.disk"
                onSelected: (newValue) => {
                    Config.options.bar.resources.disk = newValue;
                }
                options: [
                    {"value": "always", "displayName": "Always"},
                    {"value": "threshold", "displayName": "Threshold"},
                    {"value": "off", "displayName": "Off"}
                ]
            }
            ConfigSpinBox {
                text: "Threshold (%)"
                value: Config.options.bar.resources.diskThreshold
                from: 1
                to: 100
                stepSize: 1
                enabled: Config.options.bar.resources.disk === "threshold"
                onValueChanged: {
                    Config.options.bar.resources.diskThreshold = value;
                }
            }
        }

        ContentSubsection {
            title: "Temperature"
            ConfigSelectionArray {
                currentValue: Config.options.bar.resources.temperature
                configOptionName: "bar.resources.temperature"
                onSelected: (newValue) => {
                    Config.options.bar.resources.temperature = newValue;
                }
                options: [
                    {"value": "always", "displayName": "Always"},
                    {"value": "threshold", "displayName": "Threshold"},
                    {"value": "off", "displayName": "Off"}
                ]
            }
            ConfigSpinBox {
                text: "Threshold (°C)"
                value: Config.options.bar.resources.temperatureThreshold
                from: 30
                to: 100
                stepSize: 1
                enabled: Config.options.bar.resources.temperature === "threshold"
                onValueChanged: {
                    Config.options.bar.resources.temperatureThreshold = value;
                }
            }
        }

        ContentSubsection {
            title: "Download"
            ConfigSelectionArray {
                currentValue: Config.options.bar.resources.download
                configOptionName: "bar.resources.download"
                onSelected: (newValue) => {
                    Config.options.bar.resources.download = newValue;
                }
                options: [
                    {"value": "always", "displayName": "Always"},
                    {"value": "threshold", "displayName": "Threshold"},
                    {"value": "off", "displayName": "Off"}
                ]
            }
            ConfigSpinBox {
                text: "Threshold (%)"
                value: Config.options.bar.resources.downloadThreshold
                from: 1
                to: 100
                stepSize: 1
                enabled: Config.options.bar.resources.download === "threshold"
                onValueChanged: {
                    Config.options.bar.resources.downloadThreshold = value;
                }
            }
        }

        ContentSubsection {
            title: "Upload"
            ConfigSelectionArray {
                currentValue: Config.options.bar.resources.upload
                configOptionName: "bar.resources.upload"
                onSelected: (newValue) => {
                    Config.options.bar.resources.upload = newValue;
                }
                options: [
                    {"value": "always", "displayName": "Always"},
                    {"value": "threshold", "displayName": "Threshold"},
                    {"value": "off", "displayName": "Off"}
                ]
            }
            ConfigSpinBox {
                text: "Threshold (%)"
                value: Config.options.bar.resources.uploadThreshold
                from: 1
                to: 100
                stepSize: 1
                enabled: Config.options.bar.resources.upload === "threshold"
                onValueChanged: {
                    Config.options.bar.resources.uploadThreshold = value;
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
                StyledToolTip {
                    content: "Show the active media player in place of resources while something is playing"
                }
            }
        }

        ContentSubsection {
            title: "Workspaces"
            tooltip: "Tip: Hide icons and always show numbers for\nthe classic illogical-impulse experience"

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
}