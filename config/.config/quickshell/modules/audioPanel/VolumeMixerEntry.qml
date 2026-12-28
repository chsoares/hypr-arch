import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/services"
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire

Rectangle {
    id: root
    required property PwNode node
    PwObjectTracker { objects: [ node ] }

    readonly property bool muted: root.node?.audio?.muted ?? false
    readonly property real volume: root.node?.audio?.volume ?? 0
    readonly property string appName: {
        const props = root.node?.properties ?? {};
        let app = props["application.name"] ?? (root.node?.description ?? "");
        if (!app || app.length === 0)
            app = root.node?.name ?? qsTr("Unknown application");
        const media = props["media.name"];
        return media !== undefined && media.length > 0 ? `${app} • ${media}` : app;
    }

    color: Appearance.colors.colLayer2
    radius: Appearance.rounding.small
    implicitHeight: column.implicitHeight + 16

    ColumnLayout {
        id: column
        anchors.fill: parent
        anchors.margins: 8
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            RippleButton {
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                buttonRadius: 14
                onClicked: {
                    if (root.node?.audio)
                        root.node.audio.muted = !root.node.audio.muted;
                }

                contentItem: MaterialSymbol {
                    anchors.centerIn: parent
                    text: root.muted ? "volume_off" : "volume_up"
                    iconSize: Appearance.font.pixelSize.large
                    color: root.muted ? Appearance.colors.colOnLayer2Disabled : Appearance.colors.colOnLayer2
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }

                StyledToolTip {
                    content: root.muted ? qsTr("Unmute") : qsTr("Mute")
                }
            }

            StyledText {
                Layout.fillWidth: true
                elide: Text.ElideRight
                font.pixelSize: Appearance.font.pixelSize.normal
                color: root.muted ? Appearance.colors.colOnLayer2Disabled : Appearance.colors.colOnLayer2
                text: root.appName
            }

            StyledText {
                font.pixelSize: Appearance.font.pixelSize.small
                color: Appearance.colors.colSubtext
                text: `${Math.round(root.volume * 100)}%`
            }
        }

        StyledSlider {
            Layout.fillWidth: true
            Layout.preferredHeight: 12
            scale: 0.4
            trackHeight: 6
            handleHeight: 16
            handleWidth: 3
            backgroundDotSize: 2
            backgroundDotMargins: 2
            from: 0
            to: 1.5
            enabled: !root.muted
            opacity: root.muted ? 0.5 : 1.0
            value: root.volume
            onValueChanged: {
                if (root.node?.audio)
                    root.node.audio.volume = value;
            }
        }
    }
}
