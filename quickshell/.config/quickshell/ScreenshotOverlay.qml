import QtQuick
import "screenshot/Geometry.js" as Geometry

Item {
	id: overlay

	required property var screenData
	required property string basePath
	property var selection: null
	property string phase: "selecting"
	property var annotations: []
	property var draft: null
	property int annotationRevision: 0
	property int selectedIndex: -1
	property point moveOffset: Qt.point(0, 0)
	property bool textEditing: false
	property real cornerRadius: 0

	readonly property real screenX: screenData.x
	readonly property real screenY: screenData.y
	readonly property bool hasContent: frozen.status === Image.Ready
	readonly property real pixelScaleX: hasContent && width > 0
		? frozen.implicitWidth / width : screenData.devicePixelRatio
	readonly property real pixelScaleY: hasContent && height > 0
		? frozen.implicitHeight / height : screenData.devicePixelRatio
	readonly property color dimColor: "#4d000000"
	readonly property var localSelection: {
		if (!selection)
			return null;
		const left = Math.max(selection.x, screenX);
		const top = Math.max(selection.y, screenY);
		const right = Math.min(selection.x + selection.w, screenX + width);
		const bottom = Math.min(selection.y + selection.h, screenY + height);
		if (right <= left || bottom <= top)
			return null;
		return { x: left - screenX, y: top - screenY, w: right - left, h: bottom - top };
	}
	readonly property var selectedBounds: {
		annotationRevision;
		if (selectedIndex < 0 || selectedIndex >= annotations.length)
			return null;
		const box = Geometry.bounds(annotations[selectedIndex]);
		return {
			x: box.x - screenX + moveOffset.x - 5,
			y: box.y - screenY + moveOffset.y - 5,
			w: box.w + 10,
			h: box.h + 10
		};
	}

	signal pressedAt(real x, real y)
	signal movedTo(real x, real y)
	signal released()
	signal confirmRequested()
	signal wheelChanged(int direction)
	signal resizeStarted(string edge)
	signal resizeMoved(real x, real y)
	signal resizeFinished()
	signal textChanged(string value)
	signal textAccepted()
	signal captureFailed()

	Item {
		id: scene
		anchors.fill: parent
		opacity: overlay.hasContent ? 1 : 0

		Image {
			id: frozen
			anchors.fill: parent
			source: overlay.basePath ? `file://${overlay.basePath}` : ""
			cache: false
			asynchronous: false
			smooth: true
			onStatusChanged: {
				if (status === Image.Error)
					overlay.captureFailed();
			}
		}

		ScreenshotCanvas {
			id: annotationCanvas
			anchors.fill: parent
			screenX: overlay.screenX
			screenY: overlay.screenY
			annotations: overlay.annotations
			draft: overlay.draft
			revision: overlay.annotationRevision
			selectedIndex: overlay.selectedIndex
			moveOffset: overlay.moveOffset
		}
	}

	Rectangle {
		anchors.fill: parent
		visible: overlay.hasContent && overlay.localSelection === null
		color: overlay.dimColor
	}

	Item {
		anchors.fill: parent
		visible: overlay.hasContent && overlay.localSelection !== null

		Rectangle {
			x: 0
			y: 0
			width: parent.width
			height: overlay.localSelection ? overlay.localSelection.y : 0
			color: overlay.dimColor
		}
		Rectangle {
			x: 0
			y: overlay.localSelection ? overlay.localSelection.y + overlay.localSelection.h : 0
			width: parent.width
			height: overlay.localSelection
				? parent.height - overlay.localSelection.y - overlay.localSelection.h : 0
			color: overlay.dimColor
		}
		Rectangle {
			x: 0
			y: overlay.localSelection ? overlay.localSelection.y : 0
			width: overlay.localSelection ? overlay.localSelection.x : 0
			height: overlay.localSelection ? overlay.localSelection.h : 0
			color: overlay.dimColor
		}
		Rectangle {
			x: overlay.localSelection ? overlay.localSelection.x + overlay.localSelection.w : 0
			y: overlay.localSelection ? overlay.localSelection.y : 0
			width: overlay.localSelection
				? parent.width - overlay.localSelection.x - overlay.localSelection.w : 0
			height: overlay.localSelection ? overlay.localSelection.h : 0
			color: overlay.dimColor
		}
	}

	Item {
		id: selectionChrome
		visible: overlay.hasContent && overlay.localSelection !== null
		x: overlay.localSelection ? overlay.localSelection.x : 0
		y: overlay.localSelection ? overlay.localSelection.y : 0
		width: overlay.localSelection ? overlay.localSelection.w : 0
		height: overlay.localSelection ? overlay.localSelection.h : 0

		Rectangle {
			anchors.fill: parent
			color: "transparent"
			border.color: Theme.text
			border.width: 2
			radius: overlay.cornerRadius
		}

		Rectangle {
			x: Math.max(6 - selectionChrome.x,
				Math.min(-1, overlay.width - selectionChrome.x - width - 6))
			y: selectionChrome.y >= height + 7 ? -height - 7 : 6
			width: label.implicitWidth + 12
			height: label.implicitHeight + 6
			radius: 4
			color: Theme.notificationSurface
			border.color: Theme.border

			Text {
				id: label
				anchors.centerIn: parent
				text: overlay.localSelection
					? `${Math.round(overlay.localSelection.w * overlay.pixelScaleX)} × ${Math.round(overlay.localSelection.h * overlay.pixelScaleY)}`
					: ""
				color: Theme.text
				font.family: Theme.fontFamily
				font.pixelSize: 11
			}
		}
	}

	Item {
		visible: overlay.selectedBounds !== null
		x: overlay.selectedBounds ? overlay.selectedBounds.x : 0
		y: overlay.selectedBounds ? overlay.selectedBounds.y : 0
		width: overlay.selectedBounds ? overlay.selectedBounds.w : 0
		height: overlay.selectedBounds ? overlay.selectedBounds.h : 0

		Rectangle {
			anchors.fill: parent
			color: "transparent"
			border.color: Theme.text
			border.width: 1
		}
	}

	ShaderEffectSource {
		id: exportSource
		visible: false
		sourceItem: annotationCanvas
		width: overlay.localSelection ? overlay.localSelection.w : 0
		height: overlay.localSelection ? overlay.localSelection.h : 0
		sourceRect: overlay.localSelection
			? Qt.rect(overlay.localSelection.x, overlay.localSelection.y,
				overlay.localSelection.w, overlay.localSelection.h)
			: Qt.rect(0, 0, 0, 0)
		textureSize: overlay.localSelection
			? Qt.size(
				Math.max(1, Math.round(overlay.localSelection.w * overlay.pixelScaleX)),
				Math.max(1, Math.round(overlay.localSelection.h * overlay.pixelScaleY))
			)
			: Qt.size(0, 0)
		smooth: false
		live: false
		recursive: false
	}

	function pixelCrop(): var {
		if (!overlay.localSelection)
			return null;
		return {
			x: Math.max(0, Math.round(overlay.localSelection.x * overlay.pixelScaleX)),
			y: Math.max(0, Math.round(overlay.localSelection.y * overlay.pixelScaleY)),
			w: Math.max(1, Math.round(overlay.localSelection.w * overlay.pixelScaleX)),
			h: Math.max(1, Math.round(overlay.localSelection.h * overlay.pixelScaleY)),
			scale: overlay.pixelScaleX
		};
	}

	function exportAnnotations(path: string, callback: var): void {
		if (!overlay.localSelection) {
			callback(false);
			return;
		}
		exportSource.scheduleUpdate();
		const started = exportSource.grabToImage(result => {
			let saved = false;
			try {
				saved = result ? result.saveToFile(path) : false;
			} catch (error) {
				console.warn("could not export annotations", error);
			}
			callback(saved);
		});
		if (!started)
			callback(false);
	}

	MouseArea {
		anchors.fill: parent
		enabled: overlay.hasContent
		acceptedButtons: Qt.LeftButton | Qt.MiddleButton
		cursorShape: overlay.phase === "selecting" ? Qt.CrossCursor
			: overlay.textEditing ? Qt.IBeamCursor
			: Qt.CrossCursor
		onPressed: mouse => {
			if (mouse.button === Qt.MiddleButton) {
				overlay.confirmRequested();
				return;
			}
			overlay.pressedAt(mouse.x + overlay.screenX, mouse.y + overlay.screenY);
		}
		onPositionChanged: mouse => {
			if (mouse.buttons & Qt.LeftButton)
				overlay.movedTo(mouse.x + overlay.screenX, mouse.y + overlay.screenY);
		}
		onReleased: mouse => {
			if (mouse.button === Qt.LeftButton)
				overlay.released();
		}
		onWheel: wheel => {
			if (wheel.angleDelta.y !== 0)
				overlay.wheelChanged(wheel.angleDelta.y > 0 ? 1 : -1);
			wheel.accepted = true;
		}
	}

	Item {
		anchors.fill: parent
		visible: overlay.hasContent && overlay.phase === "editing" && overlay.localSelection !== null

		Repeater {
			model: [
				{ edge: "tl", x: 0, y: 0, cursor: Qt.SizeFDiagCursor },
				{ edge: "t", x: 0.5, y: 0, cursor: Qt.SizeVerCursor },
				{ edge: "tr", x: 1, y: 0, cursor: Qt.SizeBDiagCursor },
				{ edge: "r", x: 1, y: 0.5, cursor: Qt.SizeHorCursor },
				{ edge: "br", x: 1, y: 1, cursor: Qt.SizeFDiagCursor },
				{ edge: "b", x: 0.5, y: 1, cursor: Qt.SizeVerCursor },
				{ edge: "bl", x: 0, y: 1, cursor: Qt.SizeBDiagCursor },
				{ edge: "l", x: 0, y: 0.5, cursor: Qt.SizeHorCursor }
			]

			Item {
				id: handle
				required property var modelData
				readonly property real centerX: overlay.localSelection
					? overlay.localSelection.x + modelData.x * overlay.localSelection.w : 0
				readonly property real centerY: overlay.localSelection
					? overlay.localSelection.y + modelData.y * overlay.localSelection.h : 0
				x: centerX - 9
				y: centerY - 9
				width: 18
				height: 18

				Rectangle {
					anchors.centerIn: parent
					width: 8
					height: 8
					radius: 2
					color: Theme.text
					border.color: Theme.surface
				}

				MouseArea {
					anchors.fill: parent
					cursorShape: handle.modelData.cursor
					onPressed: overlay.resizeStarted(handle.modelData.edge)
					onPositionChanged: mouse => {
						if (pressed)
							overlay.resizeMoved(mouse.x + handle.x + overlay.screenX,
								mouse.y + handle.y + overlay.screenY);
					}
					onReleased: overlay.resizeFinished()
				}
			}
		}
	}

	TextInput {
		readonly property bool ownsDraft: overlay.textEditing && overlay.draft
			&& overlay.draft.type === "text"
			&& overlay.draft.points[0].x >= overlay.screenX
			&& overlay.draft.points[0].x < overlay.screenX + overlay.width
			&& overlay.draft.points[0].y >= overlay.screenY
			&& overlay.draft.points[0].y < overlay.screenY + overlay.height
		visible: ownsDraft
		enabled: ownsDraft
		x: ownsDraft ? overlay.draft.points[0].x - overlay.screenX : 0
		y: ownsDraft ? overlay.draft.points[0].y - overlay.screenY : 0
		color: ownsDraft ? overlay.draft.color : "transparent"
		font.family: Theme.fontFamily
		font.pixelSize: ownsDraft ? overlay.draft.size : 18
		cursorVisible: ownsDraft
		onTextEdited: overlay.textChanged(text)
		onOwnsDraftChanged: {
			if (ownsDraft) {
				text = overlay.draft.text || "";
				forceActiveFocus();
			}
		}
		Keys.onPressed: event => {
			if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
				overlay.textAccepted();
				event.accepted = true;
			}
		}
	}
}
