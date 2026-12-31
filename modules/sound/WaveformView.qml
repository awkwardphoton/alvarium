import QtQuick
import "../.."
import "../../components" as UI

// A sound's waveform as mirrored bars, with a playhead that sweeps across
// while it plays.
Item {
    id: root
    property var peaks: []
    property int durationMs: 0
    property bool playing: false
    readonly property real peak: Math.max(0.0001, ...peaks.concat([0]))
    implicitHeight: Units.dp(140)

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 1
        color: UI.Theme.outlineVariant
    }
    Row {
        anchors.fill: parent
        Repeater {
            model: root.peaks.length
            delegate: Item {
                required property int index
                width: root.width / Math.max(1, root.peaks.length)
                height: root.height
                Rectangle {
                    anchors.centerIn: parent
                    width: Math.max(1, parent.width - 1)
                    height: Math.max(1, (root.peaks[parent.index] ?? 0) / root.peak * root.height * 0.92)
                    Behavior on height { NumberAnimation { duration: Motion.duration(Motion.durationShort4); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
                    radius: width / 2
                    color: UI.Theme.primary
                    opacity: 0.85
                }
            }
        }
    }
    Rectangle {
        id: playhead
        objectName: "playhead"
        width: Units.dp(2)
        height: parent.height
        radius: 1
        color: UI.Theme.tertiary
        visible: sweep.running
        NumberAnimation on x { id: sweep; from: 0; to: root.width; duration: root.durationMs; running: false }
    }
    onPlayingChanged: if (playing) sweep.restart()
}
