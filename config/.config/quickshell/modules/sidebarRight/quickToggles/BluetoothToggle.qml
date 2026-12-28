import "../"
import "root:/"
import "root:/services"
import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/modules/common/functions/string_utils.js" as StringUtils
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland

QuickToggleButton {
    visible: BluetoothStatus.available
    toggled: BluetoothStatus.bluetoothEnabled
    buttonIcon: BluetoothStatus.bluetoothConnected ? "bluetooth_connected" : BluetoothStatus.bluetoothEnabled ? "bluetooth" : "bluetooth_disabled"
    onClicked: {
        BluetoothStatus.toggle();
    }
    altAction: () => {
        GlobalStates.toggleRightSidebar("bluetooth");
    }
    StyledToolTip {
        content: StringUtils.format(qsTr("{0} | Right-click for devices"),
            (BluetoothStatus.bluetoothEnabled && BluetoothStatus.bluetoothDeviceName.length > 0) ?
            BluetoothStatus.bluetoothDeviceName : qsTr("Bluetooth"))
    }
}
