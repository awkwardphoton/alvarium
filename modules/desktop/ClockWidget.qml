import QtQuick
import "../.."
import "../../components" as UI
import "../bar" as Bar

// An analogue clock on a 12-sided cookie: rounded hour and minute hands, the
// seconds as a dot near the edge, and the day and date always opposite the dot,
// travelling round with it. Each tick springs the hands to their new place.
Item {
    id: root
    property int columns: 2
    property int rows: 2
    property date now: new Date()
    readonly property real side: Math.min(width, height)
    Accessible.role: Accessible.StaticText
    Accessible.name: "Clock, " + Qt.formatTime(now, "h:mm AP") + ", " + Qt.formatDate(now, "dddd d MMMM")

    // Angles count up through the day instead of wrapping, so a hand passing 12
    // springs forward rather than spinning back round.
    readonly property real localSeconds: Math.floor((now.getTime() - now.getTimezoneOffset() * 60000) / 1000)
    readonly property real secondAngle: localSeconds * 6
    readonly property real minuteAngle: Math.floor(localSeconds / 60) * 6
    readonly property real hourAngle: Math.floor(localSeconds / 60) * 0.5

    // Ticks on each second, staying in step with the system clock.
    Timer {
        running: true
        repeat: true
        triggeredOnStart: true
        interval: 1000
        onTriggered: { root.now = new Date(); interval = 1000 - root.now.getMilliseconds() + 5; }
    }

    readonly property var spring: Motion.md.sys.motion.spring.fast.spatial

    Bar.IconShapeBackground {
        objectName: "clockCookie"
        anchors.centerIn: parent
        width: root.side; height: root.side
        shapeName: "12-sided-cookie"
        elevation: 1
        fillColor: UI.Theme.primaryContainer
    }

    // Where the seconds dot is, in degrees; the date sits half a turn on.
    property real seconds: secondAngle
    Behavior on seconds { enabled: !Motion.reducedMotion; SpringAnimation { spring: Motion.qtSpring(root.spring.stiffness); damping: root.spring.damping; epsilon: 0.01 } }
    function along(angle, radius) {
        const radians = angle * Math.PI / 180;
        return Qt.point(width / 2 + Math.sin(radians) * radius * side, height / 2 - Math.cos(radians) * radius * side);
    }

    // The date, turned as one word so its foot faces the centre as it travels.
    UI.TypeText {
        id: date
        objectName: "clockDate"
        readonly property real angle: root.seconds + 180
        readonly property real radius: 0.3 * root.side
        readonly property point at: root.along(angle, radius / root.side)
        x: at.x - width / 2
        y: at.y - height / 2
        rotation: angle % 360
        text: Qt.formatDate(root.now, "ddd d")
        typescale: Typography.emphasized.title.medium
        font.pixelSize: Math.round(root.side * 0.1)
        color: UI.Theme.onPrimaryContainer
    }

    ClockHand {
        objectName: "clockHour"
        side: root.side
        angle: root.hourAngle
        length: 0.24
        thickness: 0.085
        color: UI.Theme.onPrimaryContainer
    }
    ClockHand {
        objectName: "clockMinute"
        side: root.side
        angle: root.minuteAngle
        length: 0.36
        thickness: 0.07
        color: UI.Theme.primary
    }

    Rectangle {
        id: dot
        objectName: "clockSeconds"
        readonly property point at: root.along(root.seconds, 0.4)
        width: root.side * 0.07
        height: width
        radius: width / 2
        x: at.x - width / 2
        y: at.y - height / 2
        color: UI.Theme.tertiary
    }
}
