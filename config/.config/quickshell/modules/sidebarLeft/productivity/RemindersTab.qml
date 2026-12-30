import "root:/"
import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/modules/common/functions/color_utils.js" as ColorUtils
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
    property double now: Date.now()
    readonly property var typeOrder: ["time", "duration", "unlock", "restart"]

    onShowDialogChanged: GlobalStates.leftSidebarInputOpen = root.showDialog
    onVisibleChanged: {
        if (!visible && root.showDialog)
            root.closeDialog();
    }

    Timer {
        interval: 500
        running: true
        repeat: true
        onTriggered: root.now = Date.now()
    }

    function liveDetail(item, nowMs): string {
        if (item.type === "duration" && item.enabled && item.nextTrigger > 0)
            return Reminders.formatCountdown(item.nextTrigger - nowMs);
        return Reminders.describe(item);
    }

    function snoozeDetail(snooze, nowMs): string {
        if (snooze.enabled === false)
            return Reminders.formatCountdown(Math.max(1, Number(snooze.durationSeconds) || 900) * 1000);
        return Reminders.formatCountdown(Math.max(0, snooze.at - nowMs));
    }

    readonly property bool canSave: {
        if (root.editType === "time") {
            const parts = timeField.text.trim().split(":");
            if (parts.length !== 2)
                return false;
            if (!/^\d{1,2}$/.test(parts[0]) || !/^\d{1,2}$/.test(parts[1]))
                return false;
            const h = Number(parts[0]);
            const m = Number(parts[1]);
            return h >= 0 && h <= 23 && m >= 0 && m <= 59;
        }
        if (root.editType === "duration") {
            const h = Number(hoursField.text);
            const m = Number(minsField.text);
            const s = Number(secsField.text);
            return Number.isInteger(h) && Number.isInteger(m) && Number.isInteger(s)
                && h >= 0 && m >= 0 && m <= 59 && s >= 0 && s <= 59
                && (h * 3600 + m * 60 + s) > 0;
        }
        return true;
    }

    function iconFor(type: string): string {
        if (type === "time") return "schedule";
        if (type === "duration") return "hourglass_empty";
        if (type === "unlock") return "lock_open";
        if (type === "restart") return "restart_alt";
        return "reminder";
    }

    function handleDialogKey(event) {
        if (event.key === Qt.Key_Escape) {
            root.closeDialog();
            event.accepted = true;
        } else if (event.key === Qt.Key_Tab) {
            root.cycleFocus((event.modifiers & Qt.ShiftModifier) ? -1 : 1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Backtab) {
            root.cycleFocus(-1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Up) {
            root.cycleType(-1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Down) {
            root.cycleType(1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.saveDialog();
            event.accepted = true;
        }
    }

    function focusableFields() {
        const fields = [labelField, typeSelector];
        if (root.editType === "time")
            fields.push(timeField);
        else if (root.editType === "duration")
            fields.push(hoursField.input, minsField.input, secsField.input);
        return fields;
    }

    function cycleFocus(delta) {
        const fields = root.focusableFields();
        let index = fields.findIndex(field => field && field.activeFocus);
        if (index < 0)
            index = 0;
        else
            index = (index + delta + fields.length) % fields.length;
        const next = fields[index];
        if (next && next.forceActiveFocus)
            next.forceActiveFocus();
    }

    function cycleType(delta) {
        const current = Math.max(0, root.typeOrder.indexOf(root.editType));
        const next = root.typeOrder[(current + delta + root.typeOrder.length) % root.typeOrder.length];
        const keepLabel = labelField.activeFocus;
        const keepSelector = typeSelector.activeFocus;
        root.setType(next);
        Qt.callLater(() => {
            if (keepSelector) {
                typeSelector.forceActiveFocus();
                return;
            }
            if (keepLabel) {
                labelField.forceActiveFocus();
                return;
            }
            if (root.editType === "duration")
                hoursField.input.forceActiveFocus();
            else if (root.editType === "time")
                timeField.forceActiveFocus();
            else
                labelField.forceActiveFocus();
        });
    }

    function setType(type: string) {
        root.editType = type;
        if (type === "duration")
            root.editRepeat = false;
    }

    function openAdd() {
        root.editingId = -1;
        root.editType = "time";
        root.editRepeat = false;
        labelField.text = "";
        timeField.text = "";
        hoursField.text = "";
        minsField.text = "";
        secsField.text = "";
        root.showDialog = true;
        Qt.callLater(() => labelField.forceActiveFocus());
    }

    function openEdit(item) {
        root.editingId = item.id;
        root.editType = item.type;
        root.editRepeat = item.type === "duration" ? false : !!item.repeatDaily;
        labelField.text = item.label ?? "";
        timeField.text = item.type === "time" ? (item.time ?? "08:00") : "08:00";
        const total = Math.max(0, Math.round(Number(item.durationSeconds) || 0));
        hoursField.text = String(Math.floor(total / 3600));
        minsField.text = String(Math.floor((total % 3600) / 60));
        secsField.text = String(total % 60);
        root.showDialog = true;
        Qt.callLater(() => labelField.forceActiveFocus());
    }

    function closeDialog() {
        root.showDialog = false;
        fabButton.focus = true;
    }

    function durationSeconds(): int {
        return Math.max(0, Math.round(Number(hoursField.text) || 0) * 3600
            + Math.round(Number(minsField.text) || 0) * 60
            + Math.round(Number(secsField.text) || 0));
    }

    function saveDialog() {
        if (!root.showDialog || !root.canSave)
            return;
        const isTime = root.editType === "time";
        const isDuration = root.editType === "duration";
        const data = {
            "label": labelField.text.trim(),
            "type": root.editType,
            "repeatDaily": isDuration ? false : root.editRepeat,
            "time": isTime ? timeField.text.trim() : "08:00",
            "durationSeconds": isDuration ? root.durationSeconds() : 600
        };
        if (root.editingId >= 0)
            Reminders.updateItem(root.editingId, data);
        else
            Reminders.addItem(data);
        root.closeDialog();
    }

    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Escape && root.showDialog) {
            root.closeDialog();
            event.accepted = true;
        }
    }

    Flickable {
        id: flickable
        visible: !root.showDialog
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
                model: Reminders.snoozes

                delegate: Rectangle {
                    id: snoozeRow
                    required property var modelData
                    width: listColumn.width
                    implicitHeight: snoozeRowLayout.implicitHeight + 10
                    height: implicitHeight
                    radius: Appearance.rounding.small
                    color: Appearance.colors.colTertiaryContainer
                    opacity: modelData.enabled === false ? 0.55 : 1

                    RowLayout {
                        id: snoozeRowLayout
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 8
                        anchors.rightMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8

                        MaterialSymbol {
                            Layout.alignment: Qt.AlignVCenter
                            text: "snooze"
                            iconSize: Appearance.font.pixelSize.small
                            color: Appearance.colors.colOnTertiaryContainer
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            StyledText {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: qsTr("Snooze of %1").arg(
                                    (snoozeRow.modelData.label ?? "").length > 0
                                        ? snoozeRow.modelData.label
                                        : qsTr("Reminder"))
                                font.pixelSize: Appearance.font.pixelSize.normal
                                color: Appearance.colors.colOnTertiaryContainer
                            }

                            StyledText {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: root.snoozeDetail(snoozeRow.modelData, root.now)
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.colors.colOnTertiaryContainer
                                opacity: 0.75
                            }
                        }

                        RippleButton {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: 28
                            implicitHeight: 28
                            buttonRadius: Appearance.rounding.full
                            onClicked: Reminders.toggleSnoozeEnabled(snoozeRow.modelData.id)
                            contentItem: MaterialSymbol {
                                text: snoozeRow.modelData.enabled === false ? "toggle_off" : "toggle_on"
                                iconSize: Appearance.font.pixelSize.larger
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                color: Appearance.colors.colOnTertiaryContainer
                            }
                            StyledToolTip {
                                content: snoozeRow.modelData.enabled === false ? qsTr("Enable snooze") : qsTr("Disable snooze")
                            }
                        }

                        RippleButton {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: 28
                            implicitHeight: 28
                            buttonRadius: Appearance.rounding.full
                            onClicked: Reminders.removeSnooze(snoozeRow.modelData.id)
                            contentItem: MaterialSymbol {
                                text: "delete_outline"
                                iconSize: Appearance.font.pixelSize.normal
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                color: Appearance.colors.colOnTertiaryContainer
                            }
                            StyledToolTip {
                                content: qsTr("Delete snooze")
                            }
                        }
                    }
                }
            }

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
                        anchors.leftMargin: 8
                        anchors.rightMargin: 4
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
                                text: root.liveDetail(reminderRow.modelData, root.now)
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.colors.colSubtext
                            }
                        }

                        RippleButton {
                            Layout.alignment: Qt.AlignVCenter
                            visible: reminderRow.modelData.type !== "duration"
                            implicitWidth: 28
                            implicitHeight: 28
                            buttonRadius: Appearance.rounding.full
                            onClicked: Reminders.toggleRepeatDaily(reminderRow.modelData.id)
                            contentItem: MaterialSymbol {
                                text: "repeat"
                                iconSize: Appearance.font.pixelSize.normal
                                color: reminderRow.modelData.repeatDaily
                                    ? Appearance.colors.colAccent
                                    : Appearance.colors.colSubtext
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }

                            StyledToolTip {
                                content: qsTr("Repeat")
                            }
                        }

                        RippleButton {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: 28
                            implicitHeight: 28
                            buttonRadius: Appearance.rounding.full
                            onClicked: Reminders.toggleEnabled(reminderRow.modelData.id)
                            contentItem: MaterialSymbol {
                                text: reminderRow.modelData.enabled ? "toggle_on" : "toggle_off"
                                iconSize: Appearance.font.pixelSize.larger
                                color: reminderRow.modelData.enabled
                                    ? Appearance.colors.colPrimary
                                    : Appearance.colors.colSubtext
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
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
                                text: "delete_outline"
                                iconSize: Appearance.font.pixelSize.normal
                                color: Appearance.colors.colSubtext
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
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
        visible: Reminders.items.length === 0 && Reminders.snoozes.length === 0 && !root.showDialog
        ColumnLayout {
            anchors.centerIn: parent
            spacing: 5
            MaterialSymbol {
                Layout.alignment: Qt.AlignHCenter
                iconSize: Appearance.font.pixelSize.huge * 2
                color: Appearance.m3colors.m3outline
                text: "reminder"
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
        id: fabButton
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 4
        anchors.bottomMargin: 4
        baseSize: 44
        iconText: "add"
        visible: !root.showDialog
        onClicked: root.openAdd()
    }

    // Full-tab cover with the add/edit fields; no extra translucent box.
    Rectangle {
        id: editOverlay
        visible: root.showDialog
        anchors.fill: parent
        color: "transparent"
        z: 10

        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_Escape) {
                root.closeDialog();
                event.accepted = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.saveDialog();
                event.accepted = true;
            } else if (event.key === Qt.Key_Tab) {
                root.cycleFocus((event.modifiers & Qt.ShiftModifier) ? -1 : 1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Backtab) {
                root.cycleFocus(-1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Up) {
                root.cycleType(-1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Down) {
                root.cycleType(1);
                event.accepted = true;
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.AllButtons
            onWheel: (event) => { event.accepted = true; }
        }

        ColumnLayout {
            id: editColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            // Label + repeat button in the same box
            Rectangle {
                Layout.fillWidth: true
                height: 38
                radius: Appearance.rounding.small
                color: Appearance.colors.colSecondaryContainer

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 4
                    spacing: 6

                    TextField {
                        id: labelField
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        placeholderText: qsTr("Label")
                        placeholderTextColor: ColorUtils.transparentize(Appearance.colors.colOnSecondaryContainer, 0.5)
                        color: Appearance.colors.colOnSecondaryContainer
                        selectionColor: Appearance.colors.colSecondaryContainerActive
                        selectedTextColor: Appearance.colors.colOnSecondaryContainer
                        font.pixelSize: Appearance.font.pixelSize.normal
                        font.family: Appearance.font.family.main
                        background: null
                        padding: 0
                        selectByMouse: true
                        onAccepted: root.saveDialog()
                        Keys.onPressed: (event) => root.handleDialogKey(event)
                    }

                    RippleButton {
                        Layout.alignment: Qt.AlignVCenter
                        visible: root.editType !== "duration"
                        implicitWidth: 28
                        implicitHeight: 28
                        buttonRadius: Appearance.rounding.full
                        colBackground: "transparent"
                        colBackgroundHover: Appearance.colors.colSecondaryContainerHover
                        colRipple: Appearance.colors.colSecondaryContainerActive
                        onClicked: root.editRepeat = !root.editRepeat

                        contentItem: MaterialSymbol {
                            text: "repeat"
                            iconSize: Appearance.font.pixelSize.normal
                            color: root.editRepeat
                                ? Appearance.colors.colOnSecondaryContainer
                                : Appearance.colors.colSubtext
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                }
            }

            // Trigger pills (keyboard focusable; arrows change the mode)
            Rectangle {
                id: typeSelector
                Layout.fillWidth: true
                height: 36
                radius: Appearance.rounding.small
                color: "transparent"
                border.width: activeFocus ? 1 : 0
                border.color: Appearance.colors.colPrimary
                activeFocusOnTab: true

                Keys.onPressed: (event) => {
                    if (event.key === Qt.Key_Left || event.key === Qt.Key_Up) {
                        root.cycleType(-1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Down) {
                        root.cycleType(1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        root.saveDialog();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Escape) {
                        root.closeDialog();
                        event.accepted = true;
                    }
                }

                RowLayout {
                    id: pillsRow
                    anchors.fill: parent
                    anchors.margins: 2
                    spacing: 4

                    Repeater {
                        model: [
                            {"type": "time", "label": qsTr("Time"), "icon": "schedule"},
                            {"type": "duration", "label": qsTr("Timer"), "icon": "hourglass_empty"},
                            {"type": "unlock", "label": qsTr("Unlock"), "icon": "lock_open"},
                            {"type": "restart", "label": qsTr("Restart"), "icon": "restart_alt"}
                        ]
                        delegate: PanelPillButton {
                            required property var modelData
                            Layout.fillWidth: true
                            focusPolicy: Qt.NoFocus
                            iconName: modelData.icon
                            label: modelData.label
                            active: root.editType === modelData.type
                            activeBackground: Appearance.colors.colPrimary
                            activeBackgroundHover: Appearance.colors.colPrimaryHover
                            activeBackgroundActive: Appearance.colors.colPrimaryActive
                            activeForeground: Appearance.m3colors.m3onPrimary
                            onClicked: root.setType(modelData.type)
                        }
                    }
                }
            }

            // Time input
            Rectangle {
                visible: root.editType === "time"
                Layout.fillWidth: true
                height: 38
                radius: Appearance.rounding.small
                color: Appearance.colors.colSecondaryContainer

                TextField {
                    id: timeField
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    verticalAlignment: TextInput.AlignVCenter
                    placeholderText: qsTr("HH:MM")
                    placeholderTextColor: ColorUtils.transparentize(Appearance.colors.colOnSecondaryContainer, 0.5)
                    color: Appearance.colors.colOnSecondaryContainer
                    selectionColor: Appearance.colors.colSecondaryContainerActive
                    selectedTextColor: Appearance.colors.colOnSecondaryContainer
                    font.pixelSize: Appearance.font.pixelSize.normal
                    font.family: Appearance.font.family.main
                    background: null
                    padding: 0
                    selectByMouse: true
                    onAccepted: root.saveDialog()
                    Keys.onPressed: (event) => root.handleDialogKey(event)
                }
            }

            // Timer input: H / M / S boxes
            RowLayout {
                visible: root.editType === "duration"
                Layout.fillWidth: true
                spacing: 6

                UnitField {
                    id: hoursField
                    unit: qsTr("h")
                    placeholder: "HH"
                    maxValue: 99
                }

                UnitField {
                    id: minsField
                    unit: qsTr("m")
                    placeholder: "MM"
                    maxValue: 59
                }

                UnitField {
                    id: secsField
                    unit: qsTr("s")
                    placeholder: "SS"
                    maxValue: 59
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignRight
                spacing: 6

                RippleButton {
                    implicitWidth: 28
                    implicitHeight: 28
                    buttonRadius: Appearance.rounding.full
                    onClicked: root.closeDialog()
                    contentItem: MaterialSymbol {
                        text: "close"
                        iconSize: Appearance.font.pixelSize.normal
                        color: Appearance.colors.colSubtext
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }

                RippleButton {
                    implicitWidth: 28
                    implicitHeight: 28
                    buttonRadius: Appearance.rounding.full
                    enabled: root.canSave
                    opacity: enabled ? 1 : 0.35
                    onClicked: root.saveDialog()
                    contentItem: MaterialSymbol {
                        text: "check"
                        iconSize: Appearance.font.pixelSize.normal
                        color: Appearance.colors.colOnSecondaryContainer
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }
        }
    }

    component UnitField: Rectangle {
        id: unitRoot
        property string unit: ""
        property string placeholder: ""
        property int maxValue: 59
        property alias text: field.text
        property alias input: field
        Layout.fillWidth: true
        height: 38
        radius: Appearance.rounding.small
        color: Appearance.colors.colSecondaryContainer

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 8
            spacing: 4

            TextField {
                id: field
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
                placeholderText: unitRoot.placeholder
                placeholderTextColor: ColorUtils.transparentize(Appearance.colors.colOnSecondaryContainer, 0.5)
                color: Appearance.colors.colOnSecondaryContainer
                selectionColor: Appearance.colors.colSecondaryContainerActive
                selectedTextColor: Appearance.colors.colOnSecondaryContainer
                font.pixelSize: Appearance.font.pixelSize.normal
                font.family: Appearance.font.family.main
                background: null
                padding: 0
                validator: IntValidator { bottom: 0; top: unitRoot.maxValue }
                onAccepted: root.saveDialog()
                Keys.onPressed: (event) => root.handleDialogKey(event)
            }

            StyledText {
                Layout.alignment: Qt.AlignVCenter
                text: unitRoot.unit
                font.pixelSize: Appearance.font.pixelSize.small
                color: Appearance.colors.colOnSecondaryContainer
            }
        }
    }
}
