import QtQuick
import "../.."
import "../../components" as UI

// A big pill along the bottom of the book reader: "Read to me" or "I'll
// read". While on, it fills in, and the listening one shows the
// microphone's level as four bouncing bars.
Item {
    id: root
    property string symbol: ""
    property string label: ""
    property bool active: false
    property bool focused: false
    property bool listening: false
    property real level: 0
    property color accent: KidsStyle.pages[2].color
    // Just the symbol, where the screen is too narrow for words.
    property bool compact: false
    signal clicked()
    readonly property var fade: Motion.fallback("fast", "effects", Motion.scheme)
    implicitWidth: compact ? implicitHeight : content.implicitWidth + Units.dp(48)
    Behavior on implicitWidth {
        enabled: !Motion.reducedMotion
        SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping; epsilon: 0.5 }
    }
    implicitHeight: Units.dp(76)
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.checkable: true
    Accessible.checked: active
    Accessible.onPressAction: clicked()

    Rectangle {
        id: pill
        anchors.fill: parent
        radius: height / 2
        color: root.active ? KidsStyle.night : KidsStyle.card
        border.width: root.active ? Units.dp(3) : 0
        border.color: root.accent
        scale: tap.pressed ? 0.92 : tap.containsMouse ? 1.04 : 1
        Behavior on color { ColorAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
        Behavior on scale {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping; epsilon: 0.001 }
        }

        Row {
            id: content
            anchors.centerIn: parent
            spacing: Units.dp(12)
            Item {
                anchors.verticalCenter: parent.verticalCenter
                width: Units.dp(40); height: Units.dp(40)
                UI.MaterialIcon {
                    anchors.centerIn: parent
                    icon: root.symbol
                    iconSize: Units.dp(36)
                    fill: 1
                    color: root.active ? "white" : root.accent
                    opacity: root.listening ? 0 : 1
                    Behavior on opacity { NumberAnimation { duration: root.fade.duration } }
                }
                // The microphone's level.
                Row {
                    anchors.centerIn: parent
                    spacing: Units.dp(4)
                    opacity: root.listening ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: root.fade.duration } }
                    Repeater {
                        model: ["#E0532F", "#FFC83D", "#169A68", "#2462D6"]
                        delegate: Rectangle {
                            required property string modelData
                            required property int index
                            anchors.verticalCenter: parent.verticalCenter
                            width: Units.dp(6)
                            radius: width / 2
                            color: modelData
                            // Middle bars reach higher, and each wobbles a little on its own.
                            readonly property real reach: index === 1 || index === 2 ? 1 : 0.7
                            height: Units.dp(8) + Units.dp(28) * Math.min(1, root.level * reach * (0.8 + 0.4 * Math.abs(Math.sin(index * 2.1 + root.level * 9))))
                            Behavior on height {
                                enabled: !Motion.reducedMotion
                                SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping; epsilon: 0.5 }
                            }
                        }
                    }
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.compact
                text: root.label
                font.family: KidsStyle.family
                font.pixelSize: Units.dp(24)
                font.weight: Font.Bold
                color: root.active ? "white" : KidsStyle.ink
                Behavior on color { ColorAnimation { duration: root.fade.duration } }
            }
        }
        KidsFocusRing { shown: root.focused; itemRadius: pill.radius; gap: Units.dp(4) }
    }
    MouseArea { id: tap; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
