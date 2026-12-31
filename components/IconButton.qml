import ".."
import "../modules/bar" as Bar
import QtQuick
import QtQuick.Controls as Controls

Controls.Button {
    id: root
    // The Alvarium click, unless turned off in Settings.
    onClicked: SystemSounds.click()

    enum Size {
        ExtraSmall,
        Small,
        Medium,
        Large,
        ExtraLarge
    }

    enum Shape {
        Round,
        Square
    }

    property int size: 1
    property int shape: 0
    property string widthStyle: "default" // narrow, default, wide
    property string variant: "filled" // filled, tonal, outlined, standard
    property string symbol: "more_vert"
    property string accessibleName: ""
    readonly property int sizeIndex: Math.max(0, Math.min(4, size))
    readonly property real visualHeight: Units.dp([32, 40, 56, 96, 136][sizeIndex])
    readonly property real iconSize: Units.dp([20, 24, 24, 32, 40][sizeIndex])
    readonly property real visualWidth: Units.dp((widthStyle === "narrow" ? [28, 32, 48, 64, 104] : widthStyle === "wide" ? [40, 52, 72, 128, 184] : [32, 40, 56, 96, 136])[sizeIndex])
    readonly property color containerToken: variant === "standard" ? "transparent" : variant === "outlined" ? (checked ? Theme.inverseSurface : "transparent") : variant === "tonal" ? (checked ? Theme.secondary : Theme.secondaryContainer) : checkable && !checked ? Theme.surfaceContainer : Theme.primary
    property color iconColor: !enabled ? Qt.rgba(Theme.onSurface.r, Theme.onSurface.g, Theme.onSurface.b, 0.38) : variant === "standard" ? (checked ? Theme.primary : Theme.onSurfaceVariant) : variant === "outlined" ? (checked ? Theme.inverseOnSurface : Theme.onSurfaceVariant) : variant === "tonal" ? (checked ? Theme.onSecondary : Theme.onSecondaryContainer) : checkable && !checked ? Theme.onSurfaceVariant : Theme.onPrimary
    readonly property real cornerRadius: down ? Units.dp([8, 8, 12, 16, 16][sizeIndex]) : ((shape === 0) !== checked) ? visualHeight / 2 : Units.dp([12, 12, 16, 28, 28][sizeIndex])

    implicitWidth: Math.max(Units.dp(48), visualWidth)
    implicitHeight: Math.max(Units.dp(48), visualHeight)
    leftInset: (width - visualWidth) / 2
    rightInset: leftInset
    topInset: (height - visualHeight) / 2
    bottomInset: topInset
    padding: 0
    hoverEnabled: true
    Accessible.name: accessibleName.length ? accessibleName : symbol

    Bar.StyledToolTip {
        visible: root.hovered && root.accessibleName.length > 0
        text: root.accessibleName
    }

    background: Rectangle {
        radius: root.cornerRadius
        color: root.enabled ? root.containerToken : root.variant === "standard" || root.variant === "outlined" ? "transparent" : Qt.rgba(Theme.onSurface.r, Theme.onSurface.g, Theme.onSurface.b, 0.12)
        border.width: root.variant === "outlined" && !root.checked ? Units.dp([1, 1, 1, 2, 3][root.sizeIndex]) : 0
        border.color: root.enabled ? Theme.outlineVariant : Qt.rgba(Theme.onSurface.r, Theme.onSurface.g, Theme.onSurface.b, 0.12)

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: root.iconColor
            opacity: StateLayer.opacityFor(root.enabled, root.down, root.visualFocus, root.hovered)
        }

        FocusRing { targetRadius: parent.radius; shown: root.visualFocus }

        Behavior on radius {
            enabled: !Motion.reducedMotion
            SpringAnimation {
                spring: Motion.qtSpring(Motion.springFastSpatialStiffness)
                damping: Motion.springFastSpatialDamping
            }

        }

    }

    contentItem: MaterialIcon {
        icon: root.symbol
        iconSize: root.iconSize
        color: root.iconColor
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

}
