pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../.."
import "../../components" as UI

// Screen capture mode: a floating toolbar picks window/region/screen and
// screenshot/record; the overlay below it selects what to capture.
PanelWindow {
    id: root
    property string mode: "region" // window, region, screen
    property bool record: false
    property bool deviceAudio: false
    property bool microphone: false
    property rect region: Qt.rect(0, 0, 0, 0) // overlay coordinates, kept between openings
    property var monitor: null // focused Hyprland monitor
    property var windows: [] // visible windows, topmost first, in overlay coordinates
    property var hoveredWindow: null
    property var pendingCapture: null
    property alias settingsOpen: settings.visible
    readonly property string screenshotScript: decodeURIComponent(
        Qt.resolvedUrl("../../scripts/screenshot").toString().replace(/^file:\/\//, ""))
    readonly property bool hasRegion: region.width >= 1 && region.height >= 1
    readonly property rect target: mode === "region" ? region
        : mode === "window" ? (hoveredWindow ? hoveredWindow.rect : Qt.rect(0, 0, 0, 0))
        : Qt.rect(0, 0, width, height)
    readonly property bool canRecord: ScreenRecording.state.available && !ScreenRecording.active && !ScreenRecording.busy
    readonly property bool canCapture: (mode === "screen" || (mode === "region" ? hasRegion : hoveredWindow !== null))
        && (!record || canRecord)

    visible: false
    screen: Quickshell.screens.find(screen => screen.name === monitor?.name) ?? Quickshell.screens[0] ?? null
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "alvarium-capture"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    IpcHandler {
        target: "capture"
        function open(): void { root.open(); }
        function close(): void { root.close(); }
        function toggle(): void { if (root.visible) root.close(); else root.open(); }
    }

    function open() {
        if (visible || query.running || pendingCapture) return;
        ScreenRecording.refresh();
        query.running = true;
    }
    function close() {
        settings.visible = false;
        visible = false;
    }
    function show(data) {
        monitor = data.monitors.find(entry => entry.focused) ?? data.monitors[0] ?? null;
        if (!monitor) return;
        const workspaces = [monitor.activeWorkspace?.id, monitor.specialWorkspace?.id].filter(id => id);
        const rank = client => (client.fullscreen ? 0 : client.pinned || client.floating ? 1 : 2) * 10000 + client.focusHistoryID;
        windows = data.clients
            .filter(client => client.mapped && !client.hidden && client.monitor === monitor.id
                && (client.pinned || workspaces.includes(client.workspace.id)))
            .sort((a, b) => rank(a) - rank(b))
            .map(client => ({title: client.title, rect: Qt.rect(client.at[0] - monitor.x, client.at[1] - monitor.y,
                client.size[0], client.size[1])}));
        hoveredWindow = null;
        if (region.width > width || region.height > height) region = Qt.rect(0, 0, 0, 0);
        PanelEffects.closeRequested();
        visible = true;
        toolbar.opacity = 0;
        toolbar.scale = 0.94;
        enterMotion.restart();
        keys.forceActiveFocus();
    }
    function windowAt(x, y) {
        return windows.find(entry => x >= entry.rect.x && x < entry.rect.x + entry.rect.width
            && y >= entry.rect.y && y < entry.rect.y + entry.rect.height) ?? null;
    }
    function capture() {
        if (!canCapture || !monitor) return;
        const area = target;
        const geometry = Math.round(monitor.x + area.x) + "," + Math.round(monitor.y + area.y) + " "
            + Math.round(area.width) + "x" + Math.round(area.height);
        pendingCapture = {record, geometry: mode === "screen" ? "" : geometry, output: monitor.name,
            audio: deviceAudio, microphone};
        close();
        // Let the compositor unmap the overlay so it is not captured.
        captureDelay.restart();
    }
    Timer {
        id: captureDelay
        interval: 300
        onTriggered: {
            const request = root.pendingCapture;
            root.pendingCapture = null;
            if (!request) return;
            if (request.record)
                ScreenRecording.start(request.geometry ? "region" : "screen", request.output, request.audio, 3,
                    request.microphone, request.geometry);
            else
                Quickshell.execDetached(["python3", root.screenshotScript].concat(request.geometry
                    ? ["--geometry", request.geometry] : ["--output", request.output]));
        }
    }
    Process {
        id: query
        command: ["sh", "-c", "printf '{\"monitors\":'; hyprctl -j monitors; printf ',\"clients\":'; hyprctl -j clients; printf '}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.show(JSON.parse(text)); } catch (error) { console.warn("Capture:", error); }
            }
        }
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: settings.visible ? settings.visible = false : root.close()
        Keys.onReturnPressed: root.capture()
        Keys.onEnterPressed: root.capture()

        // Scrim around the capture target.
        Repeater {
            model: [
                Qt.rect(0, 0, root.width, root.target.y),
                Qt.rect(0, root.target.y + root.target.height, root.width, root.height - root.target.y - root.target.height),
                Qt.rect(0, root.target.y, root.target.x, root.target.height),
                Qt.rect(root.target.x + root.target.width, root.target.y, root.width - root.target.x - root.target.width, root.target.height)]
            delegate: Rectangle {
                required property rect modelData
                visible: root.mode !== "screen"
                x: modelData.x; y: modelData.y
                width: Math.max(0, modelData.width); height: Math.max(0, modelData.height)
                color: Qt.rgba(0, 0, 0, 0.45)
            }
        }
        Rectangle {
            anchors.fill: parent
            visible: root.mode === "screen"
            color: Qt.rgba(UI.Theme.scrim.r, UI.Theme.scrim.g, UI.Theme.scrim.b, 0.4)
        }
        Rectangle {
            id: outline
            readonly property real stroke: Units.dp(2)
            visible: root.mode !== "screen" && root.target.width > 0
            x: root.target.x - stroke; y: root.target.y - stroke
            width: root.target.width + stroke * 2; height: root.target.height + stroke * 2
            color: "transparent"
            border.width: stroke
            border.color: UI.Theme.primary
        }

        MouseArea {
            id: pointer
            property string action: "" // new, move, or a corner name
            property point origin
            property rect start
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: root.mode === "region" && (action === "move" || (!action && root.hasRegion
                && containsRegion(mouseX, mouseY))) ? Qt.SizeAllCursor
                : root.mode === "region" ? Qt.CrossCursor : Qt.PointingHandCursor
            function containsRegion(x, y) {
                return x >= root.region.x && x <= root.region.x + root.region.width
                    && y >= root.region.y && y <= root.region.y + root.region.height;
            }
            function corner(x, y) {
                const reach = Units.dp(16);
                const r = root.region;
                const left = Math.abs(x - r.x) <= reach, right = Math.abs(x - r.x - r.width) <= reach;
                const top = Math.abs(y - r.y) <= reach, bottom = Math.abs(y - r.y - r.height) <= reach;
                return top && left ? "topLeft" : top && right ? "topRight"
                    : bottom && left ? "bottomLeft" : bottom && right ? "bottomRight" : "";
            }
            onPressed: mouse => {
                settings.visible = false;
                if (root.mode !== "region") return;
                origin = Qt.point(mouse.x, mouse.y);
                start = root.region;
                action = root.hasRegion ? corner(mouse.x, mouse.y) : "";
                if (!action) action = root.hasRegion && containsRegion(mouse.x, mouse.y) ? "move" : "new";
            }
            onPositionChanged: mouse => {
                if (root.mode === "window") { root.hoveredWindow = root.windowAt(mouse.x, mouse.y); return; }
                if (!pressed || root.mode !== "region") return;
                const x = Math.max(0, Math.min(root.width, mouse.x)), y = Math.max(0, Math.min(root.height, mouse.y));
                if (action === "move") {
                    root.region = Qt.rect(Math.max(0, Math.min(root.width - start.width, start.x + x - origin.x)),
                        Math.max(0, Math.min(root.height - start.height, start.y + y - origin.y)), start.width, start.height);
                    return;
                }
                // Resize from the corner opposite the anchor; a new region anchors at the press.
                const anchorX = action === "new" ? origin.x : action.endsWith("Left") ? start.x + start.width : start.x;
                const anchorY = action === "new" ? origin.y : action.startsWith("top") ? start.y + start.height : start.y;
                root.region = Qt.rect(Math.min(anchorX, x), Math.min(anchorY, y), Math.abs(x - anchorX), Math.abs(y - anchorY));
            }
            onReleased: {
                if (action === "new" && (root.region.width < Units.dp(8) || root.region.height < Units.dp(8)))
                    root.region = start;
                action = "";
            }
            onClicked: mouse => {
                if (root.mode === "window") { root.hoveredWindow = root.windowAt(mouse.x, mouse.y); root.capture(); }
                else if (root.mode === "screen") root.capture();
            }
        }

        Repeater {
            model: ["topLeft", "topRight", "bottomLeft", "bottomRight"]
            delegate: Rectangle {
                required property string modelData
                visible: root.mode === "region" && root.hasRegion
                width: Units.dp(12); height: width; radius: width / 2
                x: root.region.x + (modelData.endsWith("Right") ? root.region.width : 0) - width / 2
                y: root.region.y + (modelData.startsWith("bottom") ? root.region.height : 0) - height / 2
                color: UI.Theme.primary
                border.width: Units.dp(2)
                border.color: UI.Theme.onPrimary
            }
        }

        UI.Button {
            id: actionChip
            readonly property string subject: root.mode === "window" ? (root.hoveredWindow ? "window" : "")
                : root.mode === "region" ? (root.hasRegion ? "selected area" : "") : "entire screen"
            readonly property bool fits: root.mode !== "region"
                || (root.region.width >= width + Units.dp(16) && root.region.height >= height + Units.dp(16))
            visible: !pointer.pressed && (subject.length > 0 || root.mode === "region")
            size: UI.Button.ExtraSmall
            symbol: subject.length === 0 ? "drag_pan" : root.record ? "radio_button_checked" : "photo_camera"
            text: subject.length === 0 ? "Drag to select an area to capture"
                : root.record ? (subject === "entire screen" ? "Record entire screen" : "Record " + subject)
                : "Take screenshot of " + subject
            backgroundColor: UI.Theme.primaryContainer
            textColor: UI.Theme.onPrimaryContainer
            x: root.mode === "screen" || !subject ? (root.width - width) / 2
                : Math.max(Units.dp(8), Math.min(root.width - width - Units.dp(8), root.target.x + (root.target.width - width) / 2))
            y: root.mode === "screen" || !subject ? (root.height - height) / 2
                : fits ? root.target.y + (root.target.height - height) / 2
                : Math.min(root.height - height - Units.dp(8), root.target.y + root.target.height + Units.dp(8))
            opacity: subject.length === 0 || root.canCapture ? 1 : 0.6
            onClicked: root.capture()
        }

        SurfaceElevation {
            x: toolbar.x; y: toolbar.y; width: toolbar.width; height: toolbar.height
            scale: toolbar.scale; opacity: toolbar.opacity; transformOrigin: Item.Top
            radius: toolbar.radius
            level: ElevationStyle.floatingSurfaceLevel
        }
        UI.Toolbar {
            id: toolbar
            variant: "floating"
            anchors.horizontalCenter: parent.horizontalCenter
            // Same gap below the top bar as the calendar card.
            y: Units.topBarHeight + Units.dp(8)
            implicitHeight: Units.dp(56)
            transformOrigin: Item.Top

            UI.IconButton {
                variant: "standard"
                symbol: "close"
                accessibleName: "Close"
                onClicked: root.close()
            }
            UI.IconButton {
                id: settingsButton
                variant: "standard"
                symbol: "settings"
                accessibleName: "Settings"
                checkable: true
                checked: settings.visible
                onClicked: settings.visible = !settings.visible
            }
            UI.ButtonGroup {
                selection: UI.ButtonGroup.Single
                selectionRequired: true
                checkedShape: UI.ButtonGroup.Round
                accessibleName: "Capture area"
                Repeater {
                    model: [{mode: "window", symbol: "web_asset", label: "Capture window"},
                        {mode: "region", symbol: "screenshot_region", label: "Capture region"},
                        {mode: "screen", symbol: "fullscreen", label: "Capture whole screen"}]
                    delegate: UI.Button {
                        id: modeButton
                        required property var modelData
                        variant: "tonal"
                        symbol: modelData.symbol
                        checked: root.mode === modelData.mode
                        Accessible.name: modelData.label
                        onClicked: { root.mode = modelData.mode; root.hoveredWindow = null; }
                        StyledToolTip { visible: modeButton.hovered; text: modeButton.modelData.label }
                    }
                }
            }
            UI.ButtonGroup {
                selection: UI.ButtonGroup.Single
                selectionRequired: true
                checkedShape: UI.ButtonGroup.Round
                accessibleName: "Capture type"
                UI.Button {
                    variant: "tonal"
                    symbol: "radio_button_checked"
                    text: "Record"
                    checked: root.record
                    enabled: root.canRecord || root.record
                    onClicked: root.record = true
                }
                UI.Button {
                    variant: "tonal"
                    symbol: "photo_camera"
                    text: "Screenshot"
                    checked: !root.record
                    onClicked: root.record = false
                }
            }
        }

        Rectangle {
            id: notice
            visible: root.record && !settings.visible
            anchors.horizontalCenter: toolbar.horizontalCenter
            y: toolbar.y + toolbar.height + Units.dp(8)
            width: Math.min(toolbar.width, root.width - Units.dp(32))
            height: noticeText.implicitHeight + Units.dp(24)
            radius: Units.md.sys.shape.corner.large
            color: UI.Theme.surfaceContainer
            opacity: toolbar.opacity
            SurfaceElevation { anchors.fill: parent; z: -1; radius: parent.radius; level: ElevationStyle.floatingSurfaceLevel }
            UI.TypeText {
                id: noticeText
                anchors { fill: parent; leftMargin: Units.dp(20); rightMargin: Units.dp(20) }
                verticalAlignment: Text.AlignVCenter
                text: "When you're recording " + (root.mode === "screen" ? "your entire screen, anything shown on your screen"
                    : root.mode === "window" ? "a window, anything shown in that window" : "part of your screen, anything shown in that area")
                    + " is recorded. So be careful with things like passwords, payment details, messages, photos, and audio and video."
                    + (ScreenRecording.active ? "\nA recording is already in progress." : "")
                color: UI.Theme.onSurface
                typescale: Typography.body.medium
                wrapMode: Text.WordWrap
            }
        }

        Rectangle {
            id: settings
            visible: false
            x: Math.max(Units.dp(16), toolbar.x + settingsButton.x)
            y: toolbar.y + toolbar.height + Units.dp(8)
            width: settingsColumn.implicitWidth + Units.dp(16)
            height: settingsColumn.implicitHeight + Units.dp(8)
            radius: Units.md.sys.shape.corner.large
            color: UI.Theme.surfaceContainer
            SurfaceElevation { anchors.fill: parent; z: -1; radius: parent.radius; level: ElevationStyle.floatingSurfaceLevel }
            ColumnLayout {
                id: settingsColumn
                anchors.centerIn: parent
                spacing: 0
                Repeater {
                    model: [{key: "deviceAudio", symbol: "speaker", label: "Device audio",
                            available: ScreenRecording.state.audioAvailable},
                        {key: "microphone", symbol: "mic", label: "Microphone",
                            available: ScreenRecording.state.microphoneAvailable ?? ScreenRecording.state.audioAvailable}]
                    delegate: RowLayout {
                        id: option
                        required property var modelData
                        spacing: Units.dp(12)
                        Layout.leftMargin: Units.dp(8)
                        UI.MaterialIcon {
                            icon: option.modelData.symbol
                            iconSize: Units.dp(20)
                            color: UI.Theme.onSurfaceVariant
                        }
                        UI.TypeText {
                            Layout.fillWidth: true
                            Layout.minimumWidth: Units.dp(120)
                            text: option.modelData.label
                            color: UI.Theme.onSurface
                            typescale: Typography.label.large
                        }
                        UI.Switch {
                            enabled: option.modelData.available === true
                            checked: root[option.modelData.key]
                            Accessible.name: "Record " + option.modelData.label.toLowerCase()
                            onToggled: root[option.modelData.key] = checked
                        }
                    }
                }
            }
        }
    }

    ParallelAnimation {
        id: enterMotion
        NumberAnimation { target: toolbar; property: "scale"; to: 1; duration: Motion.duration(Motion.durationMedium1); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate }
        NumberAnimation { target: toolbar; property: "opacity"; to: 1; duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate }
    }
}
