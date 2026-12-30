pragma Singleton
pragma ComponentBehavior: Bound

import "root:/modules/common"
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Stopwatch with an optional bar visibility toggle (eye button). No notifications.
 */
Singleton {
    id: root

    property double elapsedMs: 0
    property double startedAt: 0
    property bool running: false
    property bool showInBar: false
    property bool loaded: false

    readonly property bool active: root.running || root.elapsedMs > 0

    function formatLong(ms: real): string {
        const total = Math.max(0, Math.floor(ms));
        const centis = Math.floor((total % 1000) / 10);
        const totalSeconds = Math.floor(total / 1000);
        const s = totalSeconds % 60;
        const m = Math.floor(totalSeconds / 60) % 60;
        const h = Math.floor(totalSeconds / 3600);
        const base = h > 0
            ? `${h}:${String(m).padStart(2, "0")}:${String(s).padStart(2, "0")}`
            : `${String(m).padStart(2, "0")}:${String(s).padStart(2, "0")}`;
        return `${base}.${String(centis).padStart(2, "0")}`;
    }

    function formatShort(ms: real): string {
        const totalSeconds = Math.floor(Math.max(0, ms) / 1000);
        const s = totalSeconds % 60;
        const m = Math.floor(totalSeconds / 60) % 60;
        const h = Math.floor(totalSeconds / 3600);
        return h > 0
            ? `${h}:${String(m).padStart(2, "0")}:${String(s).padStart(2, "0")}`
            : `${String(m).padStart(2, "0")}:${String(s).padStart(2, "0")}`;
    }

    readonly property string formattedLong: root.formatLong(root.elapsedMs)
    readonly property string formattedShort: root.formatShort(root.elapsedMs)

    function saveState() {
        if (!root.loaded)
            return;
        stateFile.setText(JSON.stringify({
            "elapsedMs": root.elapsedMs,
            "startedAt": root.startedAt,
            "running": root.running,
            "showInBar": root.showInBar
        }, null, 2));
    }

    function loadState(text) {
        let data = {};
        try { data = JSON.parse(text || "{}"); } catch (e) { data = {}; }
        root.showInBar = !!data.showInBar;
        root.running = !!data.running;
        root.startedAt = Number(data.startedAt) || 0;
        if (root.running && root.startedAt > 0) {
            root.elapsedMs = Math.max(0, Date.now() - root.startedAt);
            root.startedAt = Date.now() - root.elapsedMs;
        } else {
            root.elapsedMs = Number(data.elapsedMs) || 0;
            root.running = false;
        }
        root.loaded = true;
        root.saveState();
    }

    function start() {
        if (root.running)
            return;
        root.startedAt = Date.now() - root.elapsedMs;
        root.running = true;
        root.saveState();
    }

    function pause() {
        if (!root.running)
            return;
        root.elapsedMs = Date.now() - root.startedAt;
        root.running = false;
        root.saveState();
    }

    function toggle() {
        if (root.running)
            root.pause();
        else
            root.start();
    }

    function reset() {
        root.running = false;
        root.elapsedMs = 0;
        root.startedAt = 0;
        root.saveState();
    }

    function toggleBar() {
        root.showInBar = !root.showInBar;
        root.saveState();
    }

    function tick() {
        if (!root.running)
            return;
        root.elapsedMs = Date.now() - root.startedAt;
    }

    Timer {
        interval: 50
        running: root.running
        repeat: true
        onTriggered: root.tick()
    }

    Timer {
        interval: 5000
        running: root.running
        repeat: true
        onTriggered: root.saveState()
    }

    FileView {
        id: stateFile
        path: Directories.stopwatchPath
        onLoaded: root.loadState(stateFile.text())
        onLoadFailed: (error) => {
            if (error == FileViewError.FileNotFound) {
                root.loaded = true;
                root.saveState();
            }
        }
    }
}
