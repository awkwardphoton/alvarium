import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../.."
import "../../components" as UI
import "../bar" as Bar

// Live TfL bus arrivals at a chosen stop. At 2 × 2 it shows the next bus large;
// wider, the stop and the buses due, soonest first; from 3 rows, laid out like
// TfL Go with the stop centred and chips to show one line only. Without a stop
// it asks for one through configureRequested().
Rectangle {
    id: root
    property int columns: 4
    property int rows: 2
    // The stop's NaPTAN ID, saved with the widget.
    property string stop: ""
    // The line to show, or "" for all; also saved with the widget.
    property string line: ""
    property var result: ({})
    property date now: new Date()
    readonly property var info: result.stop ?? null
    readonly property string error: result.error ?? ""
    readonly property bool compact: columns < 3
    readonly property bool tall: rows >= 3
    // Every arrival, and those of the chosen line as a plain list for bindings;
    // the list view uses the model.
    property var allBuses: []
    property var buses: []
    // The stop's lines, from its record and the buses due, day routes first.
    readonly property var lines: {
        const names = new Set((info?.lines ?? []).concat(allBuses.map(bus => bus.line)));
        if (line) names.add(line);
        return Array.from(names).sort((a, b) => {
            const day = /^\d/.test(b) - /^\d/.test(a);
            return day || (parseInt(a.replace(/\D/g, "")) || 0) - (parseInt(b.replace(/\D/g, "")) || 0) || a.localeCompare(b);
        });
    }
    signal configureRequested()
    // Asks for a saved option to change, such as the line to show.
    signal optionChanged(string key, string value)
    onLineChanged: sync(allBuses)
    radius: DesktopStyle.cardRadius
    color: Qt.rgba(UI.Theme.surfaceContainerLowest.r, UI.Theme.surfaceContainerLowest.g, UI.Theme.surfaceContainerLowest.b, 0.92)
    Accessible.role: Accessible.StaticText
    Accessible.name: !stop ? "Bus stop, none chosen"
        : buses.length ? "Buses at " + (info?.name ?? "the stop") + ": " + describe(buses[0])
        : "No buses due"

    Bar.SurfaceElevation { anchors.fill: parent; z: -1; radius: parent.radius; level: 1 }

    function refresh() {
        if (!stop || worker.running) return;
        worker.command = [Qt.resolvedUrl("../../scripts/tfl-bus").toString().replace(/^file:\/\//, ""), "arrivals", stop];
        worker.running = true;
    }
    onStopChanged: { result = ({}); allBuses = []; buses = []; arrivals.clear(); refresh(); }
    Component.onCompleted: refresh()
    // TfL predictions change every 30 seconds or so; the countdown ticks between them.
    Timer { interval: 30000; running: root.stop !== ""; repeat: true; onTriggered: root.refresh() }
    Timer { interval: 10000; running: true; repeat: true; onTriggered: { root.now = new Date(); root.sync(root.result.arrivals ?? []); } }
    Process {
        id: worker
        stdout: StdioCollector {
            onStreamFinished: {
                let next;
                try { next = JSON.parse(text); } catch (error) { next = {error: "Could not read arrivals"}; }
                // A failed update keeps the arrivals already shown; the next poll tries again.
                if (next.error && root.info) return;
                root.result = next;
                root.now = new Date();
                root.sync(root.result.arrivals ?? []);
            }
        }
    }

    // Keeps one model row per bus, so rows move, arrive and leave with motion.
    ListModel { id: arrivals }
    function key(row) { return row.vehicle || row.line + "|" + row.destination + "|" + row.expected; }
    function sync(all) {
        // Stale arrivals may include buses that have already left.
        all = all.filter(bus => new Date(bus.expected) - root.now > -30000);
        allBuses = all;
        const rows = line ? all.filter(bus => bus.line === line) : all;
        buses = rows;
        const keys = rows.map(key);
        for (let i = arrivals.count - 1; i >= 0; i--)
            if (!keys.includes(arrivals.get(i).key)) arrivals.remove(i);
        rows.forEach((row, index) => {
            const entry = {key: key(row), line: row.line, destination: row.destination, expected: row.expected};
            let at = -1;
            for (let i = 0; i < arrivals.count; i++) if (arrivals.get(i).key === entry.key) { at = i; break; }
            if (at < 0) arrivals.insert(index, entry);
            else {
                if (at !== index) arrivals.move(at, index, 1);
                arrivals.set(index, entry);
            }
        });
    }
    function minutes(expected) { return Math.max(0, Math.floor((new Date(expected) - root.now) / 60000)); }
    function due(expected) { return minutes(expected) < 1 ? "Due" : minutes(expected) + " min"; }
    function describe(bus) { return bus.line + " to " + bus.destination + ", " + due(bus.expected); }

    readonly property var fade: Motion.fallback("default", "effects", Motion.scheme)
    readonly property var spatial: Motion.md.sys.motion.spring["default"].spatial
    onCompactChanged: layoutFade.restart()
    onTallChanged: layoutFade.restart()
    NumberAnimation { id: layoutFade; targets: [full, small]; property: "opacity"; from: 0; to: 1; duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve }

    // No stop yet, a failure, or nothing due.
    ColumnLayout {
        anchors.centerIn: parent
        width: parent.width - Units.dp(24)
        spacing: Units.dp(8)
        opacity: (!root.stop && !root.info) || root.error || (root.compact && root.info && !root.buses.length) ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
        UI.MaterialIcon {
            Layout.alignment: Qt.AlignHCenter
            icon: root.error ? "wifi_off" : "directions_bus"
            iconSize: Units.dp(28)
            color: UI.Theme.primary
        }
        UI.TypeText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: !root.stop ? "Choose a bus stop" : root.error || "No buses due"
            typescale: Typography.title.small
            color: UI.Theme.onSurface
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
        }
        UI.TypeText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            visible: root.info !== null && !root.error
            text: root.info ? root.info.name + (root.info.indicator ? " (" + root.info.indicator + ")" : root.info.letter ? " · Stop " + root.info.letter : "") : ""
            typescale: Typography.body.small
            color: UI.Theme.onSurfaceVariant
            elide: Text.ElideRight
        }
        UI.Button {
            objectName: "chooseBusStop"
            Layout.alignment: Qt.AlignHCenter
            visible: (!root.stop && !root.info) || root.error !== ""
            variant: "tonal"
            size: UI.Button.ExtraSmall
            text: root.stop ? "Change stop" : "Choose stop"
            onClicked: root.configureRequested()
        }
    }

    // 2 × 2: the stop letter, then the next bus large.
    ColumnLayout {
        id: small
        readonly property var next: root.buses[0] ?? null
        readonly property bool soon: next !== null && root.minutes(next.expected) < 1
        anchors.fill: parent
        anchors.margins: Spacing.space200
        spacing: Units.dp(2)
        visible: root.compact && next !== null
        RowLayout {
            Layout.fillWidth: true
            BusStopRoundel { letter: root.info?.letter ?? "" }
            Item { Layout.fillWidth: true }
            BusLineChip { line: small.next?.line ?? "" }
        }
        Item { Layout.fillHeight: true }
        UI.TypeText {
            Layout.fillWidth: true
            text: !small.next ? "" : small.soon ? "Due" : root.minutes(small.next.expected)
            typescale: Typography.display.small
            color: UI.Theme.onSurface
        }
        UI.TypeText {
            Layout.fillWidth: true
            text: !small.next ? "" : (small.soon ? "" : "min · ") + small.next.destination
            typescale: Typography.body.small
            color: UI.Theme.onSurfaceVariant
            elide: Text.ElideRight
        }
        UI.TypeText {
            Layout.fillWidth: true
            visible: root.buses.length > 1
            text: root.buses.length > 1 ? "Then " + root.buses[1].line + " · " + root.due(root.buses[1].expected) : ""
            typescale: Typography.label.medium
            color: UI.Theme.onSurfaceVariant
            elide: Text.ElideRight
        }
    }

    // Wider: the stop, then the buses due.
    ColumnLayout {
        id: full
        anchors.fill: parent
        anchors.margins: Spacing.space200
        spacing: Units.dp(root.tall ? 12 : 8)
        visible: !root.compact && root.info !== null && !root.error

        // 2 rows: the stop beside its roundel.
        RowLayout {
            visible: !root.tall
            Layout.fillWidth: true
            spacing: Units.dp(10)
            BusStopRoundel { letter: root.info?.letter ?? "" }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                UI.TypeText {
                    Layout.fillWidth: true
                    text: (root.info?.name ?? "") + (root.info?.indicator ? " (" + root.info.indicator + ")" : "")
                    typescale: Typography.title.small
                    color: UI.Theme.onSurface
                    elide: Text.ElideRight
                }
                UI.TypeText {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: root.info?.towards ? "Towards " + root.info.towards : ""
                    typescale: Typography.body.small
                    color: UI.Theme.onSurfaceVariant
                    elide: Text.ElideRight
                }
            }
        }
        // From 3 rows: the stop centred under a larger roundel.
        ColumnLayout {
            visible: root.tall
            Layout.fillWidth: true
            spacing: Units.dp(4)
            BusStopRoundel {
                Layout.alignment: Qt.AlignHCenter
                Layout.bottomMargin: Units.dp(4)
                implicitWidth: Units.dp(44); implicitHeight: Units.dp(44)
                letter: root.info?.letter ?? ""
            }
            UI.TypeText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: (root.info?.name ?? "") + (root.info?.indicator ? " (" + root.info.indicator + ")" : "")
                typescale: Typography.emphasized.title.large
                color: UI.Theme.onSurface
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
            UI.TypeText {
                Layout.fillWidth: true
                visible: text !== ""
                horizontalAlignment: Text.AlignHCenter
                text: root.info?.towards ? "Towards " + root.info.towards : ""
                typescale: Typography.body.medium
                color: UI.Theme.onSurfaceVariant
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
        }
        // Chips to show all lines or one.
        ListView {
            id: chips
            objectName: "busLineChips"
            visible: root.tall && root.lines.length > 1
            Layout.fillWidth: true
            Layout.preferredHeight: Units.dp(48)
            orientation: ListView.Horizontal
            spacing: Units.dp(8)
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: [""].concat(root.lines)
            delegate: UI.Button {
                required property string modelData
                objectName: "busLineChip"
                size: UI.Button.ExtraSmall
                shape: 1
                variant: root.line === modelData ? "filled" : "tonal"
                text: modelData || "All"
                Accessible.name: modelData ? "Show line " + modelData : "Show all lines"
                onClicked: root.optionChanged("line", modelData)
            }
        }
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            UI.TypeText {
                anchors.centerIn: parent
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                opacity: root.buses.length ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
                text: root.line ? "No " + root.line + " buses due" : "No buses due"
                typescale: Typography.body.medium
                color: UI.Theme.onSurfaceVariant
            }
            ListView {
                id: list
                anchors.fill: parent
                clip: true
                interactive: false
                readonly property real rowHeight: Units.dp(root.tall ? 56 : 48)
                // Whole rows only: buses that don't fit stay hidden below.
                readonly property int capacity: Math.max(1, Math.floor(height / rowHeight))
                model: arrivals
                delegate: Item {
                    id: bus
                    required property string line
                    required property string destination
                    required property string expected
                    required property int index
                    width: ListView.view.width
                    height: ListView.view.rowHeight
                    visible: index < ListView.view.capacity
                    // Route and time on top, where the bus goes underneath, like TfL Go.
                    UI.TypeText {
                        anchors { left: parent.left; bottom: parent.verticalCenter; bottomMargin: Units.dp(1) }
                        text: bus.line
                        typescale: Typography.emphasized.title.medium
                        color: UI.Theme.onSurface
                    }
                    UI.TypeText {
                        anchors { right: parent.right; bottom: parent.verticalCenter; bottomMargin: Units.dp(1) }
                        text: root.due(bus.expected)
                        typescale: Typography.body.large
                        color: root.minutes(bus.expected) < 1 ? UI.Theme.primary : UI.Theme.onSurface
                    }
                    UI.TypeText {
                        anchors { left: parent.left; right: parent.right; top: parent.verticalCenter; topMargin: Units.dp(1) }
                        text: bus.destination
                        typescale: Typography.body.medium
                        color: UI.Theme.onSurfaceVariant
                        elide: Text.ElideRight
                    }
                    Rectangle {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        visible: bus.index < Math.min(arrivals.count, list.capacity) - 1
                        height: 1
                        color: UI.Theme.outlineVariant
                    }
                }
                add: Transition {
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve }
                    NumberAnimation { property: "scale"; from: 0.9; to: 1; duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate }
                }
                remove: Transition {
                    NumberAnimation { property: "opacity"; to: 0; duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve }
                }
                displaced: Transition {
                    SpringAnimation { property: "y"; spring: Motion.qtSpring(root.spatial.stiffness); damping: root.spatial.damping; epsilon: 0.5 }
                }
                move: Transition {
                    SpringAnimation { property: "y"; spring: Motion.qtSpring(root.spatial.stiffness); damping: root.spatial.damping; epsilon: 0.5 }
                }
            }
        }
    }
}
