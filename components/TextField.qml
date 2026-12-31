import ".."
import QtQuick
import QtQuick.Controls as Controls

Controls.TextField {
    id: root

    property string variant: "outlined" // outlined, filled
    property string label: ""
    property string supportingText: ""
    property bool error: false
    property int maximumCharacters: -1
    property bool showCounter: maximumCharacters >= 0
    property string leadingIcon: ""
    property string trailingIcon: error ? "error" : ""
    readonly property bool floating: activeFocus || text.length > 0
    readonly property real supportingHeight: supportingText.length || showCounter ? Math.max(Units.dp(20), supporting.implicitHeight + Units.dp(4)) : 0
    readonly property color stateColor: !enabled ? Qt.rgba(Theme.onSurface.r, Theme.onSurface.g, Theme.onSurface.b, 0.38) : error ? Theme.error : activeFocus ? Theme.primary : Theme.onSurfaceVariant

    signal trailingClicked()

    implicitWidth: Theme.controlWidth
    implicitHeight: Units.dp(56) + supportingHeight
    leftPadding: Units.dp(leadingIcon.length ? 52 : 16)
    rightPadding: Units.dp(trailingIcon.length ? 52 : 16)
    topPadding: variant === "filled" && label.length ? Units.dp(24) : Units.dp(16)
    bottomPadding: supportingHeight + Units.dp(variant === "filled" && label.length ? 8 : 16)
    maximumLength: maximumCharacters >= 0 ? maximumCharacters : 32767
    font: Typography.body.large.font
    color: enabled ? Theme.onSurface : stateColor
    placeholderTextColor: label.length && !floating ? "transparent" : Theme.onSurfaceVariant
    selectionColor: Theme.primary
    selectedTextColor: Theme.onPrimary
    hoverEnabled: true
    Accessible.name: label.length ? label : placeholderText
    Accessible.description: supportingText

    Rectangle {
        visible: root.label.length > 0
        x: root.leftPadding - Units.dp(4)
        y: root.variant === "filled" ? Units.dp(root.floating ? 8 : 18) : root.floating ? -Units.dp(8) : Units.dp(18)
        width: caption.implicitWidth + Units.dp(8)
        height: caption.implicitHeight
        color: root.variant === "outlined" && root.floating ? Theme.surface : "transparent"

        TypeText {
            id: caption

            anchors.centerIn: parent
            text: root.label
            typescale: root.floating ? Typography.body.small : Typography.body.large
            color: root.stateColor
        }

        Behavior on y {
            enabled: !Motion.reducedMotion
            NumberAnimation {
                duration: Motion.duration(Motion.durationShort3)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.easingStandard
            }

        }

    }

    MaterialIcon {
        x: Units.dp(12)
        y: (Units.dp(56) - height) / 2
        icon: root.leadingIcon
        visible: icon.length > 0
        iconSize: Units.dp(24)
        color: root.enabled ? Theme.onSurfaceVariant : root.stateColor
    }

    AppBarIconButton {
        x: root.width - width
        y: Units.dp(4)
        symbol: root.trailingIcon
        visible: symbol.length > 0
        iconColor: root.error ? root.stateColor : Theme.onSurfaceVariant
        accessibleName: root.error ? "Field error" : "Field action"
        focusPolicy: root.error ? Qt.NoFocus : Qt.StrongFocus
        Accessible.ignored: root.error
        onClicked: root.trailingClicked()
    }

    TypeText {
        id: supporting

        visible: root.supportingText.length > 0
        x: Units.dp(16)
        y: Units.dp(60)
        width: Math.max(0, root.width - Units.dp(32) - (counter.visible ? counter.width + Units.dp(16) : 0))
        text: root.supportingText
        typescale: Typography.body.small
        color: !root.enabled || root.error ? root.stateColor : Theme.onSurfaceVariant
        wrapMode: Text.Wrap
    }

    TypeText {
        id: counter

        visible: root.showCounter
        x: root.width - width - Units.dp(16)
        y: Units.dp(60)
        text: root.text.length + (root.maximumCharacters >= 0 ? "/" + root.maximumCharacters : "")
        typescale: Typography.body.small
        color: root.stateColor
    }

    background: Rectangle {
        height: Units.dp(56)
        topLeftRadius: Units.dp(4)
        topRightRadius: Units.dp(4)
        bottomLeftRadius: root.variant === "filled" ? 0 : Units.dp(4)
        bottomRightRadius: bottomLeftRadius
        color: root.variant === "filled" ? (root.enabled ? Theme.surfaceContainerHighest : Qt.rgba(Theme.onSurface.r, Theme.onSurface.g, Theme.onSurface.b, 0.04)) : Theme.surface
        border.width: root.variant === "outlined" ? Units.dp(root.activeFocus ? 2 : 1) : 0
        border.color: root.enabled ? root.error || root.activeFocus ? root.stateColor : root.hovered ? Theme.onSurface : Theme.outline : Qt.rgba(Theme.onSurface.r, Theme.onSurface.g, Theme.onSurface.b, 0.12)

        Rectangle {
            visible: root.variant === "filled"
            anchors.bottom: parent.bottom
            width: parent.width
            height: Units.dp(root.activeFocus ? 2 : 1)
            color: root.stateColor
        }

    }

}
