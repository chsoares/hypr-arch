import "root:/modules/common"
import "root:/services"
import "root:/modules/common/functions/color_utils.js" as ColorUtils
import "./notification_utils.js" as NotificationUtils
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Notifications

Rectangle { // App icon
    id: root
    property var appIcon: ""
    property var summary: ""
    property var urgency: NotificationUrgency.Normal
    property string iconName: ""
    property bool onAccent: false
    property var image: ""
    property bool notifImageFailed: false
    property bool localImageChecked: false
    property bool localImageExists: false
    property real scale: 1
    property real size: 45 * scale
    property real materialIconScale: 0.57
    property real appIconScale: 0.7
    property real smallAppIconScale: 0.49
    property real materialIconSize: size * materialIconScale
    property real appIconSize: size * appIconScale
    property real smallAppIconSize: size * smallAppIconScale

    readonly property string imageIconName: {
        const img = String(root.image ?? "");
        const prefix = "image://icon/";
        if (!img.startsWith(prefix))
            return "";
        const rest = img.slice(prefix.length);
        if (rest.startsWith("/") || rest.toLowerCase().startsWith("file:"))
            return "";
        return rest;
    }
    readonly property string localImagePath: {
        const img = String(root.image ?? "");
        if (img.startsWith("image://qsimage/"))
            return "";
        if (img.startsWith("image://icon/")) {
            const rest = img.slice("image://icon/".length);
            if (rest.startsWith("/"))
                return rest;
            if (rest.toLowerCase().startsWith("file:")) {
                try { return decodeURIComponent(rest.slice("file://".length)); } catch (e) { return ""; }
            }
            return "";
        }
        if (img.toLowerCase().startsWith("file:///")) {
            try { return decodeURIComponent(img.slice("file://".length)); } catch (e) { return ""; }
        }
        return "";
    }
    readonly property bool imageIsQsImage: String(root.image ?? "").startsWith("image://qsimage/")
    readonly property bool hasImage: !notifImageFailed && (imageIsQsImage ||
        (localImagePath.length > 0 && localImageChecked && localImageExists))

    function resolveIconName(name) {
        if (!name || name.length === 0)
            return "";
        if (AppSearch.iconExists(name))
            return name;
        const guessed = AppSearch.guessIcon(name);
        return AppSearch.iconExists(guessed) ? guessed : "";
    }
    readonly property string resolvedAppIcon: {
        const fromApp = resolveIconName(String(root.appIcon ?? ""));
        if (fromApp.length > 0)
            return fromApp;
        return resolveIconName(root.imageIconName);
    }
    readonly property bool hasAppIcon: resolvedAppIcon.length > 0

    function checkLocalImage() {
        root.localImageExists = false;
        root.localImageChecked = false;
        imageFileCheck.running = false;
        if (root.localImagePath.length > 0)
            imageFileCheck.running = true;
    }

    onImageChanged: {
        root.notifImageFailed = false;
        root.checkLocalImage();
    }
    onLocalImagePathChanged: root.checkLocalImage()
    Component.onCompleted: root.checkLocalImage()

    Process {
        id: imageFileCheck
        command: ["test", "-f", root.localImagePath]
        onExited: (exitCode, exitStatus) => {
            root.localImageChecked = true;
            root.localImageExists = (exitCode === 0);
        }
    }

    implicitWidth: size
    implicitHeight: size
    radius: size / 3
    color: "transparent"
    Loader {
        id: materialSymbolLoader
        active: !root.hasImage && !root.hasAppIcon
        anchors.fill: parent
        sourceComponent: MaterialSymbol {
            text: {
                if (root.iconName.length > 0)
                    return root.iconName;
                const defaultIcon = NotificationUtils.findSuitableMaterialSymbol("")
                const guessedIcon = NotificationUtils.findSuitableMaterialSymbol(root.summary)
                return (root.urgency == NotificationUrgency.Critical && guessedIcon === defaultIcon) ?
                    "release_alert" : guessedIcon
            }
            anchors.fill: parent
            color: root.onAccent ? Appearance.m3colors.m3onAccent :
                (root.urgency == NotificationUrgency.Critical ?
                    Appearance.m3colors.m3error :
                    Appearance.colors.colOnLayer2)
            iconSize: root.materialIconSize
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }
    Loader {
        id: appIconLoader
        active: !root.hasImage && root.hasAppIcon
        anchors.centerIn: parent
        sourceComponent: IconImage {
            id: appIconImage
            implicitSize: root.appIconSize
            asynchronous: true
            source: Quickshell.iconPath(root.resolvedAppIcon, "image-missing")
        }
    }
    Loader {
        id: notifImageLoader
        active: root.hasImage
        anchors.fill: parent
        sourceComponent: Item {
            anchors.fill: parent
            Image {
                id: notifImage
                anchors.fill: parent
                readonly property int size: parent.width

                source: root.hasImage ? root.image : ""
                fillMode: Image.PreserveAspectCrop
                cache: false
                antialiasing: true
                asynchronous: true
                onStatusChanged: {
                    if (status === Image.Error)
                        root.notifImageFailed = true;
                }

                width: size
                height: size
                sourceSize.width: size
                sourceSize.height: size

                layer.enabled: true
                layer.effect: OpacityMask {
                    maskSource: Rectangle {
                        width: notifImage.size
                        height: notifImage.size
                        radius: notifImage.size / 3
                    }
                }
            }
            Loader {
                id: notifImageAppIconLoader
                active: root.hasImage && root.hasAppIcon
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                sourceComponent: IconImage {
                    implicitSize: root.smallAppIconSize
                    asynchronous: true
                    source: Quickshell.iconPath(root.resolvedAppIcon, "image-missing")
                }
            }
        }
    }
}
