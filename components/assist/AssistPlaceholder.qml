import QtQuick
import QtQuick.Layouts
import "../.."
import ".." as UI

// Stands in for text the assistant is about to write: word-sized pills in
// the neutral tone that light up with the assist gradient one after another,
// in reading order, while it generates. Bind `shown` to hide it with a fade
// once the first words arrive.
UI.Reveal {
    id: root
    property int lines: 3
    property real lineHeight: Units.dp(14)
    property string assistState: "generating"
    readonly property bool lighting: visible && !Motion.reducedMotion && assistState === "generating"
    readonly property real flowAngle: Qt.application.layoutDirection === Qt.RightToLeft ? 180 : 0
    readonly property real gap: Units.dp(6)
    // Word widths in multiples of the line height, cycled to fill each line.
    readonly property var wordLengths: [4.2, 2.6, 6.1, 3.4, 5.2, 2.2, 4.8, 3.8, 7, 2.9, 5.6, 3.1]
    readonly property var rows: layoutRows(width)
    readonly property int wordCount: rows.reduce((total, row) => total + row.length, 0)
    shown: true
    implicitWidth: Units.dp(320)
    implicitHeight: column.implicitHeight
    Accessible.role: Accessible.Animation
    Accessible.name: "Assistant writing"

    // Fills each line with whole words; the last line stops short, as text
    // usually ends mid-line.
    function layoutRows(available) {
        const result = [];
        let word = 0;
        for (let line = 0; line < lines; ++line) {
            const target = available * (line === lines - 1 && lines > 1 ? 0.55 : 1);
            const row = [];
            let used = 0;
            while (true) {
                const length = wordLengths[word % wordLengths.length] * lineHeight;
                if (row.length && used + gap + length > target) break;
                row.push(Math.min(length, target));
                used += (row.length > 1 ? gap : 0) + length;
                ++word;
            }
            // Stretch the line's words so its end lines up with the margin.
            if (line < lines - 1 || lines === 1) {
                const slack = (target - used) / row.length;
                for (let i = 0; i < row.length; ++i) row[i] += slack;
            }
            result.push(row);
        }
        return result;
    }

    ColumnLayout {
        id: column
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: root.gap
        Repeater {
            model: root.rows
            delegate: Row {
                id: line
                required property var modelData
                required property int index
                // Words before this line, so the light runs on in reading order.
                readonly property int firstWord: root.rows.slice(0, index).reduce((total, row) => total + row.length, 0)
                spacing: root.gap
                layoutDirection: Qt.application.layoutDirection
                Repeater {
                    model: line.modelData
                    delegate: Rectangle {
                        id: word
                        required property real modelData
                        required property int index
                        readonly property int order: line.firstWord + index
                        width: modelData
                        height: root.lineHeight
                        radius: height / 2
                        color: AssistStyle.neutral
                        AssistGradient {
                            id: lit
                            anchors.fill: parent
                            radius: parent.radius
                            angle: root.flowAngle
                            tailLength: 1
                            solid: true
                            assistState: root.assistState
                            opacity: 0
                        }
                        // Each word lights a beat after the one before it,
                        // holds while the rest catch up, then all fade
                        // together before the next pass.
                        SequentialAnimation {
                            running: root.lighting
                            loops: Animation.Infinite
                            onRunningChanged: if (!running) lit.opacity = 0
                            PauseAnimation { duration: word.order * AssistStyle.cycle("word") / 3 }
                            NumberAnimation {
                                target: lit; property: "opacity"; to: 1
                                duration: AssistStyle.cycle("word")
                                easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandardInOut
                            }
                            PauseAnimation { duration: Math.max(0, root.wordCount - 1 - word.order) * AssistStyle.cycle("word") / 3 + AssistStyle.cycle("generating") / 2 }
                            NumberAnimation {
                                target: lit; property: "opacity"; to: 0
                                duration: AssistStyle.cycle("word")
                                easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandardInOut
                            }
                        }
                    }
                }
            }
        }
    }
}
