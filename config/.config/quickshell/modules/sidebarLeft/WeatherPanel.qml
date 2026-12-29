import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/services"
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root

    Layout.fillWidth: true
    spacing: 10

    component StatLabel: StyledText {
        Layout.fillWidth: true
        elide: Text.ElideRight
        font.pixelSize: Appearance.font.pixelSize.smaller
        font.letterSpacing: 1
        color: Appearance.colors.colSubtext
    }

    component StatValue: StyledText {
        Layout.fillWidth: true
        elide: Text.ElideRight
        font.pixelSize: Appearance.font.pixelSize.normal
        color: Appearance.colors.colOnLayer1
    }

    component StatCell: ColumnLayout {
        property string label: ""
        property string value: ""

        Layout.fillWidth: true
        spacing: 2

        StatLabel {
            text: label.toUpperCase()
        }
        StatValue {
            text: value
        }
    }

    component FooterStat: ColumnLayout {
        property string iconName: ""
        property string label: ""
        property string value: ""

        Layout.fillWidth: true
        spacing: 2

        RowLayout {
            Layout.fillWidth: true
            spacing: 4

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                text: iconName
                iconSize: Appearance.font.pixelSize.small
                color: Appearance.colors.colSubtext
            }
            StatLabel {
                Layout.alignment: Qt.AlignVCenter
                text: label.toUpperCase()
            }
        }
        StatValue {
            text: value
        }
    }

    function dayLabel(dateString, index) {
        const date = new Date(`${dateString}T12:00:00`);
        if (isNaN(date.getTime()))
            return index === 0 ? qsTr("Today") : `D${index + 1}`;
        const today = new Date();
        const isToday = date.getFullYear() === today.getFullYear()
            && date.getMonth() === today.getMonth()
            && date.getDate() === today.getDate();
        if (isToday)
            return qsTr("Today");
        return Qt.locale().dayName(date.getDay(), Locale.ShortFormat).toUpperCase();
    }

    // Current conditions: large icon + temperature on the left, location and
    // stacked stats on the right.
    RowLayout {
        id: heroRow
        Layout.fillWidth: true
        spacing: 16

        RowLayout {
            Layout.alignment: Qt.AlignVCenter
            spacing: 8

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
            spacing: 4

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
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: Weather.data.city.toUpperCase()
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    font.letterSpacing: 1
                    color: Appearance.colors.colSubtext
                }
            }

            StyledText {
                Layout.fillWidth: true
                visible: text.length > 0
                elide: Text.ElideRight
                text: Weather.data.description
                font.pixelSize: Appearance.font.pixelSize.small
                color: Appearance.colors.colSubtext
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                StatCell {
                    label: qsTr("Feels")
                    value: Weather.data.feelsLike
                }
                StatCell {
                    label: qsTr("Wind")
                    value: Weather.data.windSpeed
                }
                StatCell {
                    label: qsTr("Humidity")
                    value: Weather.data.humidity
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: Appearance.colors.colOutlineVariant
        opacity: 0.55
    }

    // Daily forecast strip.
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
                spacing: 2

                StyledText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: root.dayLabel(forecastDay.modelData.date, forecastDay.index).toUpperCase()
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    font.letterSpacing: 1
                    color: Appearance.colors.colSubtext
                }

                MaterialSymbol {
                    Layout.alignment: Qt.AlignHCenter
                    text: Weather.getWeatherIcon(forecastDay.modelData.code, false)
                    iconSize: Appearance.font.pixelSize.huge
                    color: Appearance.colors.colOnLayer1
                }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 4

                    StyledText {
                        text: forecastDay.modelData.max
                        font.pixelSize: Appearance.font.pixelSize.normal
                        color: Appearance.colors.colOnLayer1
                    }
                    StyledText {
                        text: forecastDay.modelData.min
                        font.pixelSize: Appearance.font.pixelSize.normal
                        color: Appearance.colors.colSubtext
                    }
                }
            }
        }
    }

    // Extra conditions footer.
    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        FooterStat {
            iconName: "wb_twilight"
            label: qsTr("Sunrise")
            value: Weather.data.sunrise
        }
        FooterStat {
            iconName: "bedtime"
            label: qsTr("Sunset")
            value: Weather.data.sunset
        }
        FooterStat {
            iconName: Weather.getMoonPhase().icon
            label: qsTr("Moon")
            value: Weather.getMoonPhase().name
        }
        FooterStat {
            iconName: "rainy"
            label: qsTr("Rain")
            value: Weather.data.precipitation
        }
    }
}
