import QtQuick
import "../.."

// One screensaver photo filling the screen, or two portraits side by side, each
// dated bottom left. The album and place show once, bottom left, with "and N
// more" when the photos were taken in other places too. A shaped pair instead
// cuts each portrait to a bun or an upside-down arch on its own colors, and a
// knitted slide lays three photos on a knitted surface as Polaroids.
Item {
    id: root
    property var photos: []
    property bool shaped: false
    readonly property bool shapedLayout: shaped && photos.length === 2
    property bool knit: false
    readonly property bool knitLayout: knit && photos.length === 3
    // Shaped and knitted slides are light, so the text over them is dark.
    readonly property bool lightBackdrop: shapedLayout || knitLayout
    // Space kept clear of the caption on the right, for the time and weather.
    property real trailingInset: 0
    // The color for the time and weather over this slide.
    readonly property color foreground: knitLayout ? (knitView.scheme.on_surface_variant ?? "black")
        : shapedLayout ? (second.scheme.on_secondary_container ?? "black") : "white"
    property bool ready: false
    signal failed()
    function checkReady() {
        if (knitLayout) {
            ready = knitView.ready;
            return;
        }
        if (shapedLayout) {
            ready = first.loaded && second.loaded;
            return;
        }
        let loaded = repeater.count === photos.length && photos.length > 0;
        for (let index = 0; loaded && index < repeater.count; index++) loaded = repeater.itemAt(index)?.loaded ?? false;
        ready = loaded;
    }
    // Each side of a shaped pair is a bun or an upside-down arch, at random.
    readonly property var shapeNames: ["bun", "arch"]
    property string firstShape: "bun"
    property string secondShape: "arch"
    function randomShape() { return shapeNames[Math.floor(Math.random() * shapeNames.length)]; }
    onPhotosChanged: {
        ready = false;
        firstShape = randomShape();
        secondShape = randomShape();
    }

    // The first place, and how many other places the photos were taken.
    function placeText(photos) {
        const places = [...new Set(photos.map(photo => photo.place).filter(Boolean))];
        return places.length > 1 ? places[0] + " and " + (places.length - 1) + " more" : places[0] || "";
    }

    Row {
        anchors.fill: parent
        visible: !root.lightBackdrop
        Repeater {
            id: repeater
            model: root.lightBackdrop ? [] : root.photos
            delegate: Item {
                id: frame
                required property var modelData
                required property int index
                readonly property bool loaded: image.status === Image.Ready
                onLoadedChanged: root.checkReady()
                width: root.width / Math.max(1, root.photos.length)
                height: root.height
                clip: true
                Image {
                    id: image
                    anchors.fill: parent
                    // Google crops album photos to the frame's pixels, so only that much is fetched.
                    readonly property int pixelWidth: Math.max(1, Math.ceil(frame.width * Screen.devicePixelRatio))
                    readonly property int pixelHeight: Math.max(1, Math.ceil(frame.height * Screen.devicePixelRatio))
                    source: frame.modelData.remote ? frame.modelData.source + "=w" + pixelWidth + "-h" + pixelHeight + "-c" : frame.modelData.source
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(pixelWidth, pixelHeight)
                    asynchronous: true
                    cache: false
                    smooth: true
                    onStatusChanged: if (status === Image.Error) root.failed()
                }
                // A soft shade under the captions so white text reads on bright photos.
                Rectangle {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    height: parent.height * 0.4
                    gradient: Gradient {
                        GradientStop { position: 0; color: "transparent" }
                        GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.55) }
                    }
                }
                ScreensaverCaption {
                    anchors { left: parent.left; bottom: parent.bottom; leftMargin: Units.dp(48); bottomMargin: Units.dp(40) }
                    width: Math.max(0, parent.width - Units.dp(96) - (frame.index === root.photos.length - 1 ? root.trailingInset : 0))
                    date: frame.modelData.date || ""
                    // The first photo carries the album and places for the whole slide.
                    album: frame.index === 0 ? frame.modelData.album || "" : ""
                    place: frame.index === 0 ? root.placeText(root.photos) : ""
                }
            }
        }
    }

    Row {
        anchors.fill: parent
        visible: root.shapedLayout
        ScreensaverShapedPhoto {
            id: first
            width: parent.width / 2
            height: parent.height
            photo: root.shapedLayout ? root.photos[0] : ({})
            shape: root.firstShape
            flipped: shape === "arch"
            onLoadedChanged: root.checkReady()
            onFailed: root.failed()
        }
        ScreensaverShapedPhoto {
            id: second
            width: parent.width / 2
            height: parent.height
            photo: root.shapedLayout ? root.photos[1] : ({})
            shape: root.secondShape
            flipped: shape === "arch"
            chipAtTop: true
            onLoadedChanged: root.checkReady()
            onFailed: root.failed()
        }
    }
    ScreensaverKnitView {
        id: knitView
        anchors.fill: parent
        visible: root.knitLayout
        photos: root.knitLayout ? root.photos : []
        onReadyChanged: root.checkReady()
        onFailed: root.failed()
    }
    // Lands the Polaroids as the slide appears.
    function enter() { if (knitLayout) knitView.enter(); }
    // The dates are on the chips or prints, so the caption keeps the album and places.
    ScreensaverCaption {
        visible: root.lightBackdrop
        anchors { left: parent.left; bottom: parent.bottom; leftMargin: Units.dp(48); bottomMargin: Units.dp(40) }
        width: Math.max(0, root.width - Units.dp(96) - root.trailingInset)
        album: root.lightBackdrop ? root.photos[0].album || "" : ""
        place: root.lightBackdrop ? root.placeText(root.photos) : ""
        color: root.knitLayout ? (knitView.scheme.on_surface_variant ?? "black") : (first.scheme.on_secondary_container ?? "black")
    }
}
