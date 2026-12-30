pragma Singleton
pragma ComponentBehavior: Bound

import "root:/modules/common"
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Download/upload speed test shared by the Network panel and the periodic
 * resources baseline used by the bar. Uses Ookla's Speedtest CLI
 * (speedtest.net, package ookla-speedtest-bin).
 */
Singleton {
    id: root

    // idle | download | upload | done | error
    property string phase: "idle"
    property string downloadText: ""
    property string uploadText: ""
    property string error: ""
    property double downloadBytesPerSec: 0
    property double uploadBytesPerSec: 0
    property double lastRun: 0
    property bool stateLoaded: false

    readonly property bool running: root.phase === "download" || root.phase === "upload"
    readonly property real downloadCapacityKBps: root.downloadBytesPerSec > 0
        ? root.downloadBytesPerSec / 1024
        : 0
    readonly property real uploadCapacityKBps: root.uploadBytesPerSec > 0
        ? root.uploadBytesPerSec / 1024
        : 0

    // A full Ookla test transfers much more data than the old curl probes.
    // Opening the Network panel auto-runs at most once per hour (manual play
    // always runs); the background baseline refresh runs less often.
    readonly property int panelOpenIntervalMs: 60 * 60 * 1000
    readonly property int autoIntervalMs: 6 * 60 * 60 * 1000

    function persistState() {
        if (!root.stateLoaded)
            return;
        speedtestStateFile.setText(JSON.stringify({
            lastRun: root.lastRun,
            downloadBytesPerSec: root.downloadBytesPerSec,
            uploadBytesPerSec: root.uploadBytesPerSec,
            downloadText: root.downloadText,
            uploadText: root.uploadText
        }, null, 2));
    }

    function loadState(text) {
        try {
            const data = JSON.parse(text);
            root.lastRun = Number(data.lastRun ?? 0) || 0;
            root.downloadBytesPerSec = Number(data.downloadBytesPerSec ?? 0) || 0;
            root.uploadBytesPerSec = Number(data.uploadBytesPerSec ?? 0) || 0;
            root.downloadText = typeof data.downloadText === "string" ? data.downloadText : "";
            root.uploadText = typeof data.uploadText === "string" ? data.uploadText : "";
            if (root.downloadBytesPerSec > 0 && root.uploadBytesPerSec > 0
                && root.downloadText.length > 0 && root.uploadText.length > 0) {
                root.phase = "done";
            }
        } catch (e) {
            root.lastRun = 0;
        }
        root.stateLoaded = true;
    }

    function isRunDue(intervalMs) {
        if (!root.stateLoaded)
            return false;
        if (root.lastRun <= 0)
            return true;
        return Date.now() - root.lastRun >= intervalMs;
    }

    function runIfDue(intervalMs) {
        if (root.running || !root.isRunDue(intervalMs))
            return;
        root.run();
    }

    function run() {
        if (root.running)
            return;
        root.lastRun = Date.now();
        root.persistState();
        root.phase = "download";
        root.downloadText = "";
        root.uploadText = "";
        root.error = "";
        speedtestProcess.running = false;
        speedtestProcess.running = true;
    }

    function maybeAutoRun() {
        if (root.running || !root.stateLoaded)
            return;
        root.runIfDue(root.autoIntervalMs);
    }

    Process {
        id: speedtestProcess
        running: false
        environment: ({ LANG: "C", LC_ALL: "C" })
        command: ["bash", "-c", "exec speedtest --accept-license --accept-gdpr --format=json --progress=no 2>/dev/null"]
        stdout: StdioCollector { id: speedtestStdout }
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 127) {
                root.phase = "error";
                root.error = qsTr("Speedtest CLI not installed (package ookla-speedtest-bin).");
                return;
            }
            if (exitCode !== 0) {
                root.phase = "error";
                root.error = qsTr("Speedtest failed. Check your connection.");
                return;
            }
            let result = null;
            const lines = String(speedtestStdout.text ?? "").trim().split("\n");
            for (let i = lines.length - 1; i >= 0; i--) {
                try {
                    const parsed = JSON.parse(lines[i]);
                    if (parsed && parsed.type === "result") {
                        result = parsed;
                        break;
                    }
                } catch (e) {}
            }
            if (!result) {
                root.phase = "error";
                root.error = qsTr("Speedtest returned an invalid result.");
                return;
            }
            const downloadBps = Number(result.download?.bandwidth ?? 0);
            const uploadBps = Number(result.upload?.bandwidth ?? 0);
            if (!isFinite(downloadBps) || downloadBps <= 0 || !isFinite(uploadBps) || uploadBps <= 0) {
                root.phase = "error";
                root.error = qsTr("Speedtest returned invalid speeds.");
                return;
            }
            root.downloadBytesPerSec = downloadBps;
            root.uploadBytesPerSec = uploadBps;
            root.downloadText = `${(downloadBps * 8 / 1000000).toFixed(1)} Mbps`;
            root.uploadText = `${(uploadBps * 8 / 1000000).toFixed(1)} Mbps`;
            root.phase = "done";
            root.persistState();
        }
    }

    FileView {
        id: speedtestStateFile
        path: Directories.speedtestPath
        onLoaded: root.loadState(speedtestStateFile.text())
        onLoadFailed: (error) => {
            root.stateLoaded = true;
        }
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: root.maybeAutoRun()
    }
}
