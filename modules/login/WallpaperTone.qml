import QtQuick

// Measures how light a wallpaper is behind a region of the screen, so text
// drawn there can switch from white to a dark palette tone. The wallpaper is
// decoded small and cropped the way Image.PreserveAspectCrop fills the scene.
Item {
    id: root
    property url source: ""
    // Scene size the wallpaper fills, for the crop.
    property real sceneWidth: 16
    property real sceneHeight: 9
    // Region to sample, in normalised scene coordinates.
    property rect region: Qt.rect(0.3, 0.25, 0.4, 0.5)
    // Mean relative luminance (0 to 1) behind the region; -1 until measured.
    readonly property real luminance: canvas.luminance
    // Above this, dark text has more contrast than white with a shadow.
    property real threshold: 0.4
    readonly property bool light: luminance > threshold
    // Hidden by opacity: an invisible Canvas never paints.
    opacity: 0
    enabled: false
    // A small decode, only for the wallpaper's aspect ratio.
    Image {
        id: probe
        source: root.source
        sourceSize.width: 64
        asynchronous: true
        onStatusChanged: canvas.reload()
    }
    Canvas {
        id: canvas
        property real luminance: -1
        property string loaded: ""
        function reload() {
            if (loaded) unloadImage(loaded);
            loaded = probe.status === Image.Ready ? String(root.source) : "";
            luminance = -1;
            if (loaded) loadImage(loaded);
        }
        onImageLoaded: requestPaint()
        readonly property real aspect: root.sceneHeight > 0 ? root.sceneWidth / root.sceneHeight : 16 / 9
        width: 64
        height: Math.max(1, Math.round(64 / aspect))
        renderTarget: Canvas.Image
        renderStrategy: Canvas.Immediate
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        Connections { target: root; function onRegionChanged() { canvas.requestPaint(); } }
        function linear(c) { c /= 255; return c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4); }
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const iw = probe.implicitWidth, ih = probe.implicitHeight;
            if (!loaded || !isImageLoaded(loaded) || iw <= 0 || ih <= 0)
                return;
            // Same crop as PreserveAspectCrop: scale to cover, centred.
            const scale = Math.max(width / iw, height / ih);
            const dw = iw * scale, dh = ih * scale;
            ctx.drawImage(loaded, (width - dw) / 2, (height - dh) / 2, dw, dh);
            const r = root.region;
            const x = Math.max(0, Math.floor(r.x * width)), y = Math.max(0, Math.floor(r.y * height));
            const w = Math.max(1, Math.min(width - x, Math.ceil(r.width * width)));
            const h = Math.max(1, Math.min(height - y, Math.ceil(r.height * height)));
            const data = ctx.getImageData(x, y, w, h).data;
            let sum = 0;
            for (let i = 0; i < data.length; i += 4)
                sum += 0.2126 * linear(data[i]) + 0.7152 * linear(data[i + 1]) + 0.0722 * linear(data[i + 2]);
            luminance = sum / (data.length / 4);
        }
    }
}
