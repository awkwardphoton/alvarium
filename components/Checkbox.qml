import ".."
import QtQuick
import QtQuick.Controls as Controls

Controls.CheckBox {
    id: root
    // Alvarium's switch-on and switch-off sounds, unless turned off in Settings.
    onToggled: SystemSounds.toggled(checked)

    property bool error: false
    readonly property color ink: !enabled ? Qt.rgba(Theme.onSurface.r, Theme.onSurface.g, Theme.onSurface.b, 0.38) : error ? Theme.error : checkState !== Qt.Unchecked ? Theme.primary : Theme.onSurfaceVariant

    implicitWidth: Math.max(Units.dp(48), implicitContentWidth + Units.dp(64))
    implicitHeight: Math.max(Units.dp(48), implicitContentHeight + Units.dp(16))
    spacing: Spacing.space200
    padding: Units.dp(12)
    leftPadding: Units.dp(mirrored ? 12 : 48)
    rightPadding: Units.dp(mirrored ? 48 : 12)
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
            width: Units.dp(18)
            height: width
            radius: Units.dp(2)
            color: root.checkState === Qt.Unchecked ? "transparent" : root.ink
            border.width: Units.dp(2)
            border.color: root.ink

            MaterialIcon {
                anchors.centerIn: parent
                icon: root.checkState === Qt.PartiallyChecked ? "remove" : "check"
                visible: root.checkState !== Qt.Unchecked
                iconSize: Units.dp(18)
                color: root.enabled ? (root.error ? Theme.onError : Theme.onPrimary) : Theme.surface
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
