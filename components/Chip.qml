import ".."
import "../modules/bar" as Bar
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Controls.impl as ControlsImpl
import QtQuick.Effects

Controls.Button {
    id: root
    // The Alvarium click, unless turned off in Settings.
    onClicked: SystemSounds.click()

    property string variant: "assist" // assist, filter, input, suggestion
    property bool elevated: false
    property string symbol: ""
    property url iconSource: ""
    property url avatarSource: ""
    property bool removable: variant === "input"
    property real iconSize: Units.dp(18)
    property bool dragged: false
    property color leadingIconColor: enabled && variant === "assist" ? Theme.primary : textColor
    property real iconTextSpacing: Units.dp(8)
    readonly property bool hasAvatar: avatarSource.toString().length > 0
    readonly property bool hasIcon: symbol.length > 0 || iconSource.toString().length > 0 || (variant === "filter" && checked)
    property color backgroundColor: !enabled ? (elevated ? Qt.rgba(Theme.onSurface.r, Theme.onSurface.g, Theme.onSurface.b, 0.12) : "transparent") : checked ? Theme.secondaryContainer : elevated ? Theme.surfaceContainerLow : "transparent"
    property color textColor: !enabled ? Qt.rgba(Theme.onSurface.r, Theme.onSurface.g, Theme.onSurface.b, 0.38) : checked ? Theme.onSecondaryContainer : variant === "assist" ? Theme.onSurface : Theme.onSurfaceVariant
    property real cornerRadius: Units.dp(8)

    signal removed()

    checkable: variant === "filter" || variant === "input"
    implicitWidth: implicitContentWidth + leftPadding + rightPadding
    implicitHeight: Units.dp(48)
    topInset: (height - Units.dp(32)) / 2
    bottomInset: topInset
    leftPadding: Units.dp(hasAvatar ? 4 : hasIcon ? 8 : 16)
    rightPadding: Units.dp(removable || hasIcon || hasAvatar ? 8 : 16)
    topPadding: 0
    bottomPadding: 0
    font: Typography.label.large.font
    hoverEnabled: true

    Controls.AbstractButton {
        visible: root.removable
        width: Units.dp(48)
        height: width
        x: root.width - root.rightPadding - Units.dp(9) - width / 2
        y: (root.height - height) / 2
        Accessible.name: "Remove " + root.text
        onClicked: root.removed()
    }

    background: Rectangle {
        radius: root.cornerRadius
        color: root.backgroundColor
        border.width: !root.elevated && !root.checked ? Units.dp(1) : 0
        border.color: root.enabled ? ((root.variant === "assist" || root.variant === "suggestion") ? Theme.outline : Theme.outlineVariant) : Qt.rgba(Theme.onSurface.r, Theme.onSurface.g, Theme.onSurface.b, 0.12)

        Bar.SurfaceElevation {
            anchors.fill: parent
            z: -1
            visible: root.elevated && root.enabled
            level: root.hovered ? 2 : 1
            radius: root.cornerRadius
        }

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: root.textColor
            opacity: root.enabled && root.dragged ? StateLayer.dragged : StateLayer.opacityFor(root.enabled, root.down, root.visualFocus, root.hovered)
        }

        FocusRing { targetRadius: parent.radius; shown: root.visualFocus }

    }

    contentItem: Item {
        implicitWidth: row.implicitWidth
        implicitHeight: Units.dp(32)

        Row {
            id: row

            anchors.centerIn: parent
            spacing: root.iconTextSpacing

            Image {
                id: avatar

                visible: root.hasAvatar
                source: root.avatarSource
                width: Units.dp(24)
                height: width
                fillMode: Image.PreserveAspectCrop
                anchors.verticalCenter: parent.verticalCenter
                layer.enabled: true

                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: avatarMask
                }

            }

            Rectangle {
                id: avatarMask

                visible: false
                width: Units.dp(24)
                height: width
                radius: width / 2
                layer.enabled: true
            }

            MaterialIcon {
                visible: root.hasIcon && (root.symbol.length > 0 || root.variant === "filter" && root.checked)
                icon: root.variant === "filter" && root.checked ? "check" : root.symbol
                iconSize: root.iconSize
                color: root.leadingIconColor
                anchors.verticalCenter: parent.verticalCenter
            }

            ControlsImpl.ColorImage {
                visible: root.hasIcon && root.iconSource.toString().length > 0 && !(root.variant === "filter" && root.checked)
                source: root.iconSource
                width: root.iconSize
                height: width
                color: root.textColor
                fillMode: Image.PreserveAspectFit
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                text: root.text
                font: root.font
                color: root.leadingIconColor
                anchors.verticalCenter: parent.verticalCenter
            }

            MaterialIcon {
                visible: root.removable
                icon: "close"
                iconSize: Units.dp(18)
                color: root.textColor
                anchors.verticalCenter: parent.verticalCenter
            }

        }

    }

}
