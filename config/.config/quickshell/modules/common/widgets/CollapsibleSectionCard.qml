import "root:/modules/common"
import "root:/modules/common/widgets"
import QtQuick
import QtQuick.Layouts

/**
 * Collapsible panel section with the same geometry and animation as the
 * audio panel's Applications/Media cards.
 */
Rectangle {
    id: card

    property string title: ""
    property string iconName: ""
    property bool collapsible: true
    property bool collapsed: false
    property real contentSpacing: 4
    property alias headerActions: headerActionsRow.data
    property alias collapsedPreview: collapsedPreviewColumn.data
    property bool previewHidden: false

    readonly property real headerHeight: headerRow.implicitHeight
    readonly property real contentHeight: contentColumn.implicitHeight
    readonly property real previewHeight: collapsedPreviewColumn.children.length > 0
        ? collapsedPreviewColumn.implicitHeight
        : 0
    readonly property real visiblePreviewHeight: previewHidden ? 0 : previewHeight
    readonly property bool isCollapsed: card.collapsible && card.collapsed
    signal toggleRequested()

    default property alias content: contentColumn.data

    Layout.fillWidth: true
    color: Appearance.colors.colLayer2
    radius: Appearance.rounding.normal
    clip: true
    implicitHeight: 24 + headerHeight + (isCollapsed
        ? (visiblePreviewHeight > 0 ? 8 + visiblePreviewHeight : 0)
        : (contentHeight > 0 ? 8 + contentHeight : 0))

    Behavior on implicitHeight {
        NumberAnimation {
            duration: Appearance.animation.elementMove.duration
            easing.type: Appearance.animation.elementMove.type
            easing.bezierCurve: Appearance.animation.elementMove.bezierCurve
        }
    }

    RowLayout {
        id: headerRow
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            topMargin: 12
            leftMargin: 12
            rightMargin: 12
        }
        spacing: 8

        MaterialSymbol {
            Layout.alignment: Qt.AlignVCenter
            visible: card.iconName.length > 0
            text: card.iconName
            iconSize: Appearance.font.pixelSize.larger
            color: Appearance.colors.colOnLayer1
        }

        StyledText {
            Layout.fillWidth: true
            font.pixelSize: Appearance.font.pixelSize.large
            color: Appearance.colors.colOnLayer1
            text: card.title
        }

        Row {
            id: headerActionsRow
            visible: children.length > 0
            spacing: 4
            Layout.alignment: Qt.AlignVCenter
        }

        RippleButton {
            Layout.alignment: Qt.AlignVCenter
            visible: card.collapsible
            implicitWidth: 30
            implicitHeight: 30
            buttonRadius: Appearance.rounding.full
            colBackground: Appearance.colors.colLayer3Hover
            colBackgroundHover: Appearance.colors.colLayer3Active
            colRipple: Appearance.colors.colLayer3Active
            onClicked: card.toggleRequested()

            contentItem: MaterialSymbol {
                text: card.collapsed ? "keyboard_arrow_up" : "keyboard_arrow_down"
                iconSize: Appearance.font.pixelSize.larger
                horizontalAlignment: Text.AlignHCenter
                color: Appearance.colors.colOnLayer1
            }
        }
    }

    Item {
        id: previewArea
        visible: card.isCollapsed && card.visiblePreviewHeight > 0
        anchors {
            top: headerRow.bottom
            topMargin: 8
            left: parent.left
            right: parent.right
            leftMargin: 12
            rightMargin: 12
        }
        height: collapsedPreviewColumn.implicitHeight

        ColumnLayout {
            id: collapsedPreviewColumn
            width: parent.width
            spacing: card.contentSpacing
        }
    }

    Item {
        id: contentArea
        enabled: !card.isCollapsed
        anchors {
            top: headerRow.bottom
            topMargin: 8
            left: parent.left
            right: parent.right
            leftMargin: 12
            rightMargin: 12
        }
        height: contentColumn.implicitHeight
        opacity: card.isCollapsed ? 0 : 1

        Behavior on opacity {
            NumberAnimation {
                duration: Appearance.animation.elementMove.duration / 2
                easing.type: Appearance.animation.elementMove.type
                easing.bezierCurve: Appearance.animation.elementMove.bezierCurve
            }
        }

        ColumnLayout {
            id: contentColumn
            width: parent.width
            spacing: card.contentSpacing
        }
    }
}
