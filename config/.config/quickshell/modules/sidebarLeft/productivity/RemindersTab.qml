import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/services"
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root

    property bool showDialog: false
    property int editingId: -1
    property string editType: "time"
    property bool editRepeat: false

    function iconFor(type: string): string {
        if (type === "time") return "schedule";
        if (type === "duration") return "hourglass_empty";
        if (type === "unlock") return "lock_open";
        if (type === "bootwake") return "restart_alt";
        return "alarm";
    }

    function openAdd() {
        root.editingId = -1;
        root.editType = "time";
        root.editRepeat = false;
        labelField.text = "";
        timeField.text = "08:00";
        minutesField.text = "10";
        root.showDialog = true;
    }

    function openEdit(item) {
        root.editingId = item.id;
        root.editType = item.type;
        root.editRepeat = !!item.repeatDaily;
        labelField.text = item.label ?? "";
        timeField.text = item.type === "time" ? (item.time ?? "08:00") : "08:00";
        minutesField.text = item.type === "duration" ? String(Math.max(1, Math.round((item.durationSeconds ?? 600) / 60))) : "10";
        root.showDialog = true;
    }

    function saveDialog() {
        const label = labelField.text.trim();
        const isTime = root.editType === "time";
        const isDuration = root.editType === "duration";
        const timeVal = timeField.text.trim();
        const minutes = Number(minutesField.text.trim());
        if (isTime) {
            const parts = timeVal.split(":");
            if (parts.length !== 2 || !/^\d{1,2}$/.test(parts[0]) || !/^\d{1,2}$/.test(parts[1]))
                return;
            const h = Number(parts[0]);
            const m = Number(parts[1]);
            if (h < 0 || h > 23 || m < 0 || m > 59)
                return;
        }
        if (isDuration && (!isFinite(minutes) || minutes <= 0))
            return;
        const data = {
            "label": label,
            "type": root.editType,
            "repeatDaily": (isTime || isDuration) ? root.editRepeat : false,
            "time": isTime ? timeVal.padStart(5, "0") : "08:00",
            "durationSeconds": isDuration ? Math.round(minutes * 60) : 600
        };
        if (root.editingId >= 0)
            Reminders.updateItem(root.editingId, data);
        else
            Reminders.addItem(data);
        root.showDialog = false;
    }

    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Escape && root.showDialog) {
            root.showDialog = false;
            event.accepted = true;
        }
    }

    Flickable {
        id: flickable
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
                model: Reminders.items

                delegate: Rectangle {
                    id: reminderRow
                    required property var modelData
                    width: listColumn.width
                    implicitHeight: rowLayout.implicitHeight + 10
                    height: implicitHeight
                    radius: Appearance.rounding.small
                    color: "transparent"

                    MouseArea {
                        anchors.fill: parent
                        onClicked: root.openEdit(reminderRow.modelData)
                    }

                    RowLayout {
                        id: rowLayout
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 4
                        anchors.rightMargin: 0
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8

                        MaterialSymbol {
                            Layout.alignment: Qt.AlignVCenter
                            text: root.iconFor(reminderRow.modelData.type)
                            iconSize: Appearance.font.pixelSize.small
                            color: Appearance.colors.colSubtext
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            StyledText {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: reminderRow.modelData.label.length > 0 ? reminderRow.modelData.label : qsTr("Reminder")
                                font.pixelSize: Appearance.font.pixelSize.normal
                                color: reminderRow.modelData.enabled ? Appearance.colors.colOnLayer1 : Appearance.colors.colSubtext
                            }

                            StyledText {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: {
                                    const detail = Reminders.describe(reminderRow.modelData);
                                    return reminderRow.modelData.repeatDaily ? `${detail} • ${qsTr("Daily")}` : detail;
                                }
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.colors.colSubtext
                            }
                        }

                        RippleButton {
                            Layout.alignment: Qt.AlignVCenter
                            visible: reminderRow.modelData.type === "time" || reminderRow.modelData.type === "duration"
                            implicitWidth: 28
                            implicitHeight: 28
                            buttonRadius: Appearance.rounding.full
                            onClicked: Reminders.toggleRepeatDaily(reminderRow.modelData.id)
                            contentItem: MaterialSymbol {
                                anchors.centerIn: parent
                                text: "repeat"
                                iconSize: Appearance.font.pixelSize.normal
                                color: reminderRow.modelData.repeatDaily
                                    ? Appearance.colors.colAccent
                                    : Appearance.colors.colSubtext
                            }
                            StyledToolTip {
                                content: qsTr("Repeat daily")
                            }
                        }

                        RippleButton {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: 28
                            implicitHeight: 28
                            buttonRadius: Appearance.rounding.full
                            onClicked: Reminders.toggleEnabled(reminderRow.modelData.id)
                            contentItem: MaterialSymbol {
                                anchors.centerIn: parent
                                text: reminderRow.modelData.enabled ? "toggle_on" : "toggle_off"
                                iconSize: Appearance.font.pixelSize.larger
                                color: reminderRow.modelData.enabled
                                    ? Appearance.colors.colPrimary
                                    : Appearance.colors.colSubtext
                            }
                            StyledToolTip {
                                content: reminderRow.modelData.enabled ? qsTr("Disable") : qsTr("Enable")
                            }
                        }

                        RippleButton {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: 28
                            implicitHeight: 28
                            buttonRadius: Appearance.rounding.full
                            onClicked: Reminders.removeItem(reminderRow.modelData.id)
                            contentItem: MaterialSymbol {
                                anchors.centerIn: parent
                                text: "delete_outline"
                                iconSize: Appearance.font.pixelSize.normal
                                color: Appearance.colors.colSubtext
                            }
                            StyledToolTip {
                                content: qsTr("Delete reminder")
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
        visible: Reminders.items.length === 0
        ColumnLayout {
            anchors.centerIn: parent
            spacing: 5
            MaterialSymbol {
                Layout.alignment: Qt.AlignHCenter
                iconSize: Appearance.font.pixelSize.huge * 2
                color: Appearance.m3colors.m3outline
                text: "alarm"
            }
            StyledText {
                Layout.alignment: Qt.AlignHCenter
                font.pixelSize: Appearance.font.pixelSize.normal
                color: Appearance.m3colors.m3outline
                text: qsTr("No reminders")
            }
        }
    }

    FloatingActionButton {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 4
        anchors.bottomMargin: 4
        baseSize: 44
        iconText: "add"
        onClicked: root.openAdd()
    }

    Item {
        anchors.fill: parent
        z: 9999
        visible: opacity > 0
        opacity: root.showDialog ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: Appearance.animation.elementMoveFast.duration
                easing.type: Appearance.animation.elementMoveFast.type
                easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: Appearance.rounding.small
            color: Appearance.colors.colScrim
            MouseArea {
                anchors.fill: parent
                preventStealing: true
                propagateComposedEvents: false
            }
        }

        Rectangle {
            id: dialog
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.margins: 8
            implicitHeight: dialogColumn.implicitHeight
            color: Appearance.colors.colSurfaceContainerHigh
            radius: Appearance.rounding.normal

            ColumnLayout {
                id: dialogColumn
                anchors.fill: parent
                spacing: 8

                StyledText {
                    Layout.topMargin: 12
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    color: Appearance.m3colors.m3onSurface
                    font.pixelSize: Appearance.font.pixelSize.larger
                    text: root.editingId >= 0 ? qsTr("Edit reminder") : qsTr("Add reminder")
                }

                TextField {
                    id: labelField
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    padding: 10
                    color: Appearance.m3colors.m3onSurface
                    placeholderText: qsTr("Label (optional)")
                    placeholderTextColor: Appearance.m3colors.m3outline
                    background: Rectangle {
                        anchors.fill: parent
                        radius: Appearance.rounding.verysmall
                        border.width: 2
                        border.color: labelField.activeFocus ? Appearance.colors.colPrimary : Appearance.m3colors.m3outline
                        color: "transparent"
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    spacing: 4

                    Repeater {
                        model: [
                            {"type": "time", "label": qsTr("Time"), "icon": "schedule"},
                            {"type": "duration", "label": qsTr("Timer"), "icon": "hourglass_empty"},
                            {"type": "unlock", "label": qsTr("Unlock"), "icon": "lock_open"},
                            {"type": "bootwake", "label": qsTr("Boot/wake"), "icon": "restart_alt"}
                        ]
                        delegate: PanelPillButton {
                            required property var modelData
                            Layout.fillWidth: true
                            iconName: modelData.icon
                            label: modelData.label
                            active: root.editType === modelData.type
                            onClicked: root.editType = modelData.type
                        }
                    }
                }

                TextField {
                    id: timeField
                    visible: root.editType === "time"
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    padding: 10
                    color: Appearance.m3colors.m3onSurface
                    placeholderText: qsTr("Time (HH:MM)")
                    placeholderTextColor: Appearance.m3colors.m3outline
                    background: Rectangle {
                        anchors.fill: parent
                        radius: Appearance.rounding.verysmall
                        border.width: 2
                        border.color: timeField.activeFocus ? Appearance.colors.colPrimary : Appearance.m3colors.m3outline
                        color: "transparent"
                    }
                }

                TextField {
                    id: minutesField
                    visible: root.editType === "duration"
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    padding: 10
                    color: Appearance.m3colors.m3onSurface
                    placeholderText: qsTr("Minutes")
                    placeholderTextColor: Appearance.m3colors.m3outline
                    validator: IntValidator { bottom: 1 }
                    background: Rectangle {
                        anchors.fill: parent
                        radius: Appearance.rounding.verysmall
                        border.width: 2
                        border.color: minutesField.activeFocus ? Appearance.colors.colPrimary : Appearance.m3colors.m3outline
                        color: "transparent"
                    }
                }

                RowLayout {
                    visible: root.editType === "time" || root.editType === "duration"
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    spacing: 8

                    StyledText {
                        Layout.fillWidth: true
                        text: qsTr("Repeat daily")
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.colors.colOnLayer1
                    }

                    StyledSwitch {
                        checked: root.editRepeat
                        onClicked: root.editRepeat = !root.editRepeat
                    }
                }

                RowLayout {
                    Layout.bottomMargin: 12
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    Layout.alignment: Qt.AlignRight
                    spacing: 5

                    DialogButton {
                        buttonText: qsTr("Cancel")
                        onClicked: root.showDialog = false
                    }
                    DialogButton {
                        buttonText: qsTr("Save")
                        onClicked: root.saveDialog()
                    }
                }
            }
        }
    }
}
