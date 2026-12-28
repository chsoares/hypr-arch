import "root:/"
import "root:/services"
import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/modules/sidebar"
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Pipewire

Scope {
    id: root

    property bool showDeviceSelector: false
    property bool deviceSelectorInput: false
    property PwNode selectedDevice
    property int dialogMargins: 16

    readonly property var appPwNodes: Pipewire.nodes.values.filter(node => {
        return node.isSink && node.isStream;
    })

    function showDeviceSelectorDialog(input: bool) {
        root.deviceSelectorInput = input;
        root.selectedDevice = input ? Pipewire.defaultAudioSource : Pipewire.defaultAudioSink;
        root.showDeviceSelector = true;
    }

    SidebarPanel {
        panelId: "audio"

        Item {
            anchors.fill: parent

            Flickable {
                id: flickable
                anchors.fill: parent
                contentWidth: width
                contentHeight: contentColumn.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: contentColumn
                    width: flickable.width
                    spacing: 12

                    SectionCard {
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            AudioDeviceSelectorButton {
                                Layout.fillWidth: true
                                input: false
                                onClicked: root.showDeviceSelectorDialog(false)
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                RippleButton {
                                    Layout.preferredWidth: 28
                                    Layout.preferredHeight: 28
                                    buttonRadius: 14
                                    onClicked: {
                                        if (Audio.sink?.audio)
                                            Audio.sink.audio.muted = !Audio.sink.audio.muted;
                                    }
                                    contentItem: MaterialSymbol {
                                        anchors.centerIn: parent
                                        text: (Audio.sink?.audio?.muted ?? true) ? "volume_off" : "volume_up"
                                        iconSize: Appearance.font.pixelSize.large
                                        color: (Audio.sink?.audio?.muted ?? true) ? Appearance.colors.colOnLayer1Inactive : Appearance.colors.colOnLayer1
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                    StyledToolTip {
                                        content: (Audio.sink?.audio?.muted ?? true) ? qsTr("Unmute") : qsTr("Mute")
                                    }
                                }

                                StyledSlider {
                                    Layout.fillWidth: true
                                    scale: 0.85
                                    value: Audio.sink?.audio?.volume ?? 0
                                    enabled: !(Audio.sink?.audio?.muted ?? true)
                                    onValueChanged: {
                                        if (Audio.sink?.audio)
                                            Audio.sink.audio.volume = value;
                                    }
                                }

                                StyledText {
                                    Layout.preferredWidth: 42
                                    horizontalAlignment: Text.AlignRight
                                    font.pixelSize: Appearance.font.pixelSize.small
                                    color: Appearance.colors.colSubtext
                                    text: `${Math.round((Audio.sink?.audio?.volume ?? 0) * 100)}%`
                                }
                            }
                        }
                    }

                    SectionCard {
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            AudioDeviceSelectorButton {
                                Layout.fillWidth: true
                                input: true
                                onClicked: root.showDeviceSelectorDialog(true)
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                RippleButton {
                                    Layout.preferredWidth: 28
                                    Layout.preferredHeight: 28
                                    buttonRadius: 14
                                    onClicked: {
                                        if (Audio.source?.audio)
                                            Audio.source.audio.muted = !Audio.source.audio.muted;
                                    }
                                    contentItem: MaterialSymbol {
                                        anchors.centerIn: parent
                                        text: (Audio.source?.audio?.muted ?? true) ? "mic_off" : "mic"
                                        iconSize: Appearance.font.pixelSize.large
                                        color: (Audio.source?.audio?.muted ?? true) ? Appearance.colors.colOnLayer1Inactive : Appearance.colors.colOnLayer1
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                    StyledToolTip {
                                        content: (Audio.source?.audio?.muted ?? true) ? qsTr("Unmute microphone") : qsTr("Mute microphone")
                                    }
                                }

                                StyledSlider {
                                    Layout.fillWidth: true
                                    scale: 0.85
                                    value: Audio.source?.audio?.volume ?? 0
                                    enabled: !(Audio.source?.audio?.muted ?? true)
                                    onValueChanged: {
                                        if (Audio.source?.audio)
                                            Audio.source.audio.volume = value;
                                    }
                                }

                                StyledText {
                                    Layout.preferredWidth: 42
                                    horizontalAlignment: Text.AlignRight
                                    font.pixelSize: Appearance.font.pixelSize.small
                                    color: Appearance.colors.colSubtext
                                    text: `${Math.round((Audio.source?.audio?.volume ?? 0) * 100)}%`
                                }
                            }
                        }
                    }

                    SectionCard {
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                MaterialSymbol {
                                    text: "apps"
                                    iconSize: Appearance.font.pixelSize.larger
                                    color: Appearance.colors.colOnLayer1
                                }
                                StyledText {
                                    Layout.fillWidth: true
                                    font.pixelSize: Appearance.font.pixelSize.large
                                    color: Appearance.colors.colOnLayer1
                                    text: qsTr("Applications")
                                }
                                StyledText {
                                    font.pixelSize: Appearance.font.pixelSize.small
                                    color: Appearance.colors.colSubtext
                                    text: `${root.appPwNodes.length}`
                                }
                            }

                            Repeater {
                                model: root.appPwNodes

                                VolumeMixerEntry {
                                    Layout.fillWidth: true
                                    required property var modelData
                                    node: modelData
                                }
                            }

                            ColumnLayout {
                                visible: root.appPwNodes.length === 0
                                Layout.fillWidth: true
                                Layout.topMargin: 8
                                Layout.bottomMargin: 8
                                spacing: 5

                                MaterialSymbol {
                                    Layout.alignment: Qt.AlignHCenter
                                    iconSize: 45
                                    color: Appearance.colors.colSubtext
                                    text: "brand_awareness"
                                }
                                StyledText {
                                    Layout.alignment: Qt.AlignHCenter
                                    font.pixelSize: Appearance.font.pixelSize.normal
                                    color: Appearance.colors.colSubtext
                                    horizontalAlignment: Text.AlignHCenter
                                    text: qsTr("No audio source")
                                }
                            }
                        }
                    }
                }
            }

            // Device selector dialog
            Item {
                anchors.fill: parent
                z: 9999
                visible: root.showDeviceSelector

                Rectangle {
                    anchors.fill: parent
                    radius: Appearance.rounding.small
                    color: Appearance.colors.colLayer0
                    MouseArea {
                        hoverEnabled: true
                        anchors.fill: parent
                        preventStealing: true
                        propagateComposedEvents: false
                    }
                }

                Rectangle {
                    id: dialog
                    color: Appearance.colors.colSurfaceContainerHigh
                    radius: Appearance.rounding.normal
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: 20
                    implicitHeight: dialogColumnLayout.implicitHeight

                    ColumnLayout {
                        id: dialogColumnLayout
                        anchors.fill: parent
                        spacing: 16

                        StyledText {
                            Layout.topMargin: root.dialogMargins
                            Layout.leftMargin: root.dialogMargins
                            Layout.rightMargin: root.dialogMargins
                            Layout.alignment: Qt.AlignLeft
                            color: Appearance.m3colors.m3onSurface
                            font.pixelSize: Appearance.font.pixelSize.larger
                            text: root.deviceSelectorInput ? qsTr("Select input device") : qsTr("Select output device")
                        }

                        Rectangle {
                            color: Appearance.colors.colOutlineVariant
                            implicitHeight: 1
                            Layout.fillWidth: true
                            Layout.leftMargin: root.dialogMargins
                            Layout.rightMargin: root.dialogMargins
                        }

                        Flickable {
                            id: dialogFlickable
                            Layout.fillWidth: true
                            clip: true
                            implicitHeight: Math.min(300, devicesColumnLayout.implicitHeight)
                            contentHeight: devicesColumnLayout.implicitHeight

                            ColumnLayout {
                                id: devicesColumnLayout
                                width: dialogFlickable.width
                                spacing: 5

                                Repeater {
                                    model: ScriptModel {
                                        values: Pipewire.nodes.values.filter(node => {
                                            return !node.isStream && node.isSink !== root.deviceSelectorInput && node.audio;
                                        })
                                    }

                                    delegate: StyledRadioButton {
                                        id: radioButton
                                        required property var modelData
                                        Layout.leftMargin: root.dialogMargins
                                        Layout.rightMargin: root.dialogMargins
                                        Layout.fillWidth: true
                                        Layout.topMargin: 2
                                        Layout.bottomMargin: 2
                                        Layout.minimumHeight: 28
                                        description: modelData.description
                                        checked: modelData.id === root.selectedDevice?.id

                                        contentItem: Item {
                                            implicitHeight: Math.max(28, textItem.implicitHeight + 8)

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.margins: 4
                                                spacing: 8

                                                Rectangle {
                                                    Layout.fillWidth: false
                                                    Layout.alignment: Qt.AlignTop
                                                    Layout.topMargin: 4
                                                    width: 16
                                                    height: 16
                                                    radius: Appearance.rounding.full
                                                    border.color: radioButton.checked ? Appearance.colors.colPrimary : Appearance.m3colors.m3onSurfaceVariant
                                                    border.width: 2
                                                    color: "transparent"

                                                    Rectangle {
                                                        anchors.centerIn: parent
                                                        width: radioButton.checked ? 8 : 3
                                                        height: radioButton.checked ? 8 : 3
                                                        radius: Appearance.rounding.full
                                                        color: Appearance.colors.colPrimary
                                                        opacity: radioButton.checked ? 1 : 0
                                                    }
                                                }

                                                StyledText {
                                                    id: textItem
                                                    text: modelData.description
                                                    Layout.fillWidth: true
                                                    Layout.alignment: Qt.AlignVCenter
                                                    font.pixelSize: Appearance.font.pixelSize.small
                                                    wrapMode: Text.Wrap
                                                    color: Appearance.m3colors.m3onSurface
                                                }
                                            }
                                        }

                                        onCheckedChanged: {
                                            if (checked)
                                                root.selectedDevice = modelData;
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle {
                            color: Appearance.colors.colOutlineVariant
                            implicitHeight: 1
                            Layout.fillWidth: true
                            Layout.leftMargin: root.dialogMargins
                            Layout.rightMargin: root.dialogMargins
                        }

                        RowLayout {
                            Layout.bottomMargin: root.dialogMargins
                            Layout.leftMargin: root.dialogMargins
                            Layout.rightMargin: root.dialogMargins
                            Layout.alignment: Qt.AlignRight

                            DialogButton {
                                buttonText: qsTr("Cancel")
                                onClicked: {
                                    root.showDeviceSelector = false;
                                }
                            }
                            DialogButton {
                                buttonText: qsTr("OK")
                                onClicked: {
                                    root.showDeviceSelector = false;
                                    if (root.selectedDevice) {
                                        if (root.deviceSelectorInput) {
                                            Pipewire.preferredDefaultAudioSource = root.selectedDevice;
                                        } else {
                                            Pipewire.preferredDefaultAudioSink = root.selectedDevice;
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    component SectionCard: Rectangle {
        id: card
        Layout.fillWidth: true
        implicitHeight: cardColumn.implicitHeight + 24
        color: Appearance.colors.colLayer1
        radius: Appearance.rounding.normal
        clip: true
        default property alias content: cardColumn.data

        ColumnLayout {
            id: cardColumn
            anchors.fill: parent
            anchors.margins: 12
            spacing: 8
        }
    }
}
