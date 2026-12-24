//@ pragma DropExpensiveFonts
//@ pragma IconTheme Papirus-Dark

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

ShellRoot {
	id: root

	property var launcherApplications: []
	property var launcherUsage: ({})
	property bool launcherReloadPending: false
	property bool screenshotActive: false
	property string screenshotMode: "region"
	property string pendingScreenshotMode: ""

	Process {
		id: launcherApplicationsReader
		command: [`${Quickshell.shellDir}/scripts/launcher-apps`]
		running: true
		onExited: {
			if (root.launcherReloadPending) {
				root.launcherReloadPending = false;
				launcherReloadDebounce.restart();
			}
		}
		stdout: StdioCollector {
			onStreamFinished: {
				try {
					root.launcherApplications = JSON.parse(text || "[]");
				} catch (error) {
					console.warn("could not read applications", error);
				}
			}
		}
	}

	Process {
		command: [`${Quickshell.shellDir}/scripts/launcher-apps`, "--watch"]
		running: true
		stdout: SplitParser {
			onRead: launcherReloadDebounce.restart()
		}
	}

	Timer {
		id: launcherReloadDebounce
		interval: 150
		onTriggered: {
			if (launcherApplicationsReader.running)
				root.launcherReloadPending = true;
			else
				launcherApplicationsReader.running = true;
		}
	}

	Process {
		command: ["sh", "-c", "r=${XDG_RUNTIME_DIR:-/tmp}; [ -f \"$r/rec.pid\" ] && pid=$(cat \"$r/rec.pid\") && [ \"$(cat /proc/$pid/comm 2>/dev/null)\" = \"wl-screenrec\" ] && cat \"$r/rec.start\""]
		running: true
		stdout: StdioCollector {
			onStreamFinished: {
				const start = Number(text.trim());
				if (start > 0) {
					ShellState.recordingStart = start;
					ShellState.recording = true;
				}
			}
		}
	}

	Process {
		id: launcherUsageReader
		command: [`${Quickshell.shellDir}/scripts/launcher-usage`, "read"]
		running: true
		stdout: StdioCollector {
			onStreamFinished: {
				try {
					root.launcherUsage = JSON.parse(text || "{}");
				} catch (error) {
					console.warn("could not read launcher usage", error);
				}
			}
		}
	}

	Wallpaper {
		source: ""
		barWidth: 38
		cornerRadius: Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") !== "" ? 9 : 0
	}

	Bar {}
	OverlayScrim {}

	Loader {
		active: root.screenshotActive
		sourceComponent: Screenshot {
			initialMode: root.screenshotMode
			onClosed: root.screenshotActive = false
		}
	}

	Idle {}
	PolkitPrompt {}

	NotificationToasts {}

	Loader {
		active: ShellState.activePanel === "launcher"
		sourceComponent: Launcher {
			applications: root.launcherApplications
			usage: root.launcherUsage
			onUsageBumped: updatedUsage => root.launcherUsage = updatedUsage
		}
		onLoaded: {
			launcherReloadDebounce.restart();
			item.open();
		}
	}

	Loader {
		active: ShellState.activePanel === "bluetooth"
		sourceComponent: BluetoothPanel {}
		onLoaded: item.open()
	}

	ClipboardPanel {}

	Loader {
		active: ShellState.activePanel === "power"
		sourceComponent: PowerPanel {}
		onLoaded: item.open()
	}

	Loader {
		active: ShellState.activePanel === "emoji"
		sourceComponent: EmojiPanel {}
		onLoaded: item.open()
	}

	Loader {
		active: ShellState.activePanel === "network"
		sourceComponent: NetworkPanel {}
		onLoaded: item.open()
	}

	Loader {
		active: ShellState.activePanel === "audio"
		sourceComponent: AudioPanel {}
		onLoaded: item.open()
	}

	Loader {
		active: ShellState.activePanel === "notifications"
		sourceComponent: NotificationCenter {}
		onLoaded: item.open()
	}

	Loader {
		active: Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") !== ""
		sourceComponent: Component {
			Scope {
				GlobalShortcut {
					appid: "quickshell"
					name: "launcher"
					description: "open the application launcher"
					onPressed: ShellState.toggle("launcher")
				}

				GlobalShortcut {
					appid: "quickshell"
					name: "clipboard"
					description: "open clipboard history"
					onPressed: ShellState.toggle("clipboard")
				}

				GlobalShortcut {
					appid: "quickshell"
					name: "power"
					description: "open power menu"
					onPressed: ShellState.toggle("power")
				}

				GlobalShortcut {
					appid: "quickshell"
					name: "emoji"
					description: "open emoji picker"
					onPressed: ShellState.toggle("emoji")
				}

				GlobalShortcut {
					appid: "quickshell"
					name: "screenshot"
					description: "capture and annotate a region"
					onPressed: root.openScreenshot("region")
				}

				GlobalShortcut {
					appid: "quickshell"
					name: "screenshot-window"
					description: "capture and annotate the active window"
					onPressed: root.openScreenshot("window")
				}

				GlobalShortcut {
					appid: "quickshell"
					name: "screenshot-fullscreen"
					description: "capture and annotate the focused monitor"
					onPressed: root.openScreenshot("fullscreen")
				}
			}
		}
	}

	Process {
		id: screenshotPreCapture
		onExited: {
			if (root.pendingScreenshotMode === "")
				return;
			root.screenshotMode = root.pendingScreenshotMode;
			root.pendingScreenshotMode = "";
			root.screenshotActive = true;
		}
	}

	function openScreenshot(mode: string): void {
		if (root.screenshotActive) {
			root.screenshotActive = false;
			return;
		}
		if (screenshotPreCapture.running)
			return;
		ShellState.close();
		root.pendingScreenshotMode = mode;
		const names = Quickshell.screens.map(screen => screen.name);
		screenshotPreCapture.command = [
			"sh",
			"-c",
			"dir=$1; shift; for out in \"$@\"; do grim -o \"$out\" -t ppm \"$dir/quickshell-screenshot-$out.ppm\" & done; wait",
			"_",
			ShellState.runtimeDir,
			...names
		];
		screenshotPreCapture.running = true;
	}

	IpcHandler {
		target: "shell"

		function toggleLauncher(): void {
			ShellState.toggle("launcher");
		}

		function toggleClipboard(): void {
			ShellState.toggle("clipboard");
		}

		function togglePower(): void {
			ShellState.toggle("power");
		}

		function toggleEmoji(): void {
			ShellState.toggle("emoji");
		}

		function toggleNetwork(): void {
			ShellState.toggle("network");
		}

		function toggleAudio(): void {
			ShellState.toggle("audio");
		}

		function toggleNotifications(): void {
			ShellState.toggle("notifications");
		}

		function close(): void {
			ShellState.close();
		}

		function screenshot(): void {
			root.openScreenshot("region");
		}

		function editScreenshot(mode: string): void {
			if (["region", "window", "fullscreen"].includes(mode))
				root.openScreenshot(mode);
		}

		function setRecording(active: bool, startEpoch: real): void {
			ShellState.recording = active;
			ShellState.recordingStart = active ? startEpoch : 0;
		}

		function setTheme(mode: string): void {
			Theme.setMode(mode);
		}

		function refreshTheme(): void {
			Theme.refresh();
		}
	}
}
