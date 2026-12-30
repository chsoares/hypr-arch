pragma Singleton
pragma ComponentBehavior: Bound

import "root:/modules/common"
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Pomodoro timer with focus / short break / long break phases.
 */
Singleton {
    id: root

    property string phase: "focus" // focus | shortBreak | longBreak
    property bool running: false
    property bool active: false
    property double remaining: 0
    property double endAt: 0
    property int completedFocuses: 0
    property bool showInBar: false
    property bool loaded: false

    readonly property int cycles: Math.max(1, Number(Config.options?.time?.pomodoro?.cyclesBeforeLongBreak ?? 4))
    readonly property int focusSeconds: Math.max(1, Number(Config.options?.time?.pomodoro?.focus ?? 1500))
    readonly property int shortBreakSeconds: Math.max(1, Number(Config.options?.time?.pomodoro?.breakTime ?? 300))
    readonly property int longBreakSeconds: Math.max(1, Number(Config.options?.time?.pomodoro?.longBreak ?? 900))

    function phaseDuration(phaseName: string): double {
        if (phaseName === "shortBreak")
            return root.shortBreakSeconds;
        if (phaseName === "longBreak")
            return root.longBreakSeconds;
        return root.focusSeconds;
    }

    function phaseLabel(): string {
        if (root.phase === "shortBreak")
            return qsTr("Short break");
        if (root.phase === "longBreak")
            return qsTr("Long break");
        return qsTr("Focus");
    }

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
            "phase": root.phase,
            "running": root.running,
            "active": root.active,
            "remaining": root.remaining,
            "endAt": root.endAt,
            "completedFocuses": root.completedFocuses,
            "showInBar": root.showInBar
        }, null, 2));
    }

    function loadState(text) {
        let data = {};
        try { data = JSON.parse(text || "{}"); } catch (e) { data = {}; }
        root.phase = ["focus", "shortBreak", "longBreak"].includes(data.phase) ? data.phase : "focus";
        root.completedFocuses = Math.max(0, Math.min(root.cycles, Number(data.completedFocuses) || 0));
        root.showInBar = data.showInBar === true;
        root.active = data.active === true || data.running === true;
        root.running = data.running === true;
        root.endAt = Number(data.endAt) || 0;
        root.remaining = Number(data.remaining) > 0 ? Number(data.remaining) : root.phaseDuration(root.phase);
        if (root.running && root.endAt > 0) {
            const left = (root.endAt - Date.now()) / 1000;
            if (left <= 0) {
                root.running = false;
                root.active = false;
                root.phase = "focus";
                root.completedFocuses = 0;
                root.remaining = root.focusSeconds;
                root.endAt = 0;
            } else {
                root.remaining = left;
            }
        }
        if (!root.active)
            root.remaining = root.phaseDuration(root.phase);
        root.loaded = true;
        root.saveState();
    }

    function start() {
        if (root.running)
            return;
        if (!root.active || root.remaining <= 0) {
            root.remaining = root.phaseDuration(root.phase);
            root.active = true;
        }
        root.endAt = Date.now() + root.remaining * 1000;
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
        if (root.running || !root.active || root.remaining <= 0)
            return;
        root.endAt = Date.now() + root.remaining * 1000;
        root.running = true;
        root.saveState();
    }

    function toggle() {
        if (root.running)
            root.pause();
        else if (root.active && root.remaining > 0)
            root.resume();
        else
            root.start();
    }

    function reset() {
        root.running = false;
        root.active = false;
        root.phase = "focus";
        root.completedFocuses = 0;
        root.remaining = root.focusSeconds;
        root.endAt = 0;
        root.saveState();
    }

    function advanceForward() {
        if (root.phase === "focus") {
            root.completedFocuses = Math.min(root.cycles, root.completedFocuses + 1);
            root.phase = root.completedFocuses >= root.cycles ? "longBreak" : "shortBreak";
        } else if (root.phase === "shortBreak") {
            root.phase = "focus";
        } else {
            root.completedFocuses = 0;
            root.phase = "focus";
        }
    }

    function skipNext() {
        root.advanceForward();
        root.remaining = root.phaseDuration(root.phase);
        root.endAt = root.running ? Date.now() + root.remaining * 1000 : 0;
        root.saveState();
    }

    function skipPrevious() {
        if (root.phase === "shortBreak") {
            root.phase = "focus";
            root.completedFocuses = Math.max(0, root.completedFocuses - 1);
        } else if (root.phase === "longBreak") {
            root.phase = "focus";
            root.completedFocuses = Math.max(0, root.cycles - 1);
        } else {
            if (root.completedFocuses === 0) {
                root.phase = "longBreak";
                root.completedFocuses = root.cycles;
            } else {
                root.phase = "shortBreak";
            }
        }
        root.remaining = root.phaseDuration(root.phase);
        root.endAt = root.running ? Date.now() + root.remaining * 1000 : 0;
        root.saveState();
    }

    function addTime(seconds: real) {
        root.remaining = Math.max(0, root.remaining) + seconds;
        if (root.running)
            root.endAt += seconds * 1000;
        root.saveState();
    }

    function toggleBar() {
        root.showInBar = !root.showInBar;
        root.saveState();
    }

    function notifyPhaseChange(oldPhase: string) {
        const summary = oldPhase === "focus" ? qsTr("Focus finished") : qsTr("Break finished");
        let body = qsTr("Back to focus");
        if (root.phase === "shortBreak")
            body = qsTr("Time for a short break");
        else if (root.phase === "longBreak")
            body = qsTr("Time for a long break");
        Notifications.pushInternal({
            "appName": qsTr("Pomodoro"),
            "iconName": "self_improvement",
            "summary": summary,
            "body": body,
            "urgency": "2",
            "actions": [
                {"identifier": "add5", "text": qsTr("+5 min"), "icon": "schedule"}
            ],
            "handlers": {
                "add5": () => root.addTime(300)
            }
        });
    }

    function finishPhase() {
        const oldPhase = root.phase;
        root.advanceForward();
        root.remaining = root.phaseDuration(root.phase);
        root.active = true;
        root.running = true;
        root.endAt = Date.now() + root.remaining * 1000;
        root.saveState();
        root.notifyPhaseChange(oldPhase);
    }

    function tick() {
        if (!root.running)
            return;
        const left = (root.endAt - Date.now()) / 1000;
        if (left <= 0)
            root.finishPhase();
        else
            root.remaining = left;
    }

    Timer {
        interval: 200
        running: root.running
        repeat: true
        onTriggered: root.tick()
    }

    FileView {
        id: stateFile
        path: Directories.pomodoroPath
        onLoaded: root.loadState(stateFile.text())
        onLoadFailed: (error) => {
            if (error == FileViewError.FileNotFound) {
                root.remaining = root.phaseDuration(root.phase);
                root.loaded = true;
                root.saveState();
            }
        }
    }
}
