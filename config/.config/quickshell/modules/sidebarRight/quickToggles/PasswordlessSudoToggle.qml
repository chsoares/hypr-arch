import "root:/"
import "root:/modules/common"
import "root:/modules/common/widgets"
import "root:/services"
import "../"
import QtQuick
import Quickshell

/**
 * Temporary (left click, 15 min) and until-reboot (right click)
 * passwordless sudo grants. Clicking while active revokes the grant.
 */
QuickToggleButton {
    toggled: PasswordlessSudo.active
    buttonIcon: PasswordlessSudo.iconName
    onClicked: {
        if (PasswordlessSudo.active) {
            PasswordlessSudo.disable();
        } else {
            GlobalStates.closeRightSidebar();
            PasswordlessSudo.enableTemporary();
        }
    }
    altAction: () => {
        if (PasswordlessSudo.active) {
            PasswordlessSudo.disable();
        } else {
            GlobalStates.closeRightSidebar();
            PasswordlessSudo.enableReboot();
        }
    }
}
