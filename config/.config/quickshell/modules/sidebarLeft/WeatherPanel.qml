import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/services"
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    Layout.fillWidth: true
    spacing: 8

    component WeatherMetric: RowLayout {
        property string iconName: ""
        property string value: ""

        spacing: 4

        MaterialSymbol {
            Layout.alignment: Qt.AlignVCenter
            text: iconName
            iconSize: Appearance.font.pixelSize.small
            color: Appearance.colors.colSubtext
        }

        StyledText {
            Layout.alignment: Qt.AlignVCenter
            text: value
            font.pixelSize: Appearance.font.pixelSize.small
            color: Appearance.colors.colOnLayer1
        }
    }

    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: 6

        MaterialSymbol {
            Layout.alignment: Qt.AlignVCenter
            text: "location_on"
            iconSize: Appearance.font.pixelSize.normal
            color: Appearance.colors.colSubtext
        }

        StyledText {
            Layout.alignment: Qt.AlignVCenter
            text: Weather.data.city
            font.pixelSize: Appearance.font.pixelSize.normal
            color: Appearance.colors.colSubtext
        }
    }

    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: 15

        MaterialSymbol {
            Layout.alignment: Qt.AlignVCenter
            text: Weather.getWeatherIcon(Weather.data.condition)
            iconSize: Appearance.font.pixelSize.huge * 2
            color: Appearance.colors.colPrimary
        }

        StyledText {
            Layout.alignment: Qt.AlignVCenter
            text: Weather.data.temp
            font.pixelSize: Appearance.font.pixelSize.huge * 2
            color: Appearance.colors.colOnLayer1
        }
    }

    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: 15

        WeatherMetric {
            iconName: "humidity_low"
            value: Weather.data.humidity
        }
        WeatherMetric {
            iconName: "air"
            value: Weather.data.windSpeed
        }
        WeatherMetric {
            iconName: "rainy"
            value: Weather.data.precipitation
        }
    }

    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: 25

        WeatherMetric {
            iconName: "wb_twilight"
            value: Weather.data.sunrise
        }
        WeatherMetric {
            iconName: "bedtime"
            value: Weather.data.sunset
        }
    }

    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: 6

        MaterialSymbol {
            Layout.alignment: Qt.AlignVCenter
            text: Weather.getMoonPhase().icon
            iconSize: Appearance.font.pixelSize.small
            color: Appearance.colors.colSubtext
        }

        StyledText {
            Layout.alignment: Qt.AlignVCenter
            text: Weather.getMoonPhase().name
            font.pixelSize: Appearance.font.pixelSize.small
            color: Appearance.colors.colOnLayer1
        }
    }
}
