import QtQuick
import ".."

// Motion and drag state independent of Popup/PanelWindow hosting.
QtObject {
    id: root
    property real travel: Units.dp(720)
    property real sheetHeight: travel
    property real offset: travel
    property bool targetOpen: false
    property bool dragging: false
    property bool closing: false
    property real dragStart: 0
    readonly property real exposure: Math.max(0,Math.min(1,1-offset/Math.max(1,travel)))
    readonly property bool moving: settle.running || exit.running
    signal dismissed()
    function stop() { settle.stop(); exit.stop(); }
    function open() {
        const wasClosed=!targetOpen && !moving && !dragging;
        stop();closing=false;dragging=false;targetOpen=true;
        if(wasClosed)offset=travel;
        settleTo(0);
    }
    function settleTo(value) {
        if(Motion.reducedMotion) {offset=value;return;}
        settle.to=value;settle.restart();
    }
    function close() {
        if(closing)return;
        stop();dragging=false;targetOpen=false;closing=true;
        if(Motion.reducedMotion) {offset=travel;closing=false;dismissed();return;}
        exit.to=travel;exit.restart();
    }
    function beginDrag() {
        if(closing || !targetOpen)return;
        stop();dragStart=Math.max(0,offset);dragging=true;
    }
    function drag(translation) {
        if(dragging)offset=Math.min(travel,Math.max(0,dragStart+translation));
    }
    function release(velocity, canceled) {
        if(!dragging)return;
        dragging=false;
        const distance=Math.max(Units.dp(64),sheetHeight*0.2);
        if(!canceled && (offset>=distance || (offset>Units.dp(12) && velocity>Units.dp(900))))close();
        else settleTo(0);
    }
    function reset() {stop();dragging=false;closing=false;targetOpen=false;offset=travel;}
    property SpringAnimation settle: SpringAnimation {
        target:root;property:"offset"
        spring:Motion.qtSpring(Motion.springDefaultSpatialStiffness)
        damping:Motion.springDefaultSpatialDamping
        epsilon:0.1
    }
    property NumberAnimation exit: NumberAnimation {
        target:root;property:"offset"
        duration:Motion.duration(Motion.durationShort4)
        easing.type:Easing.BezierSpline
        easing.bezierCurve:Motion.easingEmphasizedAccelerate
        onFinished:{root.closing=false;root.dismissed();}
    }
}
