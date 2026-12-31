import QtQuick
import "../.."
import "../../components" as UI

// A keyboard over the scale's range. Keys outside the key are dimmed and
// can't be pressed; a sound's notes are marked with their order.
Item {
    id: root
    property string lowest: "C4"
    property string highest: "C7"
    // Notes that may be used, as names like "C5".
    property var allowed: []
    property var notes: []
    signal toggled(string note)

    readonly property var names: ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
    function midi(note) {
        const match = /^([A-G])([#b]?)(\d)$/.exec(note);
        if (!match) return 0;
        return names.indexOf(match[1]) + (match[2] === "#" ? 1 : match[2] === "b" ? -1 : 0) + (Number(match[3]) + 1) * 12;
    }
    function name(number) { return names[number % 12] + (Math.floor(number / 12) - 1); }
    readonly property var keys: {
        const list = [];
        for (let number = midi(lowest); number <= midi(highest); number++) list.push(name(number));
        return list;
    }
    readonly property var whites: keys.filter(key => !key.includes("#"))
    readonly property real whiteWidth: width / Math.max(1, whites.length)
    implicitHeight: Units.dp(120)

    function order(note) {
        // Accept flats in the recipe as the same key.
        const number = midi(note);
        return notes.findIndex(item => midi(item) === number);
    }

    Repeater {
        model: root.whites
        delegate: PianoKey {
            required property string modelData
            required property int index
            note: modelData
            black: false
            x: index * root.whiteWidth
            width: root.whiteWidth - Units.dp(2)
            height: root.height
            playable: root.allowed.includes(modelData)
            position: root.order(modelData)
            onPressed: root.toggled(modelData)
        }
    }
    Repeater {
        model: root.keys.filter(key => key.includes("#"))
        delegate: PianoKey {
            required property string modelData
            note: modelData
            black: true
            // A black key sits over the line after the white key a semitone below it.
            readonly property int whiteBefore: root.whites.indexOf(root.name(root.midi(modelData) - 1))
            x: (whiteBefore + 1) * root.whiteWidth - width / 2 - Units.dp(1)
            width: root.whiteWidth * 0.62
            height: root.height * 0.6
            playable: root.allowed.includes(modelData)
            position: root.order(modelData)
            onPressed: root.toggled(modelData)
        }
    }
}
