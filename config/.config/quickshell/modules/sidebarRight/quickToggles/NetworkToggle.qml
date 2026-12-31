import "root:/"
import "root:/services"
import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/modules/common/functions/string_utils.js" as StringUtils
import "../"
import QtQuick
import Quickshell

QuickToggleButton {
    toggled: Network.wifiAvailable ? Network.wifiEnabled : Network.networkingEnabled
    buttonIcon: Network.wifiAvailable
        ? (Network.wifiEnabled ? "wifi" : "wifi_off")
        : Network.materialSymbol
    onClicked: {
        if (Network.wifiAvailable)
            Network.toggleWifi()
        else
            Network.setNetworkingEnabled(!Network.networkingEnabled)
    }
    altAction: () => {
        GlobalStates.toggleRightSidebar("network")
    }
}
