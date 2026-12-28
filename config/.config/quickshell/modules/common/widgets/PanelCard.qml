import "root:/modules/common"
import QtQuick
import QtQuick.Layouts

/**
 * Surface card shared by sidebar panels (layer2 by default).
 */
Rectangle {
    id: card

    property color fillColor: Appearance.colors.colLayer2
    property real contentSpacing: 8
    property real padding: 12
    default property alias content: cardColumn.data

    Layout.fillWidth: true
    implicitHeight: cardColumn.implicitHeight + card.padding * 2
    color: card.fillColor
    radius: Appearance.rounding.normal
    clip: true

    ColumnLayout {
        id: cardColumn
        anchors.fill: parent
        anchors.margins: card.padding
        spacing: card.contentSpacing
    }
}
