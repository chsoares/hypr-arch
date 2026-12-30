pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Tracks the root-owned passwordless sudo grant for the current user.
 * The state file is written by /usr/local/libexec/passwordless-sudo and
 * reconciled by passwordless-sudo-reconcile.timer.
 */
Singleton {
    id: root

    readonly property string helperPath: "/usr/local/libexec/passwordless-sudo"
    readonly property string stateDir: "/var/lib/passwordless-sudo"
    readonly property int temporaryDuration: 900 // 15 minutes

    property int uid: -1
    property string mode: "" // "", "temporary", "reboot"
    property double expiresAt: 0
    property string stateBootId: ""
    property string currentBootId: ""
    property double nowSeconds: Date.now() / 1000
    property bool busy: false

    readonly property string statePath: root.uid >= 0
        ? root.stateDir + "/" + root.uid + ".json"
        : ""
    readonly property bool bootMatches: root.mode.length > 0
        && root.stateBootId.length > 0
        && root.currentBootId.length > 0
        && root.stateBootId === root.currentBootId
    readonly property bool temporaryActive: root.mode === "temporary"
        && root.bootMatches
        && root.expiresAt > root.nowSeconds
    readonly property bool rebootActive: root.mode === "reboot" && root.bootMatches
    readonly property bool active: root.temporaryActive || root.rebootActive
    readonly property int remainingSeconds: root.temporaryActive
        ? Math.max(0, Math.ceil(root.expiresAt - root.nowSeconds))
        : 0
    readonly property string remainingText: {
        if (!root.temporaryActive)
            return "";
        if (root.remainingSeconds >= 60)
            return Math.ceil(root.remainingSeconds / 60) + "m";
        return root.remainingSeconds + "s";
    }
    readonly property string iconName: !root.active
        ? "shield"
        : (root.mode === "temporary" ? "gpp_maybe" : "gpp_bad")

    function clearState() {
        root.mode = "";
        root.expiresAt = 0;
        root.stateBootId = "";
    }

    function parseStateText(text) {
        if (!text || text.trim().length === 0) {
            root.clearState();
            return;
        }
        try {
            const parsed = JSON.parse(text);
            // Grants tied to a process (e.g. the housekeeping update window)
            // are ephemeral implementation details and shouldn't show in the UI.
            if (parsed.ownerPid !== undefined && parsed.ownerPid !== null) {
                root.clearState();
                return;
            }
            root.mode = typeof parsed.mode === "string" ? parsed.mode : "";
            root.expiresAt = Number(parsed.expiresAt ?? 0);
            root.stateBootId = typeof parsed.bootId === "string" ? parsed.bootId : "";
            if (root.mode !== "temporary" && root.mode !== "reboot")
                root.clearState();
        } catch (e) {
            root.clearState();
        }
    }

    function reloadState() {
        if (root.uid < 0 || stateReader.running)
            return;
        stateReader.running = true;
    }

    function refresh() {
        bootIdFile.reload();
        root.reloadState();
    }

    function startAction(kind, requestedMode) {
        if (root.busy || root.uid < 0 || actionProcess.running)
            return;
        if (kind === "disable" && !root.active)
            return;
        root.busy = true;
        actionProcess.pendingMode = requestedMode;
        actionProcess.kind = kind;
        actionProcess.running = true;
    }

    function enableTemporary() {
        root.startAction("enable", "temporary");
    }

    function enableReboot() {
        root.startAction("enable", "reboot");
    }

    function disable() {
        root.startAction("disable", "");
    }

    Component.onCompleted: {
        root.refresh();
    }

    onStatePathChanged: {
        bootIdFile.reload();
        Qt.callLater(root.reloadState);
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: {
            root.nowSeconds = Date.now() / 1000;
        }
    }

    Timer {
        id: statePollTimer
        interval: 2000
        running: root.uid >= 0
        repeat: true
        onTriggered: root.reloadState()
    }

    Process {
        id: uidProcess
        running: true
        command: ["id", "-u"]
        stdout: SplitParser {
            onRead: data => {
                const parsed = parseInt(data.trim(), 10);
                if (!isNaN(parsed))
                    root.uid = parsed;
            }
        }
    }

    Process {
        id: actionProcess
        property string kind: ""
        property string pendingMode: ""
        command: {
            if (root.uid < 0 || kind.length === 0)
                return [];
            if (kind === "enable") {
                const args = [
                    "pkexec",
                    root.helperPath,
                    "enable",
                    "--uid",
                    String(root.uid),
                    "--mode",
                    pendingMode
                ];
                if (pendingMode === "temporary")
                    args.push("--duration", String(root.temporaryDuration));
                return args;
            }
            if (kind === "disable")
                return ["sudo", "-n", root.helperPath, "disable", "--uid", String(root.uid)];
            return [];
        }
        onExited: (exitCode, exitStatus) => {
            const finishedKind = actionProcess.kind;
            actionProcess.kind = "";
            actionProcess.pendingMode = "";
            root.busy = false;
            if (exitCode === 0 && finishedKind === "disable")
                invalidateSudoCache.running = true;
            root.reloadState();
        }
    }

    Process {
        id: invalidateSudoCache
        command: ["sudo", "-k"]
        onExited: (exitCode, exitStatus) => root.reloadState()
    }

    Process {
        id: stateReader
        command: root.statePath.length > 0 ? ["cat", root.statePath] : []
        stdout: StdioCollector { id: stateReaderStdout }
        onExited: (exitCode, exitStatus) => {
            if (root.statePath.length === 0)
                return;
            if (exitCode === 0)
                root.parseStateText(stateReaderStdout.text);
            else
                root.clearState();
        }
    }

    FileView {
        id: bootIdFile
        path: "/proc/sys/kernel/random/boot_id"
        onLoaded: root.currentBootId = bootIdFile.text().trim()
        onFileChanged: bootIdFile.reload()
    }
}
