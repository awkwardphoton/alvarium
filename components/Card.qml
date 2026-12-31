import QtQuick
import QtQuick.Layouts
import ".."
import "../modules/bar" as Bar

Rectangle {
    id: root

    property string variant: "filled" // elevated, filled, outlined
    property string label: ""
    property real horizontalPadding: Spacing.space200
    property real verticalPadding: Spacing.space200
    readonly property real recommendedSpacing: Units.dp(8)
    property bool interactive: false
    property bool dragged: false
    property real baseElevation: variant === "elevated" ? 1 : 0
    signal clicked()
    readonly property real elevation: !enabled ? 0 : dragged ? 4 : baseElevation > 0 ? baseElevation + (hover.hovered && interactive ? 1 : 0) : interactive && hover.hovered && variant === "filled" ? 1 : 0
    default property alias content: body.data

    implicitWidth: body.implicitWidth + horizontalPadding * 2
    implicitHeight: body.implicitHeight + verticalPadding * 2
    radius: Units.md.sys.shape.corner.medium
    color: !enabled && variant !== "outlined" ? Qt.rgba(Theme.surface.r,Theme.surface.g,Theme.surface.b,0.38) : variant === "outlined" ? Theme.surface : variant === "elevated" ? Theme.surfaceContainerLow : Theme.surfaceContainerHighest
    border.width: variant === "outlined" ? Units.dp(1) : 0
    border.color: Theme.outlineVariant

    activeFocusOnTab: interactive
    Accessible.role: interactive ? Accessible.Button : Accessible.Grouping
    Accessible.name: label
    Accessible.onPressAction: if (interactive && enabled) clicked()
    Keys.onSpacePressed: if(interactive && enabled) clicked()
    Keys.onReturnPressed: if(interactive && enabled) clicked()
    HoverHandler { id:hover; enabled:root.interactive }
    TapHandler { id:tap; enabled:root.interactive && root.enabled; onTapped:{root.forceActiveFocus();root.clicked();} }
    Rectangle {
        anchors.fill: parent
        z: 1
        radius: root.radius
        color: Theme.onSurface
        opacity: !root.enabled || !root.interactive ? 0 : root.dragged ? StateLayer.dragged : StateLayer.opacityFor(true, tap.pressed, root.activeFocus, hover.hovered)
        Behavior on opacity { enabled: !Motion.reducedMotion; NumberAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: -Units.dp(4)
        z: 2
        radius: root.radius + Units.dp(4)
        color: "transparent"
        border.width: Units.dp(3)
        border.color: Theme.secondary
        visible: root.interactive && root.activeFocus
    }
    Bar.SurfaceElevation {
        anchors.fill: parent
        z: -1
        visible: root.elevation > 0
        level: root.elevation
        radius: root.radius
    }

    ColumnLayout {
        id: body
        anchors.fill: parent
        anchors.leftMargin: root.horizontalPadding
        anchors.rightMargin: root.horizontalPadding
        anchors.topMargin: root.verticalPadding
        anchors.bottomMargin: root.verticalPadding
        spacing: Spacing.space100

        TypeText {
            visible: root.label.length > 0
            Layout.fillWidth: true
            text: root.label
            typescale: Typography.title.medium
            color: Theme.onSurface
            horizontalAlignment: Qt.application.layoutDirection === Qt.RightToLeft ? Text.AlignRight : Text.AlignLeft
            wrapMode: Text.WordWrap
        }
    }
}
