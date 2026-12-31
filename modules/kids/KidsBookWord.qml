import QtQuick
import "../.."

// One word on a book page. Over a picture page it's a see-through box laid
// on the printed word; on a text page it draws the word itself. It lights
// up while read aloud, sliding across a syllable at a time, marks the next
// word to read in practice, turns green once read (orange if skipped), and
// floats the word's syllables above it when sounding out. With the
// breakdown on, coloured bars under each syllable show how the word splits.
Item {
    id: root
    property string text: ""
    property var syllables: []
    // Draws the word, for text pages.
    property bool showText: false
    property real fontSize: Units.dp(34)
    // "", "read" or "missed".
    property string mark: ""
    property bool target: false
    property bool spoken: false
    // Which syllable is being said while spoken, or -1 for the whole word.
    property int spokenSyllable: -1
    property bool selected: false
    property bool hint: false
    property bool breakdown: false
    readonly property color accent: KidsStyle.pages[2].color
    readonly property var colors: [KidsStyle.pages[2].color, KidsStyle.pages[3].color, KidsStyle.pages[4].color, KidsStyle.pages[1].color]
    readonly property var fade: Motion.fallback("fast", "effects", Motion.scheme)
    signal tapped()

    // The word in pieces: any opening punctuation, each syllable, then any
    // closing punctuation; each syllable with its share of the word's width.
    readonly property var pieces: {
        const result = [];
        let at = 0;
        for (let number = 0; number < syllables.length; number++) {
            const found = text.indexOf(syllables[number], at);
            if (found < 0) return [{text: text, syllable: -1, start: 0, end: 1}];
            if (found > at) result.push({text: text.slice(at, found), syllable: -1});
            result.push({text: syllables[number], syllable: number});
            at = found + syllables[number].length;
        }
        if (at < text.length) result.push({text: text.slice(at), syllable: -1});
        // Shares by letters, near enough to proportional type.
        let before = 0;
        for (const piece of result) {
            piece.start = before / Math.max(1, text.length);
            before += piece.text.length;
            piece.end = before / Math.max(1, text.length);
        }
        return result;
    }
    readonly property var parts: pieces.filter(piece => piece.syllable >= 0)
    // The stretch of the word lit up: one syllable while it's said, otherwise all of it.
    readonly property var lit: spoken && spokenSyllable >= 0 && parts[spokenSyllable] ? parts[spokenSyllable] : ({start: 0, end: 1})

    implicitWidth: label.implicitWidth
    implicitHeight: label.implicitHeight

    Rectangle {
        id: glow
        readonly property real pad: Math.max(Units.dp(3), root.height * 0.12)
        x: root.lit.start * root.width - pad
        y: -pad
        width: (root.lit.end - root.lit.start) * root.width + pad * 2
        height: root.height + pad * 2
        radius: Math.min(height / 2, Units.dp(12))
        color: root.spoken ? "#99FFC83D"
            : root.selected ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.28)
            : root.target ? "#40FFC83D"
            : root.mark === "read" ? "#4D3DBE7A"
            : root.mark === "missed" ? "#66FF9F7A"
            : "transparent"
        border.width: root.target || root.selected ? Units.dp(3) : 0
        border.color: root.selected ? root.accent : KidsStyle.focus
        scale: root.spoken || root.target ? 1.06 : 1
        Behavior on color { ColorAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
        Behavior on scale {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping; epsilon: 0.001 }
        }
        // Slides from syllable to syllable.
        Behavior on x {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping; epsilon: 0.5 }
        }
        Behavior on width {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping; epsilon: 0.5 }
        }
        // The word to read next breathes, so it's easy to find.
        SequentialAnimation on opacity {
            running: root.target && !Motion.reducedMotion
            loops: Animation.Infinite
            onRunningChanged: if (!running) glow.opacity = 1
            NumberAnimation { to: 0.55; duration: Motion.duration(Motion.durationLong4); easing.type: Easing.InOutSine }
            NumberAnimation { to: 1; duration: Motion.duration(Motion.durationLong4); easing.type: Easing.InOutSine }
        }
    }
    // A tick of green under each word once it's read.
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.bottom
        anchors.topMargin: Units.dp(2)
        height: Math.max(Units.dp(3), root.height * 0.08)
        radius: height / 2
        width: root.mark === "read" && !root.breakdown ? parent.width : 0
        color: "#169A68"
        Behavior on width {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping; epsilon: 0.5 }
        }
    }
    // The breakdown: a coloured bar under each syllable, with gaps between.
    Repeater {
        model: root.parts
        delegate: Rectangle {
            required property var modelData
            required property int index
            readonly property real gap: root.parts.length > 1 ? Units.dp(2) : 0
            x: modelData.start * root.width + gap
            y: root.height + Units.dp(2)
            width: Math.max(Units.dp(4), (modelData.end - modelData.start) * root.width - gap * 2)
            height: Math.max(Units.dp(4), root.height * 0.1)
            radius: height / 2
            color: root.colors[index % root.colors.length]
            opacity: root.breakdown ? 1 : 0
            transform: Scale { origin.x: width / 2; xScale: root.breakdown ? 1 : 0.2
                Behavior on xScale {
                    enabled: !Motion.reducedMotion
                    SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping; epsilon: 0.01 }
                }
            }
            Behavior on opacity { NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
        }
    }
    // A text page draws the word, its syllables coloured with the breakdown on.
    Row {
        id: label
        visible: root.showText
        Repeater {
            model: root.pieces
            delegate: Text {
                required property var modelData
                text: modelData.text
                font.family: KidsStyle.family
                font.pixelSize: root.fontSize
                font.weight: Font.Medium
                color: root.breakdown && modelData.syllable >= 0 ? root.colors[modelData.syllable % root.colors.length] : KidsStyle.ink
                Behavior on color { ColorAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
            }
        }
    }

    // Floats over a word being sounded out, or one being read aloud with
    // the breakdown on, lighting the syllable being said.
    KidsBookSyllables {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.top
        anchors.bottomMargin: Units.dp(14)
        syllables: root.syllables
        active: root.spoken ? root.spokenSyllable : -1
        shown: root.hint || root.breakdown && root.spoken && root.syllables.length > 1
        z: 2
    }

    TapHandler { onTapped: root.tapped() }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
}
