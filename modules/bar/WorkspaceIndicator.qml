import QtQuick
import "../.."
import "../../components" as UI

Item {
    id: root
    property bool current: false
    property bool scratchpad: false
    property string label: ""
    property string accessibleName: label
    // Connected button groups pass their outer/inner corners; standalone and active indicators are pills.
    property real leftCorner: height / 2
    property real rightCorner: height / 2
    readonly property real leftRadius: current ? height / 2 : Math.min(height / 2, leftCorner)
    readonly property real rightRadius: current ? height / 2 : Math.min(height / 2, rightCorner)
    property color containerColor: current
        ? (scratchpad ? Colors.secondaryContainer : Colors.primaryContainer)
        : Colors.surfaceContainerLow
    readonly property color foregroundColor: current
        ? (scratchpad ? Colors.onSecondaryContainer : Colors.onPrimaryContainer)
        : Colors.onSurfaceVariant
    property real stateOpacity: pointer.pressed ? StateLayer.pressed
        : pointer.containsMouse ? StateLayer.hovered : root.activeFocus ? StateLayer.focused : 0
    signal activated()
    implicitWidth: current ? Units.dp(64) : Units.pinnedAppSize
    implicitHeight: Units.pinnedAppSize
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: root.accessibleName
    Accessible.checkable: true
    Accessible.checked: current
    Accessible.onPressAction: activated()
    Keys.onReturnPressed: activated()
    Keys.onEnterPressed: activated()
    Keys.onSpacePressed: activated()
    Behavior on containerColor {
        enabled: !Motion.reducedMotion
        ColorAnimation {duration:Motion.duration(Motion.durationShort4);easing.type:Easing.BezierSpline;easing.bezierCurve:Motion.easingStandard}
    }
    Behavior on stateOpacity {
        enabled: !Motion.reducedMotion
        NumberAnimation {duration:Motion.duration(Motion.durationShort4);easing.type:Easing.BezierSpline;easing.bezierCurve:Motion.easingStandard}
    }
    Behavior on implicitWidth {
        enabled: !Motion.reducedMotion
        SpringAnimation {
            spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness)
            damping: Motion.springDefaultSpatialDamping
            epsilon: 0.01
        }
    }
    Rectangle {
        id: container
        anchors.fill: parent
        topLeftRadius: root.leftRadius
        bottomLeftRadius: root.leftRadius
        topRightRadius: root.rightRadius
        bottomRightRadius: root.rightRadius
        Behavior on topLeftRadius { enabled: !Motion.reducedMotion; SpringAnimation {spring:Motion.qtSpring(Motion.springFastSpatialStiffness);damping:Motion.springFastSpatialDamping;epsilon:0.01} }
        Behavior on bottomLeftRadius { enabled: !Motion.reducedMotion; SpringAnimation {spring:Motion.qtSpring(Motion.springFastSpatialStiffness);damping:Motion.springFastSpatialDamping;epsilon:0.01} }
        Behavior on topRightRadius { enabled: !Motion.reducedMotion; SpringAnimation {spring:Motion.qtSpring(Motion.springFastSpatialStiffness);damping:Motion.springFastSpatialDamping;epsilon:0.01} }
        Behavior on bottomRightRadius { enabled: !Motion.reducedMotion; SpringAnimation {spring:Motion.qtSpring(Motion.springFastSpatialStiffness);damping:Motion.springFastSpatialDamping;epsilon:0.01} }
        color: Qt.tint(root.containerColor, Qt.alpha(Colors.onSurface, root.stateOpacity))
    }
    UI.TypeText {
        anchors.centerIn:parent
        visible:!root.scratchpad
        text:root.label
        color:root.foregroundColor
        typescale:Typography.title.medium
    }
    UI.MaterialIcon {
        anchors.centerIn:parent
        visible:root.scratchpad
        icon:"sticky_note"
        iconSize:Units.dp(24)
        color:root.foregroundColor
    }
    MouseArea {
        id:pointer
        anchors.fill:parent
        hoverEnabled:true
        cursorShape:Qt.PointingHandCursor
        onClicked:root.activated()
    }
}
