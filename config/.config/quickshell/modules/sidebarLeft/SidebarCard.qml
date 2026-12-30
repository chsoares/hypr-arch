import "root:/modules/common"
import "root:/modules/common/widgets"
import QtQuick
import QtQuick.Layouts

/**
 * Surface card with an icon + title header used by the left sidebar boxes.
 */
Rectangle {
    id: card

    property string title: ""
    property string iconName: ""
    property string trailingText: ""
    property real padding: 12
    property real contentSpacing: 8
    default property alias content: bodyColumn.data

    Layout.fillWidth: true
    implicitHeight: cardColumn.implicitHeight + card.padding * 2
    color: Appearance.colors.colLayer2
    radius: Appearance.rounding.normal
    clip: true

    ColumnLayout {
        id: cardColumn
        anchors.fill: parent
        anchors.margins: card.padding
        spacing: card.contentSpacing

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            visible: card.title.length > 0 || card.iconName.length > 0 || card.trailingText.length > 0

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                visible: card.iconName.length > 0
                text: card.iconName
                iconSize: Appearance.font.pixelSize.larger
                color: Appearance.colors.colTertiary
            }

            StyledText {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: card.title
                font.pixelSize: Appearance.font.pixelSize.large
                color: Appearance.colors.colOnLayer1
            }

            StyledText {
                Layout.alignment: Qt.AlignVCenter
                visible: card.trailingText.length > 0
                text: card.trailingText
                font.pixelSize: Appearance.font.pixelSize.small
                color: Appearance.colors.colSubtext
            }
        }

        ColumnLayout {
            id: bodyColumn
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: card.contentSpacing
        }
    }
}
