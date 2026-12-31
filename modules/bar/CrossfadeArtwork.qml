import QtQuick
import "../.."

Item {
    id: root
    property url source: ""
    property int fillMode: Image.PreserveAspectCrop
    property size sourceSize: Qt.size(0, 0)
    readonly property bool hasArtwork: current.status === Image.Ready || (transitioning && next.status === Image.Ready)
    property int front: 0
    readonly property var current: front === 0 ? first : second
    readonly property var next: front === 0 ? second : first
    property bool transitioning: false
    property real mix: 0

    function loadArtwork() {
        if (transitioning || String(current.source) === String(source)) return;
        next.source = source;
        if (!String(source) || next.status === Image.Ready) beginFade();
    }
    function beginFade() {
        if (transitioning || String(next.source) !== String(source)) return;
        transitioning = true;
        mix = 0;
        fade.start();
    }
    onSourceChanged: loadArtwork()
    Component.onCompleted: loadArtwork()
    NumberAnimation {
        id: fade
        target: root
        property: "mix"
        to: 1
        duration: Motion.duration(Motion.durationShort3)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.easingStandard
        onFinished: {
            root.front = 1 - root.front;
            root.transitioning = false;
            root.mix = 0;
            root.next.source = "";
            root.loadArtwork();
        }
    }
    Image {
        id: first
        anchors.fill: parent
        asynchronous: true
        fillMode: root.fillMode
        sourceSize: root.sourceSize
        opacity: root.front === 0 ? 1 - root.mix : root.transitioning ? root.mix : 0
        onStatusChanged: if (status === Image.Ready && root.next === first) root.beginFade()
    }
    Image {
        id: second
        anchors.fill: parent
        asynchronous: true
        fillMode: root.fillMode
        sourceSize: root.sourceSize
        opacity: root.front === 1 ? 1 - root.mix : root.transitioning ? root.mix : 0
        onStatusChanged: if (status === Image.Ready && root.next === second) root.beginFade()
    }
}
