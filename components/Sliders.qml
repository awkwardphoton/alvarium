import ".."
import QtQuick
import QtQuick.Controls as Controls

FocusScope {
    id: root

    enum Size {
        ExtraSmall,
        Small,
        Medium,
        Large,
        ExtraLarge
    }

    property int orientation: Qt.Horizontal
    readonly property bool vertical: orientation === Qt.Vertical
    property real insetIconRotation: -rotation + (vertical ? 90 : 0)
    property real valueLabelRotation: -rotation + (vertical ? 90 : 0)
    property int focusPolicy: Qt.StrongFocus
    property alias size: control.size
    property alias variant: control.variant
    property alias showLabel: control.showLabel
    property alias animateExternalChanges: control.animateExternalChanges
    property alias steps: control.steps
    property alias first: control.first
    property alias second: control.second
    property alias showStopper: control.showStopper
    property alias stopper: control.stopper
    property alias stopperSnapDistance: control.stopperSnapDistance
    property alias insetIcon: control.insetIcon
    property alias insetIconSize: control.insetIconSize
    property alias insetIconPadding: control.insetIconPadding
    property alias insetIconOnActiveTrack: control.insetIconOnActiveTrack
    property alias insetIconSticky: control.insetIconSticky
    property alias insetIconSwitchDistance: control.insetIconSwitchDistance
    property alias insetIconColor: control.insetIconColor
    property alias from: control.from
    property alias to: control.to
    property alias value: control.value
    property alias stepSize: control.stepSize
    property alias snapMode: control.snapMode
    property alias live: control.live
    property alias pressed: control.pressed
    property alias position: control.position
    property alias visualPosition: control.visualPosition
    property alias handle: control.handle
    property alias background: control.background
    property alias font: control.font
    property alias hovered: control.hovered
    property alias wheelEnabled: control.wheelEnabled
    property alias touchDragThreshold: control.touchDragThreshold
    property alias trackHeight: control.trackHeight
    property alias handleHeight: control.handleHeight
    property alias trackRadius: control.trackRadius
    property alias handleTrackRadius: control.handleTrackRadius
    property alias handleGap: control.handleGap
    property alias centerGap: control.centerGap
    property alias keyboardHandle: control.keyboardHandle
    property alias keyboardMotion: control.keyboardMotion
    property alias hasSteps: control.hasSteps
    property alias insetIconUsesActiveTrack: control.insetIconUsesActiveTrack

    signal moved()

    function animateKeyboardHandle(index) {
        control.animateKeyboardHandle(index);
    }

    function increase() {
        control.increase();
    }

    function decrease() {
        control.decrease();
    }

    function valueAt(position) {
        return control.valueAt(position);
    }

    function snappedValue(value) {
        return control.snappedValue(value);
    }

    implicitWidth: vertical ? control.implicitHeight : control.implicitWidth
    implicitHeight: vertical ? control.implicitWidth : control.implicitHeight
    activeFocusOnTab: enabled && focusPolicy !== Qt.NoFocus
    Accessible.role: Accessible.Slider

    SliderControl {
        id: control
        focus:true

        anchors.centerIn: parent
        width: root.vertical ? root.height : root.width
        height: root.vertical ? root.width : root.height
        rotation: root.vertical ? -90 : 0
        insetIconRotation: root.insetIconRotation
        valueLabelRotation: root.valueLabelRotation
        focusPolicy: root.focusPolicy
        Accessible.name: root.Accessible.name
        onMoved: root.moved()
    }

}
