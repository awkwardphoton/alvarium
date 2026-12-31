import QtQuick

// Muse's live call video, from the JPEG frame the gadget keeps up to date
// (MuseCall.videoFrames). Two images take turns: the next frame loads into
// the hidden one and takes over once it's ready, so a frame never shows
// half loaded. `live` turns true with the first frame.
Item {
    id: root
    property string source: ""
    property bool running: true
    property int fillMode: Image.PreserveAspectCrop
    readonly property bool live: shown !== null
    property Image shown: null
    property int count: 0

    function next() {
        const back = shown === first ? second : first;
        if (back.status === Image.Loading) return;
        back.source = "file://" + source + "?" + (++count);
    }
    onSourceChanged: { shown = null; first.source = ""; second.source = ""; }

    Image {
        id: first
        anchors.fill: parent
        fillMode: root.fillMode
        asynchronous: true
        cache: false
        smooth: true
        visible: root.shown === first
        onStatusChanged: if (status === Image.Ready) root.shown = first
    }
    Image {
        id: second
        anchors.fill: parent
        fillMode: root.fillMode
        asynchronous: true
        cache: false
        smooth: true
        visible: root.shown === second
        onStatusChanged: if (status === Image.Ready) root.shown = second
    }
    // Muse sends 25 frames a second.
    Timer {
        interval: 40
        repeat: true
        running: root.running && root.source.length > 0
        onTriggered: root.next()
    }
}
