import QtQuick
import "../.."
import "../../components" as UI

// The card beside a tapped word: the word split into coloured syllables,
// then hear it, sound it out a part at a time, or hear its whole sentence.
Rectangle {
    id: root
    required property var reader
    property var word: null
    property bool shown: false
    // Keeps showing the last word while fading out.
    property var lastWord: null
    onWordChanged: if (word) lastWord = word
    readonly property color accent: KidsStyle.pages[2].color
    readonly property var fade: Motion.fallback("fast", "effects", Motion.scheme)
    width: Math.max(Units.dp(132), column.implicitWidth + Units.dp(28))
    height: column.implicitHeight + Units.dp(28)
    radius: Units.dp(32)
    color: KidsStyle.card
    border.width: 1
    border.color: "#1A1E1B33"
    z: 5
    visible: opacity > 0
    opacity: shown ? 1 : 0
    scale: shown ? 1 : 0.8
    Behavior on opacity { NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
    Behavior on scale {
        enabled: !Motion.reducedMotion
        SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping * 0.7; epsilon: 0.001 }
    }
    Behavior on x {
        enabled: !Motion.reducedMotion && root.shown
        SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping; epsilon: 0.5 }
    }
    Behavior on y {
        enabled: !Motion.reducedMotion && root.shown
        SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping; epsilon: 0.5 }
    }
    // Swallows taps, so tapping the card doesn't reach the page behind.
    MouseArea { anchors.fill: parent }

    Column {
        id: column
        anchors.centerIn: parent
        spacing: Units.dp(6)

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Units.dp(8)
            bottomPadding: Units.dp(6)
            Repeater {
                model: root.lastWord?.syl ?? []
                delegate: Text {
                    required property string modelData
                    required property int index
                    text: (index > 0 ? "· " : "") + modelData
                    font.family: KidsStyle.family
                    font.pixelSize: Units.dp(30)
                    font.weight: Font.Bold
                    color: [KidsStyle.pages[2].color, KidsStyle.pages[3].color, KidsStyle.pages[4].color, KidsStyle.pages[1].color][index % 4]
                }
            }
        }
        Repeater {
            model: [
                {symbol: "volume_up", label: "Hear it", action: "word"},
                {symbol: "abc", label: "Sound out", action: "sound"},
                {symbol: "record_voice_over", label: "Sentence", action: "sentence"}
            ]
            delegate: Item {
                id: action
                required property var modelData
                anchors.horizontalCenter: parent.horizontalCenter
                width: Units.dp(104)
                height: Units.dp(78)
                Accessible.role: Accessible.Button
                Accessible.name: modelData.label
                Rectangle {
                    anchors.fill: parent
                    radius: Units.dp(22)
                    color: press.pressed ? KidsStyle.pages[2].soft : press.containsMouse ? "#0D1E1B33" : "transparent"
                    scale: press.pressed ? 0.92 : 1
                    Behavior on color { ColorAnimation { duration: root.fade.duration } }
                    Behavior on scale {
                        enabled: !Motion.reducedMotion
                        SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping; epsilon: 0.001 }
                    }
                }
                Column {
                    anchors.centerIn: parent
                    spacing: Units.dp(2)
                    UI.MaterialIcon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        icon: action.modelData.symbol
                        iconSize: Units.dp(34)
                        fill: 1
                        color: root.accent
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: action.modelData.label
                        font.family: KidsStyle.family
                        font.pixelSize: Units.dp(15)
                        font.weight: Font.DemiBold
                        color: KidsStyle.ink
                    }
                }
                MouseArea {
                    id: press
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.reader.wordAction(action.modelData.action)
                }
            }
        }
    }
}
