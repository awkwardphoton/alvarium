import QtQuick
import QtQuick.Layouts
import Quickshell
import "../desktop" as Desktop
import "../.."
import "../../components" as UI

// Random photos from ScreensaverPhotos with the time and weather bottom right,
// or a drifting clock when no album or folder is set.
Rectangle {
    id: root
    property bool active: false
    property real clockOffsetX: 0
    property real clockOffsetY: 0
    property int movementStep: 0
    readonly property bool photoMode: ScreensaverPhotos.available
    signal activity()
    color: photoMode ? "black" : Colors.scrim
    opacity: active ? 1 : 0
    visible: active || opacity > 0
    enabled: active
    Behavior on opacity {
        enabled: !Motion.reducedMotion
        NumberAnimation { duration: Motion.duration(Motion.durationMedium3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
    }
    function moveClock() {
        const positions = [[-24, -12], [16, 16], [-8, 8], [24, -16], [-16, 16], [8, -8]];
        const point = positions[movementStep++ % positions.length];
        clockOffsetX = Units.dp(point[0]);
        clockOffsetY = Units.dp(point[1]);
    }
    onActiveChanged: if (active) { moveClock(); if (photoMode) advance(); }
    onPhotoModeChanged: if (active && photoMode) advance()
    Timer { interval: 60000; running: root.active && !root.photoMode; repeat: true; onTriggered: root.moveClock() }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    FontLoader { id: googleSans; source: "../../assets/fonts/GoogleSansFlex.ttf" }
    Text {
        id: time
        visible: !root.photoMode
        text: Qt.formatDateTime(clock.date, "hh:mm")
        color: "white"
        opacity: 0.75
        font.family: googleSans.status === FontLoader.Ready ? googleSans.name : "Roboto"
        font.pixelSize: Math.min(Units.dp(80)*LockScreenStyle.clockScale, root.width / 5)
        x: Math.max(0, Math.min(root.width - width, (root.width - width) / 2 + root.clockOffsetX))
        y: Math.max(0, Math.min(root.height - height, (root.height - height) / 2 + root.clockOffsetY))
        Behavior on x {
            enabled: !Motion.reducedMotion; SpringAnimation { spring: Motion.qtSpring(Motion.springSlowSpatialStiffness); damping: Motion.springSlowSpatialDamping } }
        Behavior on y {
            enabled: !Motion.reducedMotion; SpringAnimation { spring: Motion.qtSpring(Motion.springSlowSpatialStiffness); damping: Motion.springSlowSpatialDamping } }
    }

    // Two slides take turns: the next loads underneath, then fades in over the current one.
    property bool firstIsFront: true
    readonly property var front: firstIsFront ? firstSlide : secondSlide
    readonly property var back: firstIsFront ? secondSlide : firstSlide
    property int failures: 0
    // How often a portrait pair is shown as shapes on its own colors.
    property real shapedChance: 0.5
    // How often three photos are laid on knit as Polaroids instead.
    property real knitChance: 0.2
    // The time and weather follow the slide fading in: white over photos, dark on shaped pairs.
    property color cornerColor: "white"
    property bool lightBackdrop: false
    Behavior on cornerColor {
        enabled: !Motion.reducedMotion
        ColorAnimation { duration: Motion.duration(Motion.durationExtraLong4); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
    }
    function advance() {
        if (fade.running) fade.complete();
        back.opacity = 0;
        back.z = 2;
        front.z = 1;
        const knit = ScreensaverPhotos.photos.length >= 3 && Math.random() < knitChance;
        const photos = knit ? ScreensaverPhotos.pick(3) : ScreensaverPhotos.next();
        back.knit = knit;
        back.shaped = !knit && photos.length === 2 && Math.random() < shapedChance;
        back.photos = photos;
    }
    function reveal(slide) {
        if (slide !== back || !root.active) return;
        failures = 0;
        cornerColor = slide.foreground;
        lightBackdrop = slide.lightBackdrop;
        slide.enter();
        fade.target = slide;
        fade.restart();
    }
    NumberAnimation {
        id: fade
        property: "opacity"
        from: 0
        to: 1
        duration: Motion.duration(Motion.durationExtraLong4)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.easingStandard
        onFinished: {
            const previous = root.front;
            root.firstIsFront = !root.firstIsFront;
            previous.opacity = 0;
            previous.photos = [];
        }
    }
    Timer {
        // Knitted slides stay a little longer, as their prints land one by one.
        interval: Math.max(5000, LockScreenStyle.screensaverPhotoDuration) + (root.front.knitLayout ? 4000 : 0)
        running: root.active && root.photoMode
        repeat: true
        onTriggered: root.advance()
    }
    ScreensaverSlide {
        id: firstSlide
        anchors.fill: parent
        visible: root.photoMode
        opacity: 0
        trailingInset: corner.width + Units.dp(32)
        onReadyChanged: if (ready) root.reveal(firstSlide)
        onFailed: if (root.failures++ < 5) root.advance()
    }
    ScreensaverSlide {
        id: secondSlide
        anchors.fill: parent
        visible: root.photoMode
        opacity: 0
        trailingInset: corner.width + Units.dp(32)
        onReadyChanged: if (ready) root.reveal(secondSlide)
        onFailed: if (root.failures++ < 5) root.advance()
    }
    RowLayout {
        id: corner
        z: 3
        visible: root.photoMode
        anchors { right: parent.right; bottom: parent.bottom; rightMargin: Units.dp(48); bottomMargin: Units.dp(36) }
        spacing: Units.dp(16)
        RowLayout {
            visible: Weather.available
            spacing: Units.dp(8)
            Desktop.WeatherIcon {
                id: weatherIcon
                symbol: Weather.symbol
                code: Weather.current.code
                isDay: Weather.current.isDay
                size: Units.dp(36)
                iconColor: sunny && !root.lightBackdrop ? amber : root.cornerColor
            }
            UI.TypeText {
                text: Weather.temperature
                typescale: Typography.headline.medium
                color: root.cornerColor
            }
        }
        Rectangle {
            visible: Weather.available
            Layout.preferredWidth: Units.dp(1)
            Layout.preferredHeight: Units.dp(36)
            color: root.cornerColor
            opacity: 0.5
        }
        UI.TypeText {
            text: Qt.formatDateTime(clock.date, "hh:mm")
            typescale: Typography.display.medium
            color: root.cornerColor
        }
    }
    MouseArea {
        anchors.fill: parent
        z: 4
        acceptedButtons: Qt.AllButtons
        onPressed: root.activity()
        onWheel: event => { root.activity(); event.accepted = true; }
    }
}
