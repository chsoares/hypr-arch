pragma Singleton

import "root:/modules/common"
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.UPower

Singleton {
    id: root

    readonly property bool realAvailable: UPower.displayDevice.isLaptopBattery
    readonly property bool mockEnabled: Config.options?.battery?.mock?.enable ?? false
    readonly property bool mock: !realAvailable && mockEnabled
    readonly property bool available: realAvailable || mockEnabled

    readonly property var chargeState: {
        if (realAvailable)
            return UPower.displayDevice.state;
        if (mockEnabled)
            return Config.options.battery.mock.charging ? UPowerDeviceState.Charging : UPowerDeviceState.Discharging;
        return UPowerDeviceState.Unknown;
    }
    readonly property bool isCharging: chargeState == UPowerDeviceState.Charging
    readonly property bool isPluggedIn: isCharging || chargeState == UPowerDeviceState.PendingCharge || (mock && Config.options.battery.mock.charging)
    readonly property real percentage: realAvailable
        ? UPower.displayDevice.percentage
        : (mockEnabled ? Math.max(0, Math.min(1, (Config.options.battery.mock.level ?? 0) / 100)) : 0)
    readonly property bool allowAutomaticSuspend: Config.options.battery.automaticSuspend
    readonly property bool healthSupported: realAvailable ? (UPower.displayDevice.healthSupported ?? false) : mock
    readonly property real healthPercentage: realAvailable
        ? (UPower.displayDevice.healthPercentage ?? 0)
        : (mock ? 0.92 : 0)
    readonly property real timeToEmpty: realAvailable
        ? (UPower.displayDevice.timeToEmpty ?? 0)
        : (mock && !isCharging ? Math.round(percentage * 240 * 60) : 0)
    readonly property real timeToFull: realAvailable
        ? (UPower.displayDevice.timeToFull ?? 0)
        : (mock && isCharging ? Math.round((1 - percentage) * 90 * 60) : 0)
    readonly property real chargeRate: realAvailable
        ? Math.abs(UPower.displayDevice.changeRate ?? 0)
        : (mock ? (isCharging ? 18.4 : 7.6) : 0)
    readonly property real energy: realAvailable
        ? (UPower.displayDevice.energy ?? 0)
        : (mock ? percentage * 56 : 0)
    readonly property real energyCapacity: realAvailable
        ? (UPower.displayDevice.energyCapacity ?? 0)
        : (mock ? 56 : 0)
    readonly property string model: realAvailable ? (UPower.displayDevice.model ?? "") : (mock ? "Mock battery" : "")

    property bool isLow: percentage <= Config.options.battery.low / 100
    property bool isCritical: percentage <= Config.options.battery.critical / 100
    property bool isSuspending: percentage <= Config.options.battery.suspend / 100

    property bool isLowAndNotCharging: isLow && !isCharging
    property bool isCriticalAndNotCharging: isCritical && !isCharging
    property bool isSuspendingAndNotCharging: allowAutomaticSuspend && isSuspending && !isCharging

    onIsLowAndNotChargingChanged: {
        if (available && isLowAndNotCharging)
            Quickshell.execDetached(["bash", "-c", `notify-send "Low battery" "Consider plugging in your device" -u critical -a "Shell"`]);
    }

    onIsCriticalAndNotChargingChanged: {
        if (available && isCriticalAndNotCharging)
            Quickshell.execDetached(["bash", "-c", `notify-send "Critically low battery" "Automatic suspend triggers at ${Config.options.battery.suspend}%" -u critical -a "Shell"`]);
    }

    onIsSuspendingAndNotChargingChanged: {
        if (available && isSuspendingAndNotCharging) {
            Quickshell.execDetached(["bash", "-c", `systemctl suspend || loginctl suspend`]);
        }
    }
}
