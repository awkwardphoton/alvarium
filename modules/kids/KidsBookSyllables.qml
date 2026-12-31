import QtQuick
import "../.."

// A word broken into its syllables, each in its own colour with dots
// between: "si · ren". Pops up over a word being sounded out.
Rectangle {
    id: root
    property var syllables: []
    property bool shown: false
    // The syllable being said, brighter and bigger than the rest; -1 for none.
    property int active: -1
    property real fontSize: Units.dp(32)
    readonly property var colors: [KidsStyle.pages[2].color, KidsStyle.pages[3].color, KidsStyle.pages[4].color, KidsStyle.pages[1].color]
    readonly property var fade: Motion.fallback("fast", "effects", Motion.scheme)
    width: row.implicitWidth + Units.dp(36)
    height: row.implicitHeight + Units.dp(18)
    radius: height / 2
    color: KidsStyle.card
    border.width: Units.dp(3)
    border.color: KidsStyle.focus
    visible: opacity > 0
    opacity: shown ? 1 : 0
    scale: shown ? 1 : 0.6
    transformOrigin: Item.Bottom
    Behavior on opacity { NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
    Behavior on scale {
        enabled: !Motion.reducedMotion
        SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping * 0.6; epsilon: 0.001 }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Units.dp(6)
        Repeater {
            model: root.syllables
            delegate: Row {
                required property string modelData
                required property int index
                spacing: Units.dp(6)
                Text {
                    visible: index > 0
                    text: "·"
                    font.family: KidsStyle.family
                    font.pixelSize: root.fontSize
                    font.weight: Font.Bold
                    color: KidsStyle.inkSoft
                }
                Text {
                    text: modelData
                    font.family: KidsStyle.family
                    font.pixelSize: root.fontSize
                    font.weight: Font.Bold
                    color: root.colors[index % root.colors.length]
                    opacity: root.active < 0 || root.active === index ? 1 : 0.4
                    scale: root.active === index ? 1.18 : 1
                    Behavior on opacity { NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
                    Behavior on scale {
                        enabled: !Motion.reducedMotion
                        SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping * 0.6; epsilon: 0.001 }
                    }
                }
            }
        }
    }
    // A little tail pointing down at the word.
    Rectangle {
        width: Units.dp(16); height: width
        rotation: 45
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.bottom
        color: KidsStyle.card
        border.width: Units.dp(3)
        border.color: KidsStyle.focus
        z: -1
    }
}
