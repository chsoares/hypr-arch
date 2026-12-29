import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/modules/common/functions/color_utils.js" as ColorUtils
import "root:/services"
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

Rectangle {
    id: root
    radius: Appearance.rounding.small
    color: "transparent"

    readonly property var packagesList: Updates.packagesList
    readonly property bool isLoading: Updates.isLoading

    function loadPackages() {
        Updates.checkUpdates();
    }

    Component.onCompleted: {
        if (!Updates.hasChecked && !Updates.isLoading)
            Updates.checkUpdates();
    }

    StyledListView {
        id: listView
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: statusRow.top
        anchors.bottomMargin: 5
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        anchors.topMargin: 2

        model: root.packagesList
        spacing: 3

        delegate: Rectangle {
            width: listView.width
            height: 60
            color: "transparent"
            radius: Appearance.rounding.small

            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10

                MaterialSymbol {
                    text: "package_2"
                    iconSize: 20
                    color: Appearance.m3colors.m3primary
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    StyledText {
                        text: modelData.name
                        font.pixelSize: Appearance.font.pixelSize.normal
                        font.weight: Font.Medium
                        color: Appearance.colors.colOnLayer1
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    StyledText {
                        text: modelData.newVersion
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.m3colors.m3outline
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }
            }
        }
    }

    // Placeholder when list is empty
    Item {
        anchors.fill: listView
        visible: root.packagesList.length === 0 && !root.isLoading

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 5

            MaterialSymbol {
                Layout.alignment: Qt.AlignHCenter
                iconSize: 55
                color: Appearance.m3colors.m3outline
                text: "check_circle"
            }
            StyledText {
                Layout.alignment: Qt.AlignHCenter
                font.pixelSize: Appearance.font.pixelSize.normal
                color: Appearance.m3colors.m3outline
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("System is up to date")
            }
        }
    }

    // Loading placeholder
    Item {
        anchors.fill: listView
        visible: root.isLoading

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 5

            MaterialSymbol {
                Layout.alignment: Qt.AlignHCenter
                iconSize: 55
                color: Appearance.m3colors.m3outline
                text: "refresh"
                RotationAnimator on rotation {
                    running: root.isLoading
                    from: 0
                    to: 360
                    duration: 1000
                    loops: Animation.Infinite
                }
            }
            StyledText {
                Layout.alignment: Qt.AlignHCenter
                font.pixelSize: Appearance.font.pixelSize.normal
                color: Appearance.m3colors.m3outline
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("Checking for updates...")
            }
        }
    }

    Item {
        id: statusRow
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 5

        Layout.fillWidth: true
        implicitHeight: Math.max(
            refreshButton.implicitHeight,
            statusText.implicitHeight
        )

        Rectangle {
            id: statusTextBackground
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            
            implicitWidth: statusText.implicitWidth + 16
            implicitHeight: 30
            radius: 15
            color: Appearance.m3colors.m3surfaceContainerHigh
            
            opacity: root.packagesList.length > 0 ? 1 : 0
            visible: opacity > 0
            Behavior on opacity {
                animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
            }
            
            StyledText {
                id: statusText
                anchors.centerIn: parent
                horizontalAlignment: Text.AlignHCenter
                text: `${root.packagesList.length} ${root.packagesList.length === 1 ? 'update' : 'updates'}`
                font.pixelSize: Appearance.font.pixelSize.small
                color: Appearance.colors.colOnLayer2
            }
        }

        RippleButton {
            id: refreshButton
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter

            implicitWidth: refreshContent.implicitWidth + 20
            implicitHeight: 30
            buttonRadius: 15

            colBackground: Appearance.m3colors.m3surfaceContainerHigh
            colBackgroundHover: ColorUtils.mix(Appearance.m3colors.m3surfaceContainerHigh, Appearance.m3colors.m3onSurface, 0.90)
            colRipple: ColorUtils.mix(Appearance.m3colors.m3surfaceContainerHigh, Appearance.m3colors.m3onSurface, 0.80)

            contentItem: RowLayout {
                id: refreshContent
                anchors.centerIn: parent
                spacing: 5

                MaterialSymbol {
                    text: "refresh"
                    iconSize: Appearance.font.pixelSize.large
                    color: Appearance.colors.colOnLayer1
                    RotationAnimator on rotation {
                        running: root.isLoading
                        from: 0
                        to: 360
                        duration: 1000
                        loops: Animation.Infinite
                    }
                }

                StyledText {
                    text: qsTr("Refresh")
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: Appearance.colors.colOnLayer1
                }
            }

            onClicked: loadPackages()
        }
    }
}