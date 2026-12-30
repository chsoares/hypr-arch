pragma Singleton
pragma ComponentBehavior: Bound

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
    readonly property double startedAt: Date.now()

    readonly property bool running: root.phase === "download" || root.phase === "upload"
    readonly property real downloadCapacityKBps: root.downloadBytesPerSec > 0
        ? root.downloadBytesPerSec / 1024
        : 0
    readonly property real uploadCapacityKBps: root.uploadBytesPerSec > 0
        ? root.uploadBytesPerSec / 1024
        : 0

    // A full Ookla test transfers much more data than the old curl probes,
    // so keep the automatic resources baseline refresh infrequent. Opening
    // the Network panel or pressing the play button still runs it on demand.
    readonly property int autoIntervalMs: 6 * 60 * 60 * 1000

    function run() {
        if (root.running)
            return;
        root.phase = "download";
        root.downloadText = "";
        root.uploadText = "";
        root.error = "";
        root.lastRun = Date.now();
        speedtestProcess.running = false;
        speedtestProcess.running = true;
    }

    function maybeAutoRun() {
        if (root.running)
            return;
        const now = Date.now();
        if (root.lastRun === 0) {
            if (now - root.startedAt >= 30000)
                root.run();
        } else if (now - root.lastRun >= root.autoIntervalMs) {
            root.run();
        }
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
        }
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: root.maybeAutoRun()
    }
}
