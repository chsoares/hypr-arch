import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/services"
import "root:/modules/common/functions/string_utils.js" as StringUtils
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Hyprland

Item {
    id: root
    property bool borderless: Config.options.bar.borderless
    property real maxWidth: 320
    readonly property MprisPlayer activePlayer: MprisController.activePlayer
    readonly property string displayText: {
        const title = StringUtils.cleanMusicTitle(activePlayer?.trackTitle) || qsTr("No media");
        return activePlayer?.trackArtist ? `${title} • ${activePlayer.trackArtist}` : title;
    }
    readonly property real iconSize: 26
    readonly property real contentSpacing: 4
    readonly property real leftPadding: 8

    implicitWidth: Math.min(root.maxWidth, Math.ceil(root.leftPadding + root.iconSize + root.contentSpacing + titleText.implicitWidth))
    implicitHeight: Appearance.sizes.barHeight

    Timer {
        running: activePlayer?.playbackState == MprisPlaybackState.Playing
        interval: 1000
        repeat: true
        onTriggered: activePlayer.positionChanged()
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.MiddleButton | Qt.BackButton | Qt.ForwardButton | Qt.RightButton | Qt.LeftButton
        onPressed: (event) => {
            if (event.button === Qt.LeftButton) {
                Hyprland.dispatch('hl.dsp.global("quickshell:mediaControlsToggle")')
            } else if (event.button === Qt.RightButton) {
                MprisController.togglePlaying();
            } else if (event.button === Qt.BackButton) {
                MprisController.previous();
            } else if (event.button === Qt.ForwardButton || event.button === Qt.MiddleButton) {
                MprisController.next();
            }
        }
    }

    RowLayout {
        id: rowLayout
        anchors.fill: parent
        anchors.leftMargin: root.leftPadding
        spacing: root.contentSpacing

        CircularProgress {
            Layout.alignment: Qt.AlignVCenter
            lineWidth: 2
            value: activePlayer?.position / activePlayer?.length
            size: root.iconSize
            secondaryColor: Appearance.colors.colSecondaryContainer
            primaryColor: Appearance.m3colors.m3onSecondaryContainer

            MaterialSymbol {
                anchors.centerIn: parent
                fill: 0
                text: "music_note"
                iconSize: Appearance.font.pixelSize.normal
                color: Appearance.m3colors.m3onSecondaryContainer
            }
        }

        Item {
            id: marquee
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            readonly property real overflow: Math.max(0, titleText.implicitWidth - width)

            Row {
                id: marqueeRow
                anchors.verticalCenter: parent.verticalCenter
                spacing: 32

                StyledText {
                    id: titleText
                    text: root.displayText
                    wrapMode: Text.NoWrap
                    elide: Text.ElideNone
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: Appearance.colors.colOnLayer1
                }

                StyledText {
                    visible: marquee.overflow > 0
                    text: root.displayText
                    wrapMode: Text.NoWrap
                    elide: Text.ElideNone
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: Appearance.colors.colOnLayer1
                }
            }

            SequentialAnimation {
                id: marqueeAnimation
                loops: Animation.Infinite

                NumberAnimation {
                    target: marqueeRow
                    property: "x"
                    from: 0
                    to: -(titleText.implicitWidth + marqueeRow.spacing)
                    duration: Math.max(3000, (titleText.implicitWidth + marqueeRow.spacing) * 30)
                    easing.type: Easing.Linear
                }
            }

            function syncMarquee() {
                if (marquee.overflow > 0) {
                    marqueeRow.x = 0;
                    marqueeAnimation.restart();
                } else {
                    marqueeAnimation.stop();
                    marqueeRow.x = 0;
                }
            }

            Connections {
                target: titleText
                function onTextChanged() {
                    marquee.syncMarquee();
                }
            }

            Connections {
                target: marquee
                function onOverflowChanged() {
                    marquee.syncMarquee();
                }
            }

            Component.onCompleted: marquee.syncMarquee()
        }
    }
}
