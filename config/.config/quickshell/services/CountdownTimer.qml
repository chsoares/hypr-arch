pragma Singleton
pragma ComponentBehavior: Bound

import "root:/modules/common"
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Single countdown timer. Appears in the bar while active; finished
 * notification supports snoozing 5 minutes.
 */
Singleton {
    id: root

    property double configuredSeconds: 300
    property double remaining: 0
    property double endAt: 0
    property bool running: false
    property bool showInBar: true
    property bool loaded: false

    readonly property bool active: running || remaining > 0

    function formatSeconds(seconds: real): string {
        const total = Math.max(0, Math.ceil(seconds));
        const h = Math.floor(total / 3600);
        const m = Math.floor((total % 3600) / 60);
        const s = total % 60;
        const mm = String(m).padStart(2, "0");
        const ss = String(s).padStart(2, "0");
        return h > 0 ? `${h}:${mm}:${ss}` : `${mm}:${ss}`;
    }

    readonly property string formattedRemaining: root.formatSeconds(root.remaining)

    function saveState() {
        if (!root.loaded)
            return;
        stateFile.setText(JSON.stringify({
            "configuredSeconds": root.configuredSeconds,
            "remaining": root.remaining,
            "endAt": root.endAt,
            "running": root.running,
            "showInBar": root.showInBar
        }, null, 2));
    }

    function loadState(text) {
        let data = {};
        try { data = JSON.parse(text || "{}"); } catch (e) { data = {}; }
        root.configuredSeconds = Number(data.configuredSeconds) > 0 ? Number(data.configuredSeconds) : 300;
        root.showInBar = data.showInBar !== false;
        root.running = !!data.running;
        root.endAt = Number(data.endAt) || 0;
        if (root.running && root.endAt > 0) {
            root.remaining = Math.max(0, (root.endAt - Date.now()) / 1000);
            if (root.remaining <= 0) {
                root.running = false;
                root.remaining = 0;
                root.endAt = 0;
            }
        } else {
            root.remaining = Number(data.remaining) > 0 ? Number(data.remaining) : 0;
            root.running = false;
        }
        root.loaded = true;
        root.saveState();
    }

    function start(seconds: real) {
        const duration = seconds > 0 ? seconds : root.configuredSeconds;
        if (duration <= 0)
            return;
        root.configuredSeconds = duration;
        root.remaining = duration;
        root.endAt = Date.now() + duration * 1000;
        root.running = true;
        root.saveState();
    }

    function pause() {
        if (!root.running)
            return;
        root.remaining = Math.max(0, (root.endAt - Date.now()) / 1000);
        root.running = false;
        root.saveState();
    }

    function resume() {
        if (root.running || root.remaining <= 0)
            return;
        root.endAt = Date.now() + root.remaining * 1000;
        root.running = true;
        root.saveState();
    }

    function toggle() {
        if (root.running)
            root.pause();
        else if (root.remaining > 0)
            root.resume();
        else
            root.start(root.configuredSeconds);
    }

    function toggleBar() {
        root.showInBar = !root.showInBar;
        root.saveState();
    }

    function reset() {
        root.running = false;
        root.remaining = 0;
        root.endAt = 0;
        root.saveState();
    }

    function snooze(seconds: real) {
        root.start(seconds);
    }

    function tick() {
        if (!root.running)
            return;
        const left = (root.endAt - Date.now()) / 1000;
        if (left <= 0) {
            root.remaining = 0;
            root.running = false;
            root.endAt = 0;
            root.saveState();
            Notifications.pushInternal({
                "appName": qsTr("Timer"),
                "iconName": "timer",
                "summary": qsTr("Timer finished"),
                "body": qsTr("Time is up"),
                "urgency": "2",
                    "actions": [
                    {"identifier": "snooze", "text": qsTr("+5 min"), "icon": "schedule"}
                ],
                "handlers": {
                    "snooze": () => root.snooze(300)
                }
            });
        } else {
            root.remaining = left;
        }
    }

    Timer {
        interval: 200
        running: root.running
        repeat: true
        onTriggered: root.tick()
    }

    FileView {
        id: stateFile
        path: Directories.countdownTimerPath
        onLoaded: root.loadState(stateFile.text())
        onLoadFailed: (error) => {
            if (error == FileViewError.FileNotFound) {
                root.loaded = true;
                root.saveState();
            }
        }
    }
}
