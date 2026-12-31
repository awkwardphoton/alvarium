import QtQuick
import QtQuick.Effects
import ".."

// A wallpaper that changes the way awww does: the new image grows in a circle
// from the top-right corner, on the same tokens as scripts/random-wallpaper
// (durationExtraLong4 on the standard curve). The first image appears as is.
Item {
    id: root
    property url source
    property int fillMode: Image.PreserveAspectCrop
    // 0 to 1 while a new wallpaper grows in over the current one.
    property real reveal: 1
    property int front: 0
    readonly property var images: [first, second]
    readonly property real radius: reveal * Math.hypot(width, height)

    function show(url) {
        const current = images[front], incoming = images[1 - front];
        if (current.source == url && incoming.source == "") return;
        growth.stop();
        if (current.source == "" || current.status !== Image.Ready) {
            current.source = url;
            return;
        }
        reveal = 0;
        incoming.source = url;
        if (incoming.status === Image.Ready) growth.restart();
    }
    onSourceChanged: show(source)
    Component.onCompleted: show(source)

    NumberAnimation {
        id: growth
        target: root; property: "reveal"; from: 0; to: 1
        duration: Motion.duration(Motion.durationExtraLong4)
        easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard
        onFinished: {
            const previous = root.images[root.front];
            root.front = 1 - root.front;
            previous.source = "";
        }
    }

    Image {
        id: first
        readonly property bool incoming: root.front === 1
        anchors.fill: parent
        fillMode: root.fillMode
        sourceSize: Qt.size(root.width, root.height)
        asynchronous: true
        z: incoming ? 1 : 0
        visible: source != "" && (!incoming || root.reveal > 0)
        onStatusChanged: if (incoming && status === Image.Ready && root.reveal === 0) growth.restart()
        layer.enabled: incoming && root.reveal < 1
        layer.effect: MultiEffect { maskEnabled: true; maskSource: mask; maskThresholdMin: 0.5; maskSpreadAtMin: 0.5 }
    }
    Image {
        id: second
        readonly property bool incoming: root.front === 0
        anchors.fill: parent
        fillMode: root.fillMode
        sourceSize: Qt.size(root.width, root.height)
        asynchronous: true
        z: incoming ? 1 : 0
        visible: source != "" && (!incoming || root.reveal > 0)
        onStatusChanged: if (incoming && status === Image.Ready && root.reveal === 0) growth.restart()
        layer.enabled: incoming && root.reveal < 1
        layer.effect: MultiEffect { maskEnabled: true; maskSource: mask; maskThresholdMin: 0.5; maskSpreadAtMin: 0.5 }
    }

    // The growing circle, centred on the top-right corner.
    Item {
        id: mask
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Rectangle {
            width: root.radius * 2; height: width; radius: width / 2
            x: root.width - root.radius; y: -root.radius
            color: "white"
            antialiasing: true
        }
    }
}
