import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland
import Quickshell.Widgets

PanelWindow {
	id: root

	readonly property int toastWidth: 268
	readonly property int toastHeight: 58
	readonly property int toastSpacing: 6
	readonly property int toastStride: toastHeight + toastSpacing
	readonly property int maxVisible: 4
	readonly property int edgePadding: 18
	readonly property int shadowPadTop: 10
	readonly property int offscreenOffset: toastHeight + edgePadding
	readonly property int enterExitDuration: 350
	readonly property int swipeExitDuration: 220
	readonly property var easeOutCurve: [0.23, 1, 0.32, 1, 1, 1]

	property int nextUid: 1
	property var notifMap: ({})
	readonly property int activeCount: NotificationService.popupNotifications.length
	readonly property int stackHeight: activeCount > 0
		? activeCount * toastHeight + (activeCount - 1) * toastSpacing
		: 0

	visible: toastModel.count > 0
	anchors {
		bottom: true
		right: true
	}

	implicitWidth: toastWidth + edgePadding * 2
	implicitHeight: maxVisible * toastHeight + (maxVisible - 1) * toastSpacing + shadowPadTop + edgePadding
	color: "transparent"
	exclusionMode: ExclusionMode.Ignore
	mask: Region {
		x: root.edgePadding
		y: root.implicitHeight - root.edgePadding - root.stackHeight
		width: root.toastWidth
		height: root.stackHeight
	}

	WlrLayershell.namespace: "quickshell-notifications"
	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

	function sync(): void {
		const active = NotificationService.popupNotifications;
		const seen = new Set();

		for (let i = 0; i < toastModel.count; i++) {
			const entry = toastModel.get(i);
			const notif = notifMap[entry.uid];
			const idx = notif ? active.indexOf(notif) : -1;
			if (idx >= 0) {
				seen.add(notif);
				toastModel.setProperty(i, "activeIndex", idx);
				if (entry.exiting)
					toastModel.setProperty(i, "exiting", false);
			} else if (!entry.exiting) {
				toastModel.setProperty(i, "exiting", true);
			}
		}

		for (let idx = 0; idx < active.length; idx++) {
			const notif = active[idx];
			if (seen.has(notif))
				continue;
			const uid = nextUid++;
			notifMap[uid] = notif;
			toastModel.append({ uid: uid, activeIndex: idx, exiting: false });
		}
	}

	function removeByUid(uid: int): void {
		for (let i = 0; i < toastModel.count; i++) {
			if (toastModel.get(i).uid === uid) {
				toastModel.remove(i);
				break;
			}
		}
		delete notifMap[uid];
	}

	Connections {
		target: NotificationService
		function onPopupNotificationsChanged(): void { root.sync(); }
	}

	Component.onCompleted: sync()

	ListModel { id: toastModel }

	Repeater {
		model: toastModel

		Item {
			id: slot
			required property int uid
			required property int activeIndex
			required property bool exiting

			readonly property var notif: root.notifMap[uid]
			property bool mounted: false
			property int exitDir: 0

			x: root.edgePadding
			y: root.implicitHeight - root.edgePadding - root.toastHeight - activeIndex * root.toastStride
			z: root.maxVisible - activeIndex
			width: root.toastWidth
			height: root.toastHeight

			Component.onCompleted: Qt.callLater(() => { slot.mounted = true; })
			onExitingChanged: {
				if (!exiting) {
					exitDir = 0;
					toast.x = 0;
				}
			}

			Behavior on y {
				enabled: slot.mounted
				NumberAnimation {
					duration: root.enterExitDuration
					easing.type: Easing.BezierSpline
					easing.bezierCurve: root.easeOutCurve
				}
			}

			Timer {
				interval: slot.exitDir !== 0 ? root.swipeExitDuration : root.enterExitDuration
				running: slot.exiting
				onTriggered: root.removeByUid(slot.uid)
			}

			PopupShadow {
				target: toast
				opacity: toast.opacity
			}

			Rectangle {
				id: toast
				width: slot.width
				height: slot.height
				y: !slot.mounted || (slot.exiting && slot.exitDir === 0) ? root.offscreenOffset : 0
				opacity: {
					if (!slot.mounted || slot.exiting)
						return 0;
					if (pointer.drag.active)
						return Math.max(0.25, 1 - Math.abs(x) / (width * 1.1));
					return 1;
				}
				color: Theme.surface
				radius: Theme.radius
				border.width: 1
				border.color: Theme.border
				clip: true

				Behavior on y {
					NumberAnimation {
						duration: root.enterExitDuration
						easing.type: Easing.BezierSpline
						easing.bezierCurve: root.easeOutCurve
					}
				}

				Behavior on x {
					enabled: !pointer.drag.active
					NumberAnimation {
						duration: slot.exiting ? root.swipeExitDuration : 250
						easing.type: Easing.BezierSpline
						easing.bezierCurve: root.easeOutCurve
					}
				}

				Behavior on opacity {
					enabled: !pointer.drag.active
					NumberAnimation {
						duration: slot.exiting && slot.exitDir !== 0 ? root.swipeExitDuration : root.enterExitDuration
						easing.type: Easing.BezierSpline
						easing.bezierCurve: root.easeOutCurve
					}
				}

				RowLayout {
					anchors.fill: parent
					anchors.leftMargin: 12
					anchors.rightMargin: 12
					spacing: 10

					Rectangle {
						Layout.preferredWidth: 34
						Layout.preferredHeight: 34
						radius: 7
						color: Theme.surfaceRaised
						clip: true

						IconImage {
							anchors.centerIn: parent
							implicitSize: 22
							source: slot.notif && slot.notif.appIcon
								? Quickshell.iconPath(slot.notif.appIcon, Quickshell.iconPath("dialog-information-symbolic", ""))
								: Quickshell.iconPath("dialog-information-symbolic", "")
							mipmap: false
						}

						Image {
							anchors.fill: parent
							visible: source !== "" && status !== Image.Error
							source: slot.notif ? slot.notif.image : ""
							fillMode: Image.PreserveAspectCrop
							sourceSize: Qt.size(68, 68)
							asynchronous: true
							smooth: true
							mipmap: false
						}
					}

					ColumnLayout {
						Layout.fillWidth: true
						spacing: 2

						Text {
							Layout.fillWidth: true
							text: slot.notif ? (slot.notif.summary || "notification") : ""
							textFormat: Text.PlainText
							color: Theme.text
							font.family: Theme.fontFamily
							font.pixelSize: 13
							font.styleName: "Medium"
							elide: Text.ElideRight
						}

						Text {
							Layout.fillWidth: true
							visible: text !== ""
							text: slot.notif ? slot.notif.body : ""
							textFormat: Text.PlainText
							color: Theme.muted
							font.family: Theme.fontFamily
							font.pixelSize: 12
							maximumLineCount: 1
							elide: Text.ElideRight
						}
					}
				}

				MouseArea {
					id: pointer
					property bool dragged: false
					property double dragStartTime: 0
					anchors.fill: parent
					enabled: !slot.exiting
					cursorShape: Qt.PointingHandCursor
					drag.target: toast
					drag.axis: Drag.XAxis
					drag.threshold: 10
					drag.minimumX: -toast.width
					drag.maximumX: toast.width
					onPressed: {
						dragged = false;
						dragStartTime = Date.now();
					}
					onPositionChanged: if (drag.active) dragged = true
					onClicked: {
						if (!dragged && slot.notif)
							NotificationService.activate(slot.notif);
					}
					onReleased: {
						const distance = Math.abs(toast.x);
						const elapsed = Math.max(1, Date.now() - dragStartTime);
						const velocity = distance / elapsed;
						if (dragged && (distance >= 80 || (distance >= 24 && velocity > 0.35))) {
							const dir = toast.x < 0 ? -1 : 1;
							slot.exitDir = dir;
							toast.x = dir * slot.width;
							if (slot.notif)
								NotificationService.dismiss(slot.notif);
						} else {
							toast.x = 0;
						}
					}
					onCanceled: toast.x = 0
				}
			}
		}
	}
}
