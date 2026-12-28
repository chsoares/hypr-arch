import "root:/modules/common"
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
pragma Singleton
pragma ComponentBehavior: Bound

/**
 * A nice wrapper for default Pipewire audio sink and source.
 */
Singleton {
    id: root

    property bool ready: Pipewire.defaultAudioSink?.ready ?? false
    property PwNode sink: Pipewire.defaultAudioSink
    property PwNode source: Pipewire.defaultAudioSource

    readonly property bool sinkMuted: sink?.audio?.muted ?? false
    readonly property bool sinkHasAudio: !!(sink?.audio)
    readonly property bool sourceUntyped: !!source && !(source?.audio)
    readonly property bool sourceHasAudio: !!(source?.audio) || sourceUntyped
    readonly property bool sourceMuted: source?.audio ? source.audio.muted : sourceFallbackMuted
    readonly property real sourceVolume: source?.audio ? source.audio.volume : sourceFallbackVolume
    property bool sourceFallbackMuted: false
    property real sourceFallbackVolume: 0
    readonly property bool anyAudible: (sinkHasAudio && !sinkMuted) || (sourceHasAudio && !sourceMuted)

    property bool hasSavedMuteState: false
    property bool savedOutputMuted: false
    property bool savedInputMuted: false

    signal sinkProtectionTriggered(string reason);

    function setSinkMuted(muted: bool) {
        if (sink?.audio)
            sink.audio.muted = muted;
    }

    function toggleOutputMute() {
        hasSavedMuteState = false;
        setSinkMuted(!sinkMuted);
    }

    function toggleInputMute() {
        hasSavedMuteState = false;
        setSourceMuted(!sourceMuted);
    }

    function toggleAllMuted() {
        if (anyAudible) {
            savedOutputMuted = sinkMuted;
            savedInputMuted = sourceMuted;
            hasSavedMuteState = true;
            setSinkMuted(true);
            setSourceMuted(true);
            return;
        }
        if (hasSavedMuteState) {
            const outputWasMuted = savedOutputMuted;
            const inputWasMuted = savedInputMuted;
            hasSavedMuteState = false;
            setSinkMuted(outputWasMuted);
            setSourceMuted(inputWasMuted);
            return;
        }
        setSinkMuted(false);
        setSourceMuted(false);
    }

    function setSourceMuted(muted: bool) {
        if (source?.audio) {
            source.audio.muted = muted;
            return;
        }
        if (!sourceUntyped)
            return;
        sourceFallbackMuted = muted;
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_SOURCE@", muted ? "1" : "0"]);
    }

    function setSourceVolume(volume: real) {
        const v = Math.max(0, Math.min(1, volume));
        if (source?.audio) {
            source.audio.volume = v;
            return;
        }
        if (!sourceUntyped)
            return;
        sourceFallbackVolume = v;
        Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_SOURCE@", String(v)]);
    }

    function toggleSourceMute() {
        setSourceMuted(!sourceMuted);
    }

    function refreshSourceFallback() {
        if (!sourceUntyped)
            return;
        sourceRead.running = false;
        sourceRead.running = true;
    }

    onSourceUntypedChanged: {
        if (sourceUntyped)
            refreshSourceFallback();
    }

    Process {
        id: sourceRead
        command: ["wpctl", "get-volume", "@DEFAULT_SOURCE@"]
        stdout: StdioCollector { id: sourceReadStdout }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0 || !root.sourceUntyped)
                return;
            const text = sourceReadStdout.text;
            const match = text.match(/Volume:\s*([0-9.]+)/);
            if (match)
                root.sourceFallbackVolume = Math.max(0, Math.min(1, parseFloat(match[1])));
            root.sourceFallbackMuted = text.includes("[MUTED]");
        }
    }

    Timer {
        interval: 1500
        running: root.sourceUntyped
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refreshSourceFallback()
    }

    PwObjectTracker {
        objects: [sink, source]
    }

    Connections { // Protection against sudden volume changes
        target: sink?.audio ?? null
        property bool lastReady: false
        property real lastVolume: 0
        function onVolumeChanged() {
            if (!Config.options.audio.protection.enable) return;
            if (!lastReady) {
                lastVolume = sink.audio.volume;
                lastReady = true;
                return;
            }
            const newVolume = sink.audio.volume;
            const maxAllowedIncrease = Config.options.audio.protection.maxAllowedIncrease / 100; 
            const maxAllowed = Config.options.audio.protection.maxAllowed / 100;

            if (newVolume - lastVolume > maxAllowedIncrease) {
                sink.audio.volume = lastVolume;
                root.sinkProtectionTriggered("Illegal increment");
            } else if (newVolume > maxAllowed) {
                root.sinkProtectionTriggered("Exceeded max allowed");
                sink.audio.volume = Math.min(lastVolume, maxAllowed);
            }
            if (sink.ready && (isNaN(sink.audio.volume) || sink.audio.volume === undefined || sink.audio.volume === null)) {
                sink.audio.volume = 0;
            }
            lastVolume = sink.audio.volume;
        }
        
    }

}
