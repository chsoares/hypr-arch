#!/usr/bin/env bash
set -euo pipefail

action="$1"
index="$2"
current=$(hyprctl activeworkspace -j | jq -r .id)
target=$(( ((current - 1) / 10) * 10 + index ))

case "$action" in
    workspace)
        hyprctl dispatch "hl.dsp.focus({ workspace = \"$target\" })"
        ;;
    movetoworkspacesilent)
        hyprctl dispatch "hl.dsp.window.move({ workspace = \"$target\", follow = false })"
        ;;
    movetoworkspace)
        hyprctl dispatch "hl.dsp.window.move({ workspace = \"$target\", follow = true })"
        ;;
    *)
        echo "Unsupported workspace action: $action" >&2
        exit 1
        ;;
esac
