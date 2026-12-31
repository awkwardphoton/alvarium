import QtQuick
import "../.."

// Three Polaroids placed by hand on a knitted surface in the first photo's
// colors. They land one after another once enter() is called.
Item {
    id: root
    property var photos: []
    readonly property var scheme: colors.scheme
    readonly property bool ready: photos.length === 3 && colors.ready && knit.painted
        && first.loaded && second.loaded && third.loaded
    property int landed: 0
    signal failed()

    // Left edge, top and width as fractions of the view, and a resting angle;
    // the middle print overlaps the first, as on a table.
    readonly property var layout: [[0.05, 0.12, 0.27, -1.5], [0.30, 0.16, 0.28, 2], [0.62, 0.09, 0.29, -1.2]]
    // Each slide nudges, resizes and turns the prints a little, and half the
    // time mirrors the arrangement so the overlapping pair is on the right.
    property var placements: layout.map(place => ({x: place[0], y: place[1], width: place[2], tilt: place[3]}))
    function spread(amount) { return (Math.random() * 2 - 1) * amount; }
    onPhotosChanged: {
        landed = 0;
        lander.stop();
        const mirrored = Math.random() < 0.5;
        const next = layout.map(place => {
            const width = place[2] * (1 + spread(0.04));
            const x = Math.max(0.02, Math.min(0.98 - width, place[0] + spread(0.025)));
            return {x: mirrored ? 1 - x - width : x, y: Math.max(0.04, Math.min(0.2, place[1] + spread(0.04))),
                width: width, tilt: (place[3] + spread(2)) * (mirrored ? -1 : 1)};
        });
        // Prints still land from left to right.
        placements = mirrored ? next.reverse() : next;
    }
    function enter() {
        landed = 0;
        lander.restart();
    }
    Timer {
        id: lander
        interval: Motion.duration(Motion.durationLong4)
        repeat: true
        onTriggered: if (++root.landed >= 3) stop()
    }

    ScreensaverPhotoScheme {
        id: colors
        photo: root.photos[0] ?? ({})
    }
    ScreensaverKnit {
        id: knit
        anchors.fill: parent
        color: root.scheme.surface_container_high ?? "#ece6dd"
    }
    ScreensaverPolaroid {
        id: first
        z: 1
        photo: root.photos[0] ?? ({})
        x: root.width * root.placements[0].x
        y: root.height * root.placements[0].y
        width: root.width * root.placements[0].width
        tilt: root.placements[0].tilt
        shown: root.landed >= 1
        onFailed: root.failed()
    }
    ScreensaverPolaroid {
        id: second
        z: 2
        photo: root.photos[1] ?? ({})
        x: root.width * root.placements[1].x
        y: root.height * root.placements[1].y
        width: root.width * root.placements[1].width
        tilt: root.placements[1].tilt
        shown: root.landed >= 2
        onFailed: root.failed()
    }
    ScreensaverPolaroid {
        id: third
        z: 1
        photo: root.photos[2] ?? ({})
        x: root.width * root.placements[2].x
        y: root.height * root.placements[2].y
        width: root.width * root.placements[2].width
        tilt: root.placements[2].tilt
        shown: root.landed >= 3
        onFailed: root.failed()
    }
}
