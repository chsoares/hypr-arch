import "root:/"
import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/modules/common/functions/color_utils.js" as ColorUtils
import "root:/services"
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts

Item {
    id: root
    property bool showAddDialog: false

    onShowAddDialogChanged: GlobalStates.leftSidebarInputOpen = root.showAddDialog
    onVisibleChanged: {
        if (!visible && root.showAddDialog)
            root.closeAdd();
    }

    function openAdd() {
        taskInput.text = "";
        root.showAddDialog = true;
        Qt.callLater(() => taskInput.forceActiveFocus());
    }

    function closeAdd() {
        root.showAddDialog = false;
        taskInput.text = "";
        fabButton.focus = true;
    }

    function commitTask() {
        const text = taskInput.text.trim();
        if (text.length === 0)
            return;
        Todo.addTask(text);
        root.closeAdd();
    }

    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_N && !root.showAddDialog) {
            root.openAdd();
            event.accepted = true;
        } else if (event.key === Qt.Key_Escape && root.showAddDialog) {
            root.closeAdd();
            event.accepted = true;
        }
    }

    Flickable {
        id: flickable
        visible: !root.showAddDialog
        anchors.fill: parent
        contentWidth: width
        contentHeight: listColumn.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: listColumn
            width: flickable.width
            spacing: 2

            Repeater {
                model: Todo.list

                delegate: Rectangle {
                    id: taskRowItem
                    required property var modelData
                    required property int index
                    width: listColumn.width
                    implicitHeight: taskRow.implicitHeight + 10
                    height: implicitHeight
                    radius: Appearance.rounding.small
                    color: "transparent"

                    RowLayout {
                        id: taskRow
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 4
                        anchors.rightMargin: 0
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6

                        StyledText {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            text: modelData.content
                            font.pixelSize: Appearance.font.pixelSize.normal
                            font.strikeout: !!modelData.done
                            color: modelData.done ? Appearance.colors.colSubtext : Appearance.colors.colOnLayer1
                            wrapMode: Text.Wrap
                        }

                        RippleButton {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: 28
                            implicitHeight: 28
                            buttonRadius: Appearance.rounding.full
                            onClicked: {
                                if (modelData.done)
                                    Todo.markUnfinished(index);
                                else
                                    Todo.markDone(index);
                            }
                            contentItem: MaterialSymbol {
                                text: modelData.done ? "undo" : "check"
                                iconSize: Appearance.font.pixelSize.normal
                                color: Appearance.colors.colSubtext
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }

                            StyledToolTip {
                                content: modelData.done ? qsTr("Mark as unfinished") : qsTr("Mark as done")
                            }
                        }

                        RippleButton {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: 28
                            implicitHeight: 28
                            buttonRadius: Appearance.rounding.full
                            onClicked: Todo.deleteItem(index)
                            contentItem: MaterialSymbol {
                                text: "delete_outline"
                                iconSize: Appearance.font.pixelSize.normal
                                color: Appearance.colors.colSubtext
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }

                            StyledToolTip {
                                content: qsTr("Delete task")
                            }
                        }
                    }
                }
            }

            Item {
                implicitHeight: 56
            }
        }
    }

    Item {
        anchors.fill: parent
        visible: Todo.list.length === 0 && !root.showAddDialog
        ColumnLayout {
            anchors.centerIn: parent
            spacing: 5
            MaterialSymbol {
                Layout.alignment: Qt.AlignHCenter
                iconSize: Appearance.font.pixelSize.huge * 2
                color: Appearance.m3colors.m3outline
                text: "check_circle"
            }
            StyledText {
                Layout.alignment: Qt.AlignHCenter
                font.pixelSize: Appearance.font.pixelSize.normal
                color: Appearance.m3colors.m3outline
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("Nothing here!")
            }
        }
    }

    StyledRectangularShadow {
        target: fabButton
        visible: !root.showAddDialog
        radius: fabButton.buttonRadius
        blur: 0.6 * Appearance.sizes.elevationMargin
    }
    FloatingActionButton {
        id: fabButton
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 4
        anchors.bottomMargin: 4
        baseSize: 44
        iconText: "add"
        visible: !root.showAddDialog
        onClicked: root.openAdd()
    }

    // Full-tab cover + simple add-task input, same pattern as the Weather city box.
    Rectangle {
        id: addOverlay
        visible: root.showAddDialog
        anchors.fill: parent
        color: "transparent"
        z: 10

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.AllButtons
            onWheel: (event) => { event.accepted = true; }
        }

        Rectangle {
            id: addBox
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: 38
            radius: Appearance.rounding.small
            color: Appearance.colors.colSecondaryContainer

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                spacing: 8

                TextField {
                    id: taskInput
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    placeholderText: qsTr("Task description")
                    placeholderTextColor: ColorUtils.transparentize(Appearance.colors.colOnSecondaryContainer, 0.5)
                    color: Appearance.colors.colOnSecondaryContainer
                    selectionColor: Appearance.colors.colSecondaryContainerActive
                    selectedTextColor: Appearance.colors.colOnSecondaryContainer
                    font.pixelSize: Appearance.font.pixelSize.normal
                    font.family: Appearance.font.family.main
                    background: null
                    padding: 0
                    leftPadding: 0
                    rightPadding: 0
                    topPadding: 0
                    bottomPadding: 0
                    selectByMouse: true
                    onAccepted: root.commitTask()
                    Keys.onPressed: (event) => {
                        if (event.key === Qt.Key_Escape) {
                            root.closeAdd();
                            event.accepted = true;
                        }
                    }
                }

                RippleButton {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 28
                    implicitHeight: 28
                    buttonRadius: Appearance.rounding.full
                    colBackground: "transparent"
                    colBackgroundHover: Appearance.colors.colSecondaryContainerHover
                    colRipple: Appearance.colors.colSecondaryContainerActive
                    onClicked: root.closeAdd()
                    contentItem: MaterialSymbol {
                        text: "close"
                        iconSize: Appearance.font.pixelSize.normal
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        color: Appearance.colors.colOnSecondaryContainer
                    }
                }

                RippleButton {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 28
                    implicitHeight: 28
                    buttonRadius: Appearance.rounding.full
                    enabled: taskInput.text.trim().length > 0
                    opacity: enabled ? 1 : 0.55
                    colBackground: "transparent"
                    colBackgroundHover: Appearance.colors.colSecondaryContainerHover
                    colRipple: Appearance.colors.colSecondaryContainerActive
                    onClicked: root.commitTask()
                    contentItem: MaterialSymbol {
                        text: "check"
                        iconSize: Appearance.font.pixelSize.normal
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        color: Appearance.colors.colOnSecondaryContainer
                    }
                }
            }
        }
    }
}
