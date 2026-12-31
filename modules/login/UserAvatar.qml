import QtQuick
import "styles"
import "tokens"

Canvas {
    id: root
    property string imageSource: ""
    property string displayName: ""
    property bool hoverActive: false
    // Silhouette at rest and on hover; any name from ShapeGeometry.
    property string restShape: "circle"
    property string activeShape: "very-sunny"
    // Keep rotating while true, one turn per spinPeriod milliseconds.
    property bool spinning: false
    property real spinPeriod: 30 * Motion.durationExtraLong4
    property real morphProgress: hoverActive && visible ? 1 : 0
    readonly property real morph: Math.max(0, Math.min(1, morphProgress))
    property real angle: 0
    property bool imageReady: false
    readonly property var circle: ShapeGeometry.outlines[restShape] || ShapeGeometry.outlines["circle"]
    readonly property var sunny: ShapeGeometry.outlines[activeShape] || ShapeGeometry.outlines["very-sunny"]
    // Keep the photograph upright; only its silhouette rotates.
    Behavior on morphProgress {
        enabled: !Motion.reducedMotion
        SpringAnimation {
            spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness)
            damping: Motion.springDefaultSpatialDamping
            epsilon: 0.001
        }
    }
    FrameAnimation {
        running: (root.hoverActive || root.spinning) && root.visible && !Motion.reducedMotion
        onTriggered: root.angle = (root.angle + Math.min(frameTime, 1/30) * 360
            / (Math.max(Motion.durationExtraLong4, root.spinPeriod) / 1000)) % 360
    }
    onMorphProgressChanged: { if(morphProgress <= 0.001 && !hoverActive && !spinning)angle=0; requestPaint(); }
    onAngleChanged: requestPaint()
    // An image already cached by another avatar never emits imageLoaded, so check right away too.
    onImageSourceChanged: { imageReady=false; if(imageSource){loadImage(imageSource);imageReady=isImageLoaded(imageSource);} requestPaint(); }
    onDisplayNameChanged: requestPaint()
    onCircleChanged: requestPaint()
    onSunnyChanged: requestPaint()
    Component.onCompleted: { if(imageSource){loadImage(imageSource);imageReady=isImageLoaded(imageSource);} requestPaint(); }
    onImageLoaded: { imageReady=isImageLoaded(imageSource); requestPaint(); }
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    Connections { target:Theme; function onSchemeChanged() { root.requestPaint(); } }
    Text {
        anchors.centerIn:parent
        visible:!root.imageReady
        text:root.displayName.slice(0,1).toUpperCase() || "?"
        font:Typography.display.large.font
        color:Theme.onPrimaryContainer
    }
    antialiasing:true
    onPaint: {
        const ctx=getContext("2d");ctx.clearRect(0,0,width,height);
        const radius=Math.min(width,height)/2;
        const radians=angle*Math.PI/180, cos=Math.cos(radians), sin=Math.sin(radians);
        ctx.save();ctx.beginPath();
        for(let i=0;i<sunny.length;i++) {
            const a=circle[i], b=sunny[i];
            const x=a[0]+(b[0]-a[0])*morph, y=a[1]+(b[1]-a[1])*morph;
            const px=width/2+(x*cos-y*sin)*radius,py=height/2+(x*sin+y*cos)*radius;
            if(i===0)ctx.moveTo(px,py);else ctx.lineTo(px,py);
        }
        ctx.closePath();ctx.clip();
        ctx.fillStyle=Theme.primaryContainer;ctx.fillRect(0,0,width,height);
        if(imageSource && isImageLoaded(imageSource)) {
            const image=ctx.createImageData(imageSource),side=Math.min(image.width,image.height);
            ctx.drawImage(imageSource,(image.width-side)/2,(image.height-side)/2,side,side,0,0,width,height);
        }
        ctx.restore();
    }
}
