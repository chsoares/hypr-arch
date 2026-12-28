import "root:/"
import "root:/services"
import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/modules/common/functions/string_utils.js" as StringUtils
import "../"
import QtQuick
import Quickshell

QuickToggleButton {
    toggled: Network.connected
    buttonIcon: Network.materialSymbol
    onClicked: {
        Network.toggleWifi()
    }
    altAction: () => {
        GlobalStates.toggleRightSidebar("network")
    }
}
