import QtQuick
import "../.."
import "../../components" as UI

// Shown in the top bar while keep awake (IdleControl) is on. Click to turn it off.
Item {
    id: root
    property color foregroundColor: Colors.lightBackground
    readonly property bool on: IdleControl.keepAwake
    readonly property bool hovered: hover.hovered
    visible: implicitWidth > 0
    implicitWidth: on ? Units.md.sys.shape.corner.largeIncreased : 0
    implicitHeight: Units.md.sys.shape.corner.largeIncreased
    clip: true
    Behavior on implicitWidth {
        enabled: !Motion.reducedMotion
        NumberAnimation {
            duration: Motion.duration(Motion.durationMedium2)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingStandard
        }
    }

    UI.Reveal {
        anchors.centerIn: parent
        width: Units.trayIconSize
        height: width
        shown: root.on
        hiddenScale: 0.6
        speed: "fast"
        UI.MaterialIcon {
            objectName: "keepAwakeIcon"
            layer.enabled: true
            layer.effect: TopBarElevation {}
            anchors.fill: parent
            icon: "coffee"
            iconSize: Units.trayIconSize
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: root.foregroundColor
        }
    }
    activeFocusOnTab: root.on
    Keys.onReturnPressed: IdleControl.setKeepAwake(false)
    Keys.onSpacePressed: IdleControl.setKeepAwake(false)
    Accessible.role: Accessible.Button
    Accessible.name: "Keep awake is on. Turn off"
    Accessible.onPressAction: IdleControl.setKeepAwake(false)
    MouseArea {
        anchors.fill: parent
        enabled: root.on
        cursorShape: Qt.PointingHandCursor
        onClicked: IdleControl.setKeepAwake(false)
    }
    HoverHandler { id: hover; blocking: false }
    StyledToolTip {
        topBar: true
        visible: root.visible && hover.hovered
        text: "Keep awake is on · click to turn off"
    }
}
