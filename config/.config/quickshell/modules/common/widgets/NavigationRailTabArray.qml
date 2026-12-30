import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/modules/common/functions/color_utils.js" as ColorUtils
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Io

Item {
    id: root
    property int currentIndex: 0
    property bool expanded: false
    default property alias data: tabBarColumn.data  
    implicitHeight: tabBarColumn.implicitHeight
    implicitWidth: tabBarColumn.implicitWidth
    Layout.topMargin: 25
    readonly property Item firstButton: {
        for (let i = 0; i < tabBarColumn.children.length; ++i) {
            const child = tabBarColumn.children[i];
            if (child && child.baseSize !== undefined)
                return child;
        }
        return null;
    }

    Rectangle {
        property real itemHeight: root.firstButton ? root.firstButton.baseSize : 56
        property real baseHighlightHeight: root.firstButton ? root.firstButton.baseHighlightHeight : 32
        anchors {
            top: tabBarColumn.top
            left: tabBarColumn.left
            topMargin: itemHeight * root.currentIndex + (root.expanded ? 0 : ((itemHeight - baseHighlightHeight) / 2))
        }
        radius: Math.min(implicitWidth, implicitHeight) / 3
        color: Appearance.colors.colSecondaryContainer
        implicitHeight: root.expanded ? itemHeight : baseHighlightHeight
        implicitWidth: {
            const child = tabBarColumn.children[root.currentIndex];
            return child && child.visualWidth !== undefined ? child.visualWidth : 0;
        }

        Behavior on anchors.topMargin {
            NumberAnimation {
                duration: Appearance.animationCurves.expressiveFastSpatialDuration
                easing.type: Appearance.animation.elementMove.type
                easing.bezierCurve: Appearance.animationCurves.expressiveFastSpatial
            }
        }
    }
    ColumnLayout {
        id: tabBarColumn
        anchors.fill: parent
        spacing: 0

    }
}
