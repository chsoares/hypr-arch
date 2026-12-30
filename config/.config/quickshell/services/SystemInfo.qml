pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Provides some system info: distro, username.
 */
Singleton {
    id: root
    property string distroName: "Arch"
    property string distroId: "arch"
    property string distroIcon: "arch-symbolic"
    property string username: "user"
    property string hostname: "arch"
    property string architecture: ""
    property string kernelVersion: ""
    property string terminalVersion: ""
    property string shellVersion: ""
    property string cpuInfo: ""
    property string homeUrl: ""
    property string documentationUrl: ""
    property string supportUrl: ""
    property string bugReportUrl: ""
    property string privacyPolicyUrl: ""
    property string logo: ""

    Timer {
        triggeredOnStart: true
        interval: 1
        running: true
        repeat: false
        onTriggered: {
            getUsername.running = true
            getHostname.running = true
            getArchitecture.running = true
            getKernel.running = true
            getTerminal.running = true
            getShell.running = true
            getCpu.running = true
            fileOsRelease.reload()
            const textOsRelease = fileOsRelease.text()

            // Extract the friendly name (PRETTY_NAME field, fallback to NAME)
            const prettyNameMatch = textOsRelease.match(/^PRETTY_NAME="(.+?)"/m)
            const nameMatch = textOsRelease.match(/^NAME="(.+?)"/m)
            distroName = prettyNameMatch ? prettyNameMatch[1] : (nameMatch ? nameMatch[1].replace(/Linux/i, "").trim() : "Unknown")

            // Extract the ID (LOGO field, fallback to "unknown")
            const logoMatch = textOsRelease.match(/^LOGO=(.+)$/m)
            distroId = logoMatch ? logoMatch[1].replace(/"/g, "") : "unknown"

            // Extract additional URLs and logo
            const homeUrlMatch = textOsRelease.match(/^HOME_URL="(.+?)"/m)
            homeUrl = homeUrlMatch ? homeUrlMatch[1] : ""
            const documentationUrlMatch = textOsRelease.match(/^DOCUMENTATION_URL="(.+?)"/m)
            documentationUrl = documentationUrlMatch ? documentationUrlMatch[1] : ""
            const supportUrlMatch = textOsRelease.match(/^SUPPORT_URL="(.+?)"/m)
            supportUrl = supportUrlMatch ? supportUrlMatch[1] : ""
            const bugReportUrlMatch = textOsRelease.match(/^BUG_REPORT_URL="(.+?)"/m)
            bugReportUrl = bugReportUrlMatch ? bugReportUrlMatch[1] : ""
            const privacyPolicyUrlMatch = textOsRelease.match(/^PRIVACY_POLICY_URL="(.+?)"/m)
            privacyPolicyUrl = privacyPolicyUrlMatch ? privacyPolicyUrlMatch[1] : ""
            const logoFieldMatch = textOsRelease.match(/^LOGO="?(.+?)"?$/m)
            logo = logoFieldMatch ? logoFieldMatch[1] : ""

            // Update the distroIcon property based on distroId
            switch (distroId) {
                case "arch": distroIcon = "arch-symbolic"; break;
                case "endeavouros": distroIcon = "endeavouros-symbolic"; break;
                case "cachyos": distroIcon = "cachyos-symbolic"; break;
                case "nixos": distroIcon = "nixos-symbolic"; break;
                case "fedora": distroIcon = "fedora-symbolic"; break;
                case "linuxmint":
                case "ubuntu":
                case "zorin":
                case "popos": distroIcon = "ubuntu-symbolic"; break;
                case "debian":
                case "raspbian":
                case "kali": distroIcon = "debian-symbolic"; break;
                default: distroIcon = "arch-symbolic"; break;
            }
        }
    }

    Process {
        id: getUsername
        command: ["whoami"]
        stdout: SplitParser {
            onRead: data => {
                root.username = data.trim()
            }
        }
    }

    Process {
        id: getHostname
        command: ["hostname"]
        stdout: SplitParser {
            onRead: data => {
                root.hostname = data.trim()
            }
        }
    }

    Process {
        id: getArchitecture
        command: ["uname", "-m"]
        stdout: SplitParser {
            onRead: data => root.architecture = data.trim()
        }
    }

    Process {
        id: getKernel
        command: ["uname", "-sr"]
        stdout: SplitParser {
            onRead: data => root.kernelVersion = data.trim()
        }
    }

    Process {
        id: getTerminal
        command: ["bash", "-c", `
term_bin=$(jq -r '.apps.terminal // "kitty"' "\${XDG_CONFIG_HOME:-$HOME/.config}/illogical-impulse/config.json" 2>/dev/null | awk '{print $1}')
term_bin=\${term_bin:-kitty}
if command -v "$term_bin" >/dev/null 2>&1; then
  term_ver=$("$term_bin" --version 2>/dev/null | head -1 | grep -oE '[0-9]+[.][0-9]+([.][0-9]+)*' | head -1)
  echo "$(basename "$term_bin") $term_ver"
else
  echo "$(basename "$term_bin")"
fi
`]
        stdout: SplitParser {
            onRead: data => root.terminalVersion = data.trim()
        }
    }

    Process {
        id: getShell
        command: ["bash", "-c", `
kitty_conf="\${XDG_CONFIG_HOME:-$HOME/.config}/kitty/kitty.conf"
shell_bin=$(awk '$1 == "shell" { print $2; exit }' "$kitty_conf" 2>/dev/null)
if [ -z "$shell_bin" ]; then
  shell_bin="$(getent passwd "$(id -un)" | cut -d: -f7)"
fi
if command -v "$shell_bin" >/dev/null 2>&1; then
  shell_ver=$("$shell_bin" --version 2>/dev/null | head -1 | grep -oE '[0-9]+[.][0-9]+([.][0-9]+)*' | head -1)
  echo "$(basename "$shell_bin") $shell_ver"
else
  echo "$(basename "$shell_bin")"
fi
`]
        stdout: SplitParser {
            onRead: data => root.shellVersion = data.trim()
        }
    }

    Process {
        id: getCpu
        command: ["bash", "-c", `
model=$(awk -F': ' '/^model name/{print $2; exit}' /proc/cpuinfo | sed -E 's/[[:space:]]+CPU[[:space:]]+@.*$//')
cores=$(nproc)
freq_khz=$(cat /sys/devices/system/cpu/cpu0/cpufreq/cpuinfo_max_freq 2>/dev/null || cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_max_freq 2>/dev/null || echo 0)
if [ "$freq_khz" -gt 0 ] 2>/dev/null; then
  freq=$(awk -v k="$freq_khz" 'BEGIN { printf "%.2f", k / 1000000 }')
  echo "$model ($cores) @ $freq GHz"
else
  echo "$model ($cores)"
fi
`]
        stdout: SplitParser {
            onRead: data => root.cpuInfo = data.trim()
        }
    }

    FileView {
        id: fileOsRelease
        path: "/etc/os-release"
    }
}