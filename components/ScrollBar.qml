import QtQuick
import QtQuick.Layouts
import ".."

Item {
    id: root

    signal interactionStarted()
    property Flickable flickable: null
    property string visibility: "interact" // interact (overlay), fixed
    property string style: "standard" // standard (thumb only), expressive
    property int hideDelay: Motion.durationExtraLong4
    readonly property bool overlay: visibility === "interact"
    property bool activityVisible: false
    property bool ready: false
    readonly property bool interacting: dragArea.pressed || clickMotion.running || (flickable ? flickable.moving : false)
    readonly property bool showIndicator: visibility === "fixed" || (maximumScroll > 0 && activityVisible)
    property string orientation: "vertical" // vertical, horizontal
    readonly property bool vertical: orientation !== "horizontal"
    // Thumb length and thickness, independent of orientation.
    property real minimumThumbLength: Units.dp(52)
    readonly property real trackLength: Math.max(0, vertical ? height : width)
    readonly property real visibleFraction: flickable
        ? Math.max(0, Math.min(1, vertical
            ? (flickable.contentHeight > 0 ? flickable.height / flickable.contentHeight : 1)
            : (flickable.contentWidth > 0 ? flickable.width / flickable.contentWidth : 1))) : 1
    property real thumbHeight: Math.min(trackLength + 2 * endOverhang,
        Math.max(minimumThumbLength, (trackLength + 2 * endOverhang) * visibleFraction))
    property real thumbWidth: Units.dp(8)
    property real endOverhang: Units.dp(1)
    property real handleGap: Units.dp(4)
    property real wheelStep: Units.dp(64)
    property color trackColor: Theme.outlineVariant
    property color thumbColor: style === "expressive" ? Theme.primary : Theme.surfaceContainerHighest
    property string accessibleName: "Scroll bar"
    readonly property real maximumScroll: flickable ? Math.max(0, vertical
        ? flickable.contentHeight - flickable.height : flickable.contentWidth - flickable.width) : 0
    readonly property real scrollOffset: flickable ? (vertical
        ? flickable.contentY - flickable.originY : flickable.contentX - flickable.originX) : 0
    readonly property real progress: maximumScroll > 0
        ? Math.max(0, Math.min(1, scrollOffset / maximumScroll)) : 0
    readonly property real thumbTravel: Math.max(0, (vertical ? height : width) - thumbHeight + 2 * endOverhang)
    readonly property real thumbStart: -endOverhang + progress * thumbTravel
    readonly property real leadingTrackLength: Math.max(0, thumbStart - handleGap)
    readonly property real trailingTrackStart: Math.min(trackLength, Math.max(0, thumbStart + thumbHeight + handleGap))

    implicitWidth: vertical ? Units.dp(6) : 0
    implicitHeight: vertical ? 0 : Units.dp(6)
    width: vertical ? implicitWidth : (parent ? parent.width : 0)
    height: vertical ? (parent ? parent.height : 0) : implicitHeight
    Layout.fillHeight: vertical
    Layout.fillWidth: !vertical
    Accessible.role: Accessible.ScrollBar
    Accessible.name: accessibleName
    z: overlay ? 10 : 0
    opacity: showIndicator ? 1 : 0
    Behavior on opacity {
        enabled: !Motion.reducedMotion && (root.ready)
        NumberAnimation {
            duration: Motion.duration(root.showIndicator ? Motion.durationShort3 : Motion.durationShort2)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.showIndicator ? Motion.easingEmphasizedDecelerate : Motion.easingEmphasizedAccelerate
        }
    }
    Component.onCompleted: ready = true
    onScrollOffsetChanged: if (ready) reveal()
    onInteractingChanged: if (interacting) reveal(); else if (activityVisible) dismissDelay.restart()
    onVisibleChanged: if (!visible && ready) { dismissDelay.stop(); activityVisible = false; }
    function reveal() {
        if (!visible || maximumScroll <= 0) return;
        activityVisible = true;
        dismissDelay.restart();
    }
    Timer {
        id: dismissDelay
        interval: Math.max(0, root.hideDelay)
        onTriggered: {
            if (root.interacting) restart();
            else root.activityVisible = false;
        }
    }

    property real animatedOffset: 0
    onAnimatedOffsetChanged: applyOffset(animatedOffset)
    onFlickableChanged: clickMotion.stop()
    onOrientationChanged: clickMotion.stop()
    SpringAnimation {
        id: clickMotion
        objectName: "trackClickMotion"
        target: root
        property: "animatedOffset"
        spring: Motion.qtSpring(Motion.springFastSpatialStiffness)
        damping: Motion.springFastSpatialDamping
        epsilon: 0.1
    }
    Connections {
        target: root.flickable
        function onMovementStarted() { clickMotion.stop(); }
    }

    function applyOffset(offset) {
        if (flickable) {
            const bounded = Math.max(0, Math.min(maximumScroll, offset));
            if (vertical) flickable.contentY = flickable.originY + bounded;
            else flickable.contentX = flickable.originX + bounded;
        }
    }

    function setOffset(offset, animate = false) {
        interactionStarted();
        clickMotion.stop();
        if (!flickable) return;
        flickable.cancelFlick();
        if (animate && !Motion.reducedMotion) {
            animatedOffset = scrollOffset;
            clickMotion.from = scrollOffset;
            clickMotion.to = Math.max(0, Math.min(maximumScroll, offset));
            clickMotion.start();
        } else applyOffset(offset);
    }

    function scrollTo(coordinate, grabOffset = thumbHeight / 2, animate = false) {
        setOffset(thumbTravel > 0 ? (coordinate - grabOffset + endOverhang) / thumbTravel * maximumScroll : 0, animate);
    }

    Rectangle {
        objectName: "leadingTrack"
        width: root.vertical ? root.width : root.leadingTrackLength
        height: root.vertical ? root.leadingTrackLength : root.height
        visible: root.style === "expressive" && root.leadingTrackLength > 0
        radius: Math.min(width, height) / 2
        color: root.trackColor
    }
    Rectangle {
        objectName: "trailingTrack"
        x: root.vertical ? 0 : root.trailingTrackStart
        y: root.vertical ? root.trailingTrackStart : 0
        width: root.vertical ? root.width : Math.max(0, root.trackLength - root.trailingTrackStart)
        height: root.vertical ? Math.max(0, root.trackLength - root.trailingTrackStart) : root.height
        visible: root.style === "expressive" && root.trailingTrackStart < root.trackLength
        radius: Math.min(width, height) / 2
        color: root.trackColor
    }
    Rectangle {
        objectName: "scrollbarThumb"
        x: root.vertical ? (root.width - width) / 2 : root.thumbStart
        y: root.vertical ? root.thumbStart : (root.height - height) / 2
        width: root.vertical ? root.thumbWidth : root.thumbHeight
        height: root.vertical ? root.thumbHeight : root.thumbWidth
        radius: Math.min(width, height) / 2
        color: root.thumbColor
    }
    MouseArea {
        id: dragArea
        objectName: "scrollbarDragArea"
        property real grabOffset: 0
        x: root.vertical ? (parent.width - width) / 2 : 0
        y: root.vertical ? 0 : (parent.height - height) / 2
        width: root.vertical ? Math.max(Units.dp(16), root.thumbWidth) : parent.width
        height: root.vertical ? parent.height : Math.max(Units.dp(16), root.thumbWidth)
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        enabled: root.enabled && root.maximumScroll > 0 && root.opacity > 0.01
        onPressed: mouse => {
            const coordinate = root.vertical ? mouse.y : mouse.x;
            const thumbStart = -root.endOverhang + root.progress * root.thumbTravel;
            const onThumb = coordinate >= thumbStart && coordinate <= thumbStart + root.thumbHeight;
            grabOffset = onThumb ? coordinate - thumbStart : root.thumbHeight / 2;
            root.scrollTo(coordinate, grabOffset, !onThumb);
        }
        onPositionChanged: mouse => {
            if (pressed) root.scrollTo(root.vertical ? mouse.y : mouse.x, grabOffset);
        }
        onWheel: wheel => {
            const delta = !root.vertical && wheel.angleDelta.x !== 0 ? wheel.angleDelta.x : wheel.angleDelta.y;
            root.setOffset(root.scrollOffset - delta / 120 * root.wheelStep);
            wheel.accepted = true;
        }
    }
}
