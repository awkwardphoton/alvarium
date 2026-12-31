import QtQuick
import QtQuick.Effects
import "styles"

// Stacked hours and minutes over the wallpaper, shared by the lock screen, the
// login screens and the settings preview: white on dark wallpapers, a dark
// palette tone on light ones (see WallpaperTone).
Item {
    id: root
    property date date: new Date()
    property real sizeScale: 2
    property font clockFont: Typography.display.large.font
    // A Pixel clock style from ClockFont; missing fonts fall back to clockFont.
    property string clockStyle: "flex"
    // Shader effects need a hardware scene graph.
    property bool effects: GraphicsInfo.api !== GraphicsInfo.Software
    readonly property alias resolvedFamily: resolver.family
    readonly property alias styleAvailable: resolver.available
    readonly property real pixelSize: clockFont.pixelSize * sizeScale
    // Set when the wallpaper behind the clock is light.
    property bool onLight: false
    // Text color for anything sitting with the clock, such as the date.
    property color ink: onLight ? Theme.onPrimaryFixed : "white"
    property color accentInk: onLight ? Theme.onPrimaryFixedVariant : Theme.primaryFixed
    property color shadowInk: onLight ? "white" : "black"
    property real shadowStrength: onLight ? 0.28 : 0.35
    Behavior on ink { ColorAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingDefaultEffects } }
    Behavior on accentInk { ColorAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingDefaultEffects } }
    Behavior on shadowInk { ColorAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingDefaultEffects } }
    Behavior on shadowStrength { NumberAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingDefaultEffects } }
    implicitWidth: face.implicitWidth
    implicitHeight: face.implicitHeight
    ClockFont { id: resolver; style: root.clockStyle; fallback: root.clockFont.family }
    Column {
        id: face
        // NumOverlap pulls the minutes up into the hours.
        spacing: resolver.overlap ? -root.pixelSize * 0.62 : -Units.dp(16) * root.sizeScale * resolver.lineSpacing
        layer.enabled: root.effects
        // Composite the glyphs once so a single soft shadow sits under both lines.
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: root.shadowInk
            shadowOpacity: root.shadowStrength
            shadowBlur: 1
            blurMax: Units.dp(24)
            shadowVerticalOffset: Units.dp(2)
        }
        Repeater {
            model: ["hh", "mm"]
            Item {
                id: line
                required property int index
                required property string modelData
                readonly property string digits: Qt.formatDateTime(root.date, modelData)
                readonly property font lineFont: Qt.font({family: resolver.family, pixelSize: root.pixelSize,
                    weight: resolver.overlap ? Font.ExtraBold : root.clockFont.weight,
                    italic: root.clockFont.italic, letterSpacing: root.clockFont.letterSpacing,
                    variableAxes: resolver.axes})
                anchors.horizontalCenter: parent.horizontalCenter
                implicitWidth: resolver.overlap ? overlapped.implicitWidth : label.implicitWidth
                implicitHeight: label.implicitHeight
                width: implicitWidth
                height: implicitHeight
                Text {
                    id: label
                    objectName: line.index === 0 ? "lockClockHours" : "lockClockMinutes"
                    visible: !resolver.overlap
                    text: line.digits
                    color: root.ink
                    renderType: Text.NativeRendering
                    font: line.lineFont
                }
                // Separate translucent digits so each overlap stays visible.
                Row {
                    id: overlapped
                    visible: resolver.overlap
                    spacing: -root.pixelSize * 0.08
                    Repeater {
                        model: resolver.overlap ? line.digits.split("") : []
                        Text {
                            required property string modelData
                            text: modelData
                            color: line.index === 0 ? root.ink : root.accentInk
                            opacity: 0.88
                            renderType: Text.NativeRendering
                            font: line.lineFont
                        }
                    }
                }
            }
        }
    }
}
