import "root:/modules/common"
import "root:/modules/common/widgets"
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    Layout.fillWidth: true
    spacing: 2

    function formatTime(now) {
        const format = Config.options?.time?.format ?? "hh:mm";
        let withSeconds;
        if (format.includes(" AP")) {
            withSeconds = format.replace(" AP", ":ss AP");
        } else if (format.includes(" ap")) {
            withSeconds = format.replace(" ap", ":ss ap");
        } else {
            withSeconds = format + ":ss";
        }
        return Qt.locale().toString(now, withSeconds);
    }

    StyledText {
        id: timeText
        Layout.alignment: Qt.AlignHCenter
        font.pixelSize: Appearance.font.pixelSize.huge * 2
        color: Appearance.colors.colOnLayer1
        text: root.formatTime(new Date())
    }

    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: 6

        MaterialSymbol {
            Layout.alignment: Qt.AlignVCenter
            text: "calendar_today"
            iconSize: Appearance.font.pixelSize.small
            color: Appearance.colors.colSubtext
        }

        StyledText {
            id: dateText
            Layout.alignment: Qt.AlignVCenter
            font.pixelSize: Appearance.font.pixelSize.normal
            color: Appearance.colors.colSubtext
            text: Qt.locale().toString(new Date(), "dddd, d MMMM yyyy")
        }
    }

    Timer {
        interval: 100
        running: true
        repeat: true
        onTriggered: {
            const now = new Date();
            timeText.text = root.formatTime(now);
            dateText.text = Qt.locale().toString(now, "dddd, d MMMM yyyy");
        }
    }
}
