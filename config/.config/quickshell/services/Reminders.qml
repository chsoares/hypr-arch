pragma Singleton
pragma ComponentBehavior: Bound

import "root:/modules/common"
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Alarms and event/duration reminders.
 * Triggers: exact time, duration, next unlock, next boot/wake.
 * Snoozes 15 minutes or 1 hour from the notification actions.
 */
Singleton {
    id: root

    property var items: []
    property var snoozes: []
    property int nextId: 1
    property string loadedBootId: ""
    property string currentBootId: ""
    property bool stateLoaded: false
    property bool bootChecked: false

    readonly property int dayMs: 24 * 60 * 60 * 1000

    function formatDuration(seconds: real): string {
        const total = Math.max(0, Math.round(seconds));
        const h = Math.floor(total / 3600);
        const m = Math.floor((total % 3600) / 60);
        const s = total % 60;
        if (h > 0)
            return s > 0 ? `${h}h ${m}m ${s}s` : `${h}h ${m}m`;
        if (m > 0)
            return s > 0 ? `${m}m ${s}s` : `${m} min`;
        return `${s}s`;
    }

    function formatClock(ms: double): string {
        const d = new Date(ms);
        return `${String(d.getHours()).padStart(2, "0")}:${String(d.getMinutes()).padStart(2, "0")}`;
    }

    function formatCountdown(ms: double): string {
        const total = Math.max(0, Math.ceil(ms / 1000));
        const h = Math.floor(total / 3600);
        const m = Math.floor((total % 3600) / 60);
        const sec = total % 60;
        const mm = String(m).padStart(2, "0");
        const ss = String(sec).padStart(2, "0");
        return h > 0 ? `${h}:${mm}:${ss}` : `${mm}:${ss}`;
    }

    function describe(item): string {
        if (!item)
            return "";
        if (item.type === "time")
            return item.repeatDaily ? `${item.time} • ${qsTr("Daily")}` : item.time;
        if (item.type === "duration")
            return formatDuration(item.durationSeconds);
        if (item.type === "unlock")
            return item.repeatDaily ? qsTr("Every unlock") : qsTr("Next unlock");
        if (item.type === "restart")
            return item.repeatDaily ? qsTr("Every restart") : qsTr("Next restart");
        return "";
    }

    function nextTimeFor(timeText: string): double {
        const parts = String(timeText ?? "").split(":");
        if (parts.length !== 2)
            return 0;
        const h = Number(parts[0]);
        const m = Number(parts[1]);
        if (!isFinite(h) || !isFinite(m) || h < 0 || h > 23 || m < 0 || m > 59)
            return 0;
        const d = new Date();
        d.setHours(h, m, 0, 0);
        if (d.getTime() <= Date.now())
            d.setDate(d.getDate() + 1);
        return d.getTime();
    }

    function computeNextTrigger(item) {
        if (item.type === "time") {
            const next = root.nextTimeFor(item.time);
            item.nextTrigger = next > 0 ? next : Date.now() + root.dayMs;
        } else if (item.type === "duration") {
            item.nextTrigger = Date.now() + Math.max(1, Number(item.durationSeconds) || 0) * 1000;
        } else {
            item.nextTrigger = 0;
        }
    }

    function saveState() {
        if (!root.stateLoaded)
            return;
        stateFile.setText(JSON.stringify({
            "bootId": root.currentBootId || root.loadedBootId,
            "items": root.items,
            "snoozes": root.snoozes
        }, null, 2));
    }

    function loadState(text) {
        let data = {};
        try {
            data = JSON.parse(text || "{}");
        } catch (e) {
            data = {};
        }
        root.items = Array.isArray(data.items) ? data.items : [];
        for (const item of root.items) {
            if (item.type === "bootwake")
                item.type = "restart";
        }
        root.snoozes = Array.isArray(data.snoozes) ? data.snoozes : [];
        root.loadedBootId = data.bootId ?? "";
        let maxId = 0;
        for (const item of root.items)
            maxId = Math.max(maxId, Number(item.id) || 0);
        for (const snooze of root.snoozes)
            maxId = Math.max(maxId, Number(snooze.id) || 0);
        root.nextId = maxId + 1;
        for (const item of root.items) {
            if ((item.type === "time" || item.type === "duration") && !(item.nextTrigger > 0))
                root.computeNextTrigger(item);
        }
        root.stateLoaded = true;
        root.tryBootCheck();
        root.tick();
    }

    function tryBootCheck() {
        if (!root.stateLoaded || !root.currentBootId || root.bootChecked)
            return;
        root.bootChecked = true;
        if (root.loadedBootId && root.loadedBootId !== root.currentBootId)
            root.triggerEvent("boot");
        root.loadedBootId = root.currentBootId;
        root.saveState();
    }

    function pushNotification(label, detail, reminderId) {
        const id = reminderId;
        Notifications.pushInternal({
            "appName": qsTr("Reminders"),
            "iconName": "reminder",
            "summary": label.length > 0 ? label : qsTr("Reminder"),
            "body": detail,
            "urgency": "2",
            "actions": [
                {"identifier": "snooze15", "text": qsTr("+15 min"), "icon": "schedule"},
                {"identifier": "snooze60", "text": qsTr("+1 h"), "icon": "schedule"}
            ],
            "handlers": {
                "snooze15": () => root.scheduleSnooze(id, label, detail, 15 * 60),
                "snooze60": () => root.scheduleSnooze(id, label, detail, 60 * 60)
            }
        });
    }

    function scheduleSnooze(reminderId, label, detail, seconds) {
        const next = root.snoozes.slice();
        next.push({
            "id": root.nextId++,
            "reminderId": reminderId,
            "label": label,
            "detail": detail,
            "at": Date.now() + seconds * 1000,
            "durationSeconds": seconds,
            "enabled": true
        });
        root.snoozes = next;
        root.saveState();
    }

    function triggerReminder(item) {
        if (!item)
            return;
        const label = String(item.label ?? "");
        const detail = root.describe(item);
        root.pushNotification(label, detail, item.id);
    }

    function fireScheduled(item) {
        root.triggerReminder(item);
        if (item.repeatDaily) {
            if (item.type === "time") {
                item.nextTrigger = root.nextTimeFor(item.time);
            } else {
                let next = item.nextTrigger + root.dayMs;
                while (next <= Date.now())
                    next += root.dayMs;
                item.nextTrigger = next;
            }
        } else {
            item.enabled = false;
            item.nextTrigger = 0;
        }
    }

    function tick() {
        if (!root.stateLoaded)
            return;
        const now = Date.now();
        let changed = false;
        for (const item of root.items) {
            if (!item.enabled || (item.type !== "time" && item.type !== "duration"))
                continue;
            if (item.nextTrigger > 0 && item.nextTrigger <= now) {
                root.fireScheduled(item);
                changed = true;
            }
        }
        if (root.snoozes.some(snooze => snooze.enabled !== false && snooze.at <= now)) {
            const remaining = [];
            for (const snooze of root.snoozes) {
                if (snooze.enabled !== false && snooze.at <= now) {
                    root.pushNotification(String(snooze.label ?? ""), String(snooze.detail ?? ""), snooze.reminderId);
                } else {
                    remaining.push(snooze);
                }
            }
            root.snoozes = remaining;
            changed = true;
        }
        if (changed) {
            root.items = root.items.slice();
            root.saveState();
        }
    }

    function triggerEvent(kind: string) {
        if (!root.stateLoaded)
            return;
        let changed = false;
        const next = root.items.slice();
        for (const item of next) {
            if (!item.enabled || (item.type !== "unlock" && item.type !== "restart"))
                continue;
            const matches = kind === "unlock"
                ? item.type === "unlock"
                : (item.type === "unlock" || item.type === "restart");
            if (!matches)
                continue;
            if (!item.repeatDaily)
                item.enabled = false;
            root.triggerReminder(item);
            changed = true;
        }
        if (changed) {
            root.items = next;
            root.saveState();
        }
    }

    function toggleSnoozeEnabled(id) {
        const next = root.snoozes.slice();
        const snooze = next.find(x => x.id === id);
        if (!snooze)
            return;
        const enabling = snooze.enabled === false;
        snooze.enabled = enabling;
        if (enabling && snooze.at <= Date.now())
            snooze.at = Date.now() + Math.max(1, Number(snooze.durationSeconds) || 900) * 1000;
        root.snoozes = next;
        root.saveState();
    }

    function removeSnooze(id) {
        root.snoozes = root.snoozes.filter(snooze => snooze.id !== id);
        root.saveState();
    }

    function addItem(data) {
        const item = Object.assign({
            "id": root.nextId++,
            "label": "",
            "type": "time",
            "enabled": true,
            "repeatDaily": false,
            "time": "08:00",
            "durationSeconds": 600,
            "nextTrigger": 0
        }, data);
        root.computeNextTrigger(item);
        root.items = [...root.items, item];
        root.saveState();
    }

    function updateItem(id, data) {
        const next = root.items.slice();
        const index = next.findIndex(item => item.id === id);
        if (index < 0)
            return;
        const item = Object.assign({}, next[index], data, {"enabled": true});
        root.computeNextTrigger(item);
        next[index] = item;
        root.items = next;
        root.saveState();
    }

    function removeItem(id) {
        root.items = root.items.filter(item => item.id !== id);
        root.snoozes = root.snoozes.filter(snooze => snooze.reminderId !== id);
        root.saveState();
    }

    function toggleEnabled(id) {
        const next = root.items.slice();
        const item = next.find(x => x.id === id);
        if (!item)
            return;
        item.enabled = !item.enabled;
        if (item.enabled && (item.type === "time" || item.type === "duration"))
            root.computeNextTrigger(item);
        root.items = next;
        root.saveState();
    }

    function toggleRepeatDaily(id) {
        const next = root.items.slice();
        const item = next.find(x => x.id === id);
        if (!item)
            return;
        item.repeatDaily = !item.repeatDaily;
        root.items = next;
        root.saveState();
    }

    Timer {
        interval: 500
        running: true
        repeat: true
        onTriggered: root.tick()
    }

    FileView {
        id: bootIdFile
        path: "/proc/sys/kernel/random/boot_id"
        onLoaded: {
            root.currentBootId = bootIdFile.text().trim();
            root.tryBootCheck();
        }
    }

    FileView {
        id: stateFile
        path: Directories.remindersPath
        onLoaded: root.loadState(stateFile.text())
        onLoadFailed: (error) => {
            if (error == FileViewError.FileNotFound) {
                root.stateLoaded = true;
                root.tryBootCheck();
                root.saveState();
            }
        }
    }

    Process {
        id: wakeMonitor
        running: true
        command: ["bash", "-c", `dbus-monitor --system "type='signal',interface='org.freedesktop.login1.Manager',member='PrepareForSleep'"`]
        stdout: SplitParser {
            onRead: data => {
                if (String(data).includes("boolean false"))
                    root.triggerEvent("wake");
            }
        }
    }

    Process {
        id: unlockMonitor
        running: true
        command: ["bash", "-c", `while true; do if pgrep -x hyprlock >/dev/null 2>&1; then while pgrep -x hyprlock >/dev/null 2>&1; do sleep 0.4; done; echo unlocked; fi; sleep 0.4; done`]
        stdout: SplitParser {
            onRead: data => {
                if (String(data).trim() === "unlocked")
                    root.triggerEvent("unlock");
            }
        }
    }
}
