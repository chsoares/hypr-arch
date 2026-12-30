pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Download/upload speed test shared by the Network panel and the periodic
 * resources baseline used by the bar.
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

    readonly property int autoIntervalMs: 30 * 60 * 1000

    function run() {
        if (root.running)
            return;
        root.phase = "download";
        root.downloadText = "";
        root.uploadText = "";
        root.error = "";
        root.lastRun = Date.now();
        downloadProcess.running = false;
        downloadProcess.running = true;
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
        id: downloadProcess
        running: false
        environment: ({ LANG: "C", LC_ALL: "C" })
        command: ["bash", "-c", `
for url in "https://cachefly.cachefly.net/10mb.test" "https://proof.ovh.net/files/10Mb.dat" "https://speed.cloudflare.com/__down?bytes=10000000"; do
  out=$(curl -sSL --connect-timeout 5 --max-time 20 -o /dev/null -w '%{http_code} %{size_download} %{speed_download}' "$url" 2>/dev/null) || continue
  set -- $out
  if [ "$1" = "200" ] && [ "$2" -ge 5000000 ] 2>/dev/null && [ "$3" != "0" ] 2>/dev/null; then
    echo "$3"
    exit 0
  fi
done
exit 1
`]
        stdout: StdioCollector { id: downloadStdout }
        onExited: (exitCode, exitStatus) => {
            const bytesPerSecond = Number(String(downloadStdout.text ?? "").trim());
            if (exitCode !== 0 || !isFinite(bytesPerSecond) || bytesPerSecond <= 0) {
                root.phase = "error";
                root.error = qsTr("Download test failed. Check your connection.");
                return;
            }
            root.downloadBytesPerSec = bytesPerSecond;
            root.downloadText = `${(bytesPerSecond * 8 / 1000000).toFixed(1)} Mbps`;
            root.phase = "upload";
            uploadProcess.running = false;
            uploadProcess.running = true;
        }
    }

    Process {
        id: uploadProcess
        running: false
        environment: ({ LANG: "C", LC_ALL: "C" })
        command: ["bash", "-c", "head -c 5000000 /dev/zero | curl -sS --connect-timeout 5 --max-time 20 -o /dev/null -X POST --data-binary @- -w '%{http_code} %{speed_upload}' 'https://speed.cloudflare.com/__up'"]
        stdout: StdioCollector { id: uploadStdout }
        onExited: (exitCode, exitStatus) => {
            const fields = String(uploadStdout.text ?? "").trim().split(/\s+/);
            const statusCode = fields[0];
            const bytesPerSecond = Number(fields[1]);
            if (exitCode !== 0 || statusCode !== "200" || !isFinite(bytesPerSecond) || bytesPerSecond <= 0) {
                root.phase = "error";
                root.error = qsTr("Upload test failed. Check your connection.");
                return;
            }
            root.uploadBytesPerSec = bytesPerSecond;
            root.uploadText = `${(bytesPerSecond * 8 / 1000000).toFixed(1)} Mbps`;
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
