import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI
import "../bar" as Bar

// Quick timers: tall presets to start one with a click, and the timers running,
// each counting down where the presets were. The plus button asks for any
// length through configureRequested().
Rectangle {
    id: root
    property int columns: 3
    property int rows: 2
    signal configureRequested()
    // Only a timer starting or ending rebuilds the tiles; pausing updates in place.
    readonly property string idList: Timers.timers.map(timer => timer.id).join("\n")
    readonly property var ids: idList ? idList.split("\n") : []
    readonly property var byId: {
        const map = {};
        for (const timer of Timers.timers) map[timer.id] = timer;
        return map;
    }
    radius: DesktopStyle.cardRadius
    color: Qt.rgba(UI.Theme.surfaceContainerLowest.r, UI.Theme.surfaceContainerLowest.g, UI.Theme.surfaceContainerLowest.b, 0.92)
    Accessible.role: Accessible.Grouping
    Accessible.name: ids.length ? "Timers, " + ids.length + " running" : "Timers"

    Bar.SurfaceElevation { anchors.fill: parent; z: -1; radius: parent.radius; level: 1 }

    readonly property var fade: Motion.fallback("default", "effects", Motion.scheme)
    readonly property var spring: Motion.md.sys.motion.spring["default"].spatial

    ColumnLayout {
        anchors { fill: parent; margins: Spacing.space200 }
        spacing: Units.dp(8)
        Row {
            Layout.leftMargin: Units.dp(4)
            spacing: Units.dp(6)
            UI.MaterialIcon { anchors.verticalCenter: parent.verticalCenter; icon: "timer"; iconSize: Units.dp(18); color: UI.Theme.primary }
            UI.TypeText { anchors.verticalCenter: parent.verticalCenter; text: "Timers"; typescale: Typography.title.small; color: UI.Theme.primary }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Units.dp(8)
            Repeater {
                model: root.ids
                delegate: TimerTile {
                    id: tile
                    required property string modelData
                    timer: root.byId[modelData] ?? ({})
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    // A new timer grows in from where its preset was pressed.
                    transformOrigin: Item.Bottom
                    opacity: 0
                    Component.onCompleted: appear.start()
                    ParallelAnimation {
                        id: appear
                        NumberAnimation { target: tile; property: "opacity"; to: 1; duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve }
                        SpringAnimation { target: tile; property: "scale"; from: Motion.reducedMotion ? 1 : 0.8; to: 1; spring: Motion.qtSpring(root.spring.stiffness); damping: root.spring.damping; epsilon: 0.001 }
                    }
                }
            }
            // With no timers running, two tall presets.
            Repeater {
                model: root.ids.length ? [] : [300, 900]
                delegate: TimerPill {
                    required property int modelData
                    objectName: "timerPreset"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    text: Timers.label(modelData)
                    name: "Start a " + Timers.label(modelData) + " timer"
                    onClicked: Timers.start(modelData)
                }
            }
            ColumnLayout {
                Layout.fillHeight: true
                Layout.preferredWidth: Units.dp(72)
                Layout.fillWidth: root.ids.length === 0
                spacing: Units.dp(8)
                TimerPill {
                    objectName: "timerPreset"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    enabled: Timers.timers.length < Timers.maxTimers
                    text: Timers.label(root.ids.length ? 300 : 1800)
                    name: "Start a " + text + " timer"
                    onClicked: Timers.start(root.ids.length ? 300 : 1800)
                }
                TimerPill {
                    objectName: "timerAdd"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    enabled: Timers.timers.length < Timers.maxTimers
                    accent: true
                    symbol: "add"
                    name: "New timer"
                    onClicked: root.configureRequested()
                }
            }
        }
    }
}
