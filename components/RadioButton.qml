import ".."
import QtQuick
import QtQuick.Controls as Controls

Controls.RadioButton {
    id: root
    // The Alvarium click, unless turned off in Settings.
    onClicked: SystemSounds.click()

    readonly property color ink: !enabled ? Qt.rgba(Theme.onSurface.r, Theme.onSurface.g, Theme.onSurface.b, 0.38) : checked ? Theme.primary : Theme.onSurfaceVariant

    implicitWidth: Math.max(Units.dp(48), implicitContentWidth + Units.dp(64))
    implicitHeight: Math.max(Units.dp(48), implicitContentHeight + Units.dp(16))
    padding: Units.dp(12)
    leftPadding: Units.dp(mirrored ? 12 : 48)
    rightPadding: Units.dp(mirrored ? 48 : 12)
    spacing: Spacing.space200
    hoverEnabled: true
    font: Typography.body.large.font

    indicator: Item {
        x: root.mirrored ? root.width - width : 0
        y: (root.height - height) / 2
        width: Units.dp(48)
        height: width

        Rectangle {
            id: stateLayer
            anchors.centerIn: parent
            width: Units.dp(40)
            height: width
            radius: width / 2
            color: root.ink
            opacity: StateLayer.opacityFor(root.enabled, root.down, root.visualFocus, root.hovered)
        }

        FocusRing { anchors.fill: stateLayer; targetRadius: stateLayer.radius; shown: root.visualFocus }

        Rectangle {
            anchors.centerIn: parent
            width: Units.dp(20)
            height: width
            radius: width / 2
            color: "transparent"
            border.width: Units.dp(2)
            border.color: root.ink

            Rectangle {
                anchors.centerIn: parent
                width: root.checked ? Units.dp(10) : 0
                height: width
                radius: width / 2
                color: root.ink

                Behavior on width {
                    enabled: !Motion.reducedMotion
                    NumberAnimation {
                        duration: Motion.duration(Motion.durationShort2)
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Motion.easingStandard
                    }

                }

            }

        }

    }

    contentItem: Text {
        text: root.text
        font: root.font
        color: root.enabled ? Theme.onSurface : root.ink
        verticalAlignment: Text.AlignVCenter
        wrapMode: Text.Wrap
    }

}
