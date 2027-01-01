import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/modules/common/functions/color_utils.js" as ColorUtils
import "root:/services"
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: root
    Layout.fillWidth: true
    spacing: 10

    property bool hideCity: false
    property bool hideForecast: false
    property bool editingCity: false
    property int suggestionIndex: 0
    readonly property string configuredCity: Weather.configuredCity

    function contentHeight(hideForecast, hideCity) {
        let total = 0;
        let count = 0;
        if (!hideCity) {
            total += cityArea.implicitHeight;
            count += 1;
        }
        total += currentRow.implicitHeight;
        count += 1;
        if (!hideForecast && Weather.forecast.length > 0) {
            total += forecastDivider.implicitHeight;
            total += forecastRow.implicitHeight;
            count += 2;
        }
        return total + Math.max(0, count - 1) * root.spacing;
    }

    function beginEditCity() {
        root.editingCity = true;
        root.suggestionIndex = 0;
        suggestionsTimer.stop();
        Weather.clearSuggestions();
        Qt.callLater(() => {
            cityInput.text = Weather.configuredCity;
            cityInput.selectAll();
            cityInput.forceActiveFocus();
        });
    }

    function finishEditCity() {
        root.editingCity = false;
        suggestionsTimer.stop();
        Weather.clearSuggestions();
    }

    function cancelEditCity() {
        if (!root.editingCity)
            return;
        root.finishEditCity();
    }

    function chooseSuggestion(suggestion) {
        if (!suggestion)
            return;
        const name = String(suggestion.name ?? "").trim();
        root.finishEditCity();
        if (name.length > 0)
            Weather.setCustomCity(name);
    }

    function commitCityInput() {
        if (!root.editingCity)
            return;
        const query = cityInput.text.trim();
        if (Weather.suggestions.length > 0
            && root.suggestionIndex >= 0
            && root.suggestionIndex < Weather.suggestions.length) {
            root.chooseSuggestion(Weather.suggestions[root.suggestionIndex]);
            return;
        }
        root.finishEditCity();
        if (query.length === 0)
            Weather.resetToAutoLocation();
        else
            Weather.setCustomCity(query);
    }

    function cityInputEdited(text) {
        root.suggestionIndex = 0;
        suggestionsTimer.restart();
    }

    function handleCityKey(event) {
        if (event.key === Qt.Key_Down) {
            if (Weather.suggestions.length > 0) {
                root.suggestionIndex = (root.suggestionIndex + 1) % Weather.suggestions.length;
                event.accepted = true;
            }
        } else if (event.key === Qt.Key_Up) {
            if (Weather.suggestions.length > 0) {
                root.suggestionIndex = (root.suggestionIndex - 1 + Weather.suggestions.length) % Weather.suggestions.length;
                event.accepted = true;
            }
        } else if (event.key === Qt.Key_Escape) {
            root.cancelEditCity();
            event.accepted = true;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.commitCityInput();
            event.accepted = true;
        }
    }

    Timer {
        id: suggestionsTimer
        interval: 300
        repeat: false
        onTriggered: Weather.requestCitySuggestions(cityInput.text)
    }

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

    // Location field: click to edit, with suggestions and a reset button
    // back to automatic IP geolocation.
    Item {
        id: cityArea
        visible: !root.hideCity
        Layout.fillWidth: true
        implicitHeight: cityBox.height
        z: 10

        Rectangle {
            id: cityBox
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: 38
            radius: Appearance.rounding.small
            color: (cityBoxMouse.containsMouse && !root.editingCity)
                ? Appearance.colors.colSecondaryContainerHover
                : Appearance.colors.colSecondaryContainer

            Behavior on color {
                animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
            }

            MouseArea {
                id: cityBoxMouse
                anchors.fill: parent
                enabled: !root.editingCity
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.beginEditCity()
            }

            RowLayout {
                id: cityRowContent
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                spacing: 8

                MaterialSymbol {
                    Layout.alignment: Qt.AlignVCenter
                    text: "location_on"
                    iconSize: Appearance.font.pixelSize.larger
                    fill: 1
                    color: Appearance.colors.colOnSecondaryContainer
                }

                StyledText {
                    id: cityText
                    visible: !root.editingCity
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    elide: Text.ElideRight
                    text: Weather.data.city
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: Appearance.colors.colOnSecondaryContainer
                }

                TextField {
                    id: cityInput
                    visible: root.editingCity
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    placeholderText: qsTr("Search city...")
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
                    onTextEdited: root.cityInputEdited(text)
                    Keys.onPressed: (event) => root.handleCityKey(event)
                    onActiveFocusChanged: {
                        if (!activeFocus && root.editingCity)
                            root.cancelEditCity();
                    }
                }

                RippleButton {
                    id: resetCityButton
                    visible: root.configuredCity.length > 0
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 28
                    implicitHeight: 28
                    buttonRadius: Appearance.rounding.full
                    colBackground: "transparent"
                    colBackgroundHover: Appearance.colors.colSecondaryContainerHover
                    colRipple: Appearance.colors.colSecondaryContainerActive
                    onClicked: {
                        root.finishEditCity();
                        Weather.resetToAutoLocation();
                    }

                    contentItem: MaterialSymbol {
                        text: "close"
                        iconSize: Appearance.font.pixelSize.normal
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        color: Appearance.colors.colOnSecondaryContainer
                    }

                }
            }
        }

        Rectangle {
            id: suggestionPopup
            visible: root.editingCity && Weather.suggestions.length > 0
            anchors.top: cityBox.bottom
            anchors.topMargin: 4
            anchors.left: cityBox.left
            anchors.right: cityBox.right
            height: suggestionColumn.implicitHeight + 8
            radius: Appearance.rounding.small
            color: Appearance.m3colors.m3surfaceContainerHigh
            border.width: 1
            border.color: ColorUtils.transparentize(Appearance.colors.colOutlineVariant, 0.55)
            clip: true
            z: 20

            Column {
                id: suggestionColumn
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 4
                spacing: 0

                Repeater {
                    model: Weather.suggestions

                    Rectangle {
                        id: suggestionRow
                        required property var modelData
                        required property int index

                        readonly property bool selected: index === root.suggestionIndex

                        width: parent.width
                        height: 38
                        radius: Appearance.rounding.verysmall
                        color: selected ? Appearance.colors.colSecondaryContainer : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            spacing: 8

                            MaterialSymbol {
                                Layout.alignment: Qt.AlignVCenter
                                text: "location_on"
                                iconSize: Appearance.font.pixelSize.normal
                                fill: 0
                                color: Appearance.colors.colAccent
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                spacing: 0

                                StyledText {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: suggestionRow.modelData.name
                                    font.pixelSize: Appearance.font.pixelSize.normal
                                    color: suggestionRow.selected
                                        ? Appearance.m3colors.m3onSecondaryContainer
                                        : Appearance.colors.colOnLayer1
                                }

                                StyledText {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: [suggestionRow.modelData.admin1, suggestionRow.modelData.country]
                                        .filter(part => part.length > 0)
                                        .join(", ")
                                    font.pixelSize: Appearance.font.pixelSize.smaller
                                    color: suggestionRow.selected
                                        ? ColorUtils.transparentize(Appearance.m3colors.m3onSecondaryContainer, 0.25)
                                        : Appearance.colors.colSubtext
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: root.suggestionIndex = suggestionRow.index
                            onClicked: root.chooseSuggestion(suggestionRow.modelData)
                        }
                    }
                }
            }
        }

        StyledRectangularShadow {
            target: suggestionPopup
            visible: suggestionPopup.visible
            z: 19
        }
    }

    // Current conditions: big icon + temperature on the left, icon-only
    // details on the right.
    RowLayout {
        id: currentRow
        Layout.fillWidth: true
        spacing: 16

        RowLayout {
            Layout.alignment: Qt.AlignVCenter
            spacing: 10

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                text: Weather.getWeatherIcon(Weather.data.condition)
                iconSize: Appearance.font.pixelSize.huge * 2
                color: Appearance.colors.colAccent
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
            spacing: 7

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

            WeatherMetric {
                Layout.fillWidth: true
                iconName: Weather.getMoonPhase().icon
                value: Weather.getMoonPhase().name
            }
        }
    }

    Rectangle {
        id: forecastDivider
        Layout.fillWidth: true
        visible: !root.hideForecast && Weather.forecast.length > 0
        implicitHeight: 1
        color: Appearance.colors.colOutlineVariant
        opacity: 0.4
    }

    RowLayout {
        id: forecastRow
        Layout.fillWidth: true
        spacing: 0
        visible: !root.hideForecast && Weather.forecast.length > 0

        Repeater {
            model: Weather.forecast

            ColumnLayout {
                id: forecastDay
                required property var modelData
                required property int index

                Layout.fillWidth: true
                spacing: 4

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
