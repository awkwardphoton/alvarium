import QtQuick
import Quickshell
import "../.."
import "../../components" as UI
import "../bar" as Bar

// The time large on a pill, the date above it, and below it what's coming:
// the soonest running timer, or the next event within a day.
Rectangle {
    id: root
    property int columns: 4
    property int rows: 2
    readonly property date now: clock.date
    readonly property string time: (now.getHours() % 12 || 12) + ":" + String(now.getMinutes()).padStart(2, "0")
    readonly property string date: Qt.formatDate(now, "ddd, MMM d")
    // The soonest running timer, else the next event that starts within a day.
    readonly property var timer: Timers.timers.filter(timer => timer.endsAt).sort((a, b) => a.endsAt - b.endsAt)[0] ?? null
    readonly property var event: {
        const next = CalendarEvents.next;
        if (!next) return null;
        const start = new Date(next.start);
        return start - now < 86400000 ? next : null;
    }
    readonly property var upcoming: timer ? {icon: "timer", text: Timers.clock(Timers.remaining(timer)) + " left"}
        : event ? {icon: "event", text: (new Date(event.start) <= now ? "Now" : Qt.formatDate(new Date(event.start), "ddd") + " "
            + (new Date(event.start).getHours() % 12 || 12) + ":" + String(new Date(event.start).getMinutes()).padStart(2, "0")) + " · " + event.title}
        : null
    readonly property real scale_: Math.min(height / Units.dp(192), width / Units.dp(304))
    radius: Math.min(width, height) / 2
    color: Qt.rgba(UI.Theme.surfaceContainerHigh.r, UI.Theme.surfaceContainerHigh.g, UI.Theme.surfaceContainerHigh.b, 0.94)
    Accessible.role: Accessible.StaticText
    Accessible.name: time + ", " + Qt.formatDate(now, "dddd d MMMM") + (upcoming ? ", " + upcoming.text : "")

    Bar.SurfaceElevation { anchors.fill: parent; z: -1; radius: parent.radius; level: 1 }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    readonly property var fade: Motion.fallback("default", "effects", Motion.scheme)
    Column {
        anchors.centerIn: parent
        spacing: Units.dp(2) * root.scale_
        UI.TypeText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.date
            typescale: Typography.emphasized.title.medium
            font.pixelSize: Math.round(Units.dp(16) * root.scale_)
            color: UI.Theme.primary
        }
        UI.TypeText {
            objectName: "digitalTime"
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.time
            typescale: Typography.display.large
            font.pixelSize: Math.round(Units.dp(76) * root.scale_)
            lineHeight: font.pixelSize * 1.05
            lineHeightMode: Text.FixedHeight
            color: UI.Theme.onSurface
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Units.dp(6)
            height: Units.dp(20) * root.scale_
            opacity: root.upcoming ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
            UI.MaterialIcon {
                anchors.verticalCenter: parent.verticalCenter
                icon: root.upcoming?.icon ?? "event"
                iconSize: Math.round(Units.dp(16) * root.scale_)
                color: UI.Theme.onSurfaceVariant
            }
            UI.TypeText {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, root.width * 0.62)
                text: root.upcoming?.text ?? ""
                typescale: Typography.label.large
                font.pixelSize: Math.round(Units.dp(14) * root.scale_)
                color: UI.Theme.onSurfaceVariant
                elide: Text.ElideRight
            }
        }
    }
}
