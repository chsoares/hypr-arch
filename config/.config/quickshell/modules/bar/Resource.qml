import "root:/modules/common"
import "root:/modules/common/widgets"
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Item {
    id: root
    required property string iconName
    required property double percentage
    property bool shown: true

    readonly property bool warningColors: Config.options?.bar?.resources?.warningColors ?? true
    readonly property color warningColor: Appearance.colors.colWarning
    readonly property color dangerColor: Appearance.colors.colDanger
    readonly property color progressColor: {
        if (root.warningColors) {
            if (root.percentage > 0.90)
                return root.dangerColor;
            if (root.percentage > 0.70)
                return root.warningColor;
        }
        return Appearance.m3colors.m3onSecondaryContainer;
    }
    clip: true
    visible: width > 0 && height > 0
    implicitWidth: resourceRowLayout.x < 0 ? 0 : childrenRect.width
    implicitHeight: childrenRect.height

    RowLayout {
        spacing: 4
        id: resourceRowLayout
        x: shown ? 0 : -resourceRowLayout.width

        CircularProgress {
            Layout.alignment: Qt.AlignVCenter
            lineWidth: 2
            value: percentage
            size: 26
            secondaryColor: Appearance.colors.colSecondaryContainer
            primaryColor: root.progressColor

            MaterialSymbol {
                anchors.centerIn: parent
                fill: 0
                text: iconName
                iconSize: Appearance.font.pixelSize.normal
                color: Appearance.m3colors.m3onSecondaryContainer
            }

        }


        Behavior on x {
            animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
        }

    }

    Behavior on implicitWidth {
        NumberAnimation {
            duration: Appearance.animation.elementMove.duration
            easing.type: Appearance.animation.elementMove.type
            easing.bezierCurve: Appearance.animation.elementMove.bezierCurve
        }
    }
}