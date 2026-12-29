import "root:/"
import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/services"
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property bool borderless: Config.options.bar.borderless
    property bool showDate: Config.options.bar.verbose
    implicitWidth: rowLayout.implicitWidth
    implicitHeight: 32

    RowLayout {
        id: rowLayout
        anchors.centerIn: parent
        spacing: 12

        RowLayout {
            Layout.alignment: Qt.AlignVCenter
            spacing: 4

            MaterialSymbol {
                text: "schedule"
                iconSize: Appearance.font.pixelSize.larger
                fill: 1
                color: Appearance.colors.colOnLayer1
            }

            StyledText {
                font.pixelSize: Appearance.font.pixelSize.normal
                color: Appearance.colors.colOnLayer1
                text: DateTime.time
            }
        }

        RowLayout {
            visible: root.showDate
            Layout.alignment: Qt.AlignVCenter
            spacing: 4

            MaterialSymbol {
                text: "calendar_today"
                iconSize: Appearance.font.pixelSize.larger
                fill: 1
                color: Appearance.colors.colOnLayer1
            }

            StyledText {
                font.pixelSize: Appearance.font.pixelSize.normal
                color: Appearance.colors.colOnLayer1
                text: Config.options.bar.weather.enable ? Qt.locale().toString(DateTime.clock.date, "ddd dd/MM") : DateTime.date
            }
        }

        RowLayout {
            visible: Config.options.bar.weather.enable
            Layout.alignment: Qt.AlignVCenter
            spacing: 4

            MaterialSymbol {
                text: Weather.getWeatherIcon(Weather.data.condition)
                iconSize: Appearance.font.pixelSize.larger
                fill: 1
                color: Appearance.colors.colOnLayer1
            }

            StyledText {
                font.pixelSize: Appearance.font.pixelSize.normal
                color: Appearance.colors.colOnLayer1
                text: Weather.data.temp
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: GlobalStates.toggleLeftSidebar("clock")
    }
}
