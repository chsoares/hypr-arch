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

    function dayLabel(dateString, index) {
        const date = new Date(`${dateString}T12:00:00`);
        if (!isNaN(date.getTime())) {
            const today = new Date();
            const isToday = date.getFullYear() === today.getFullYear()
                && date.getMonth() === today.getMonth()
                && date.getDate() === today.getDate();
            if (isToday)
                return qsTr("Today");
            return Qt.locale().dayName(date.getDay(), Locale.ShortFormat);
        }
        return index === 0 ? qsTr("Today") : `D${index + 1}`;
    }

    // Current conditions: big icon + temperature on the left, with location
    // and icon-only details distributed across the right column.
    RowLayout {
        Layout.fillWidth: true
        spacing: 16

        RowLayout {
            Layout.alignment: Qt.AlignVCenter
            spacing: 10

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

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                MaterialSymbol {
                    Layout.alignment: Qt.AlignVCenter
                    text: "location_on"
                    iconSize: Appearance.font.pixelSize.normal
                    color: Appearance.colors.colSubtext
                }

                StyledText {
                    Layout.alignment: Qt.AlignVCenter
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: Weather.data.city
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: Appearance.colors.colSubtext
                }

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

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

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
                Layout.fillWidth: true
                spacing: 12

                WeatherMetric {
                    iconName: "wb_twilight"
                    value: Weather.data.sunrise
                }
                WeatherMetric {
                    iconName: "bedtime"
                    value: Weather.data.sunset
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        visible: Weather.forecast.length > 0
        implicitHeight: 1
        color: Appearance.colors.colOutlineVariant
        opacity: 0.4
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 0
        visible: Weather.forecast.length > 0

        Repeater {
            model: Weather.forecast

            ColumnLayout {
                id: forecastDay
                required property var modelData
                required property int index

                Layout.fillWidth: true
                spacing: 3

                StyledText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: root.dayLabel(forecastDay.modelData.date, forecastDay.index)
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: Appearance.colors.colSubtext
                }

                MaterialSymbol {
                    Layout.alignment: Qt.AlignHCenter
                    text: Weather.getWeatherIcon(forecastDay.modelData.code, false)
                    iconSize: Appearance.font.pixelSize.huge
                    color: Appearance.colors.colPrimary
                }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 4

                    StyledText {
                        text: forecastDay.modelData.max
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.colors.colOnLayer1
                    }
                    StyledText {
                        text: forecastDay.modelData.min
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.colors.colSubtext
                    }
                }
            }
        }
    }
}
