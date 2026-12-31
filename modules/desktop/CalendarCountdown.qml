import QtQuick
import QtQuick.Effects
import "../.."
import "../../components" as UI
import "../bar" as Bar

// The next event as a countdown inside a 7-sided cookie, or a lavender field in
// the cookie when nothing is coming up.
Item {
    id: root
    property var event: null
    property date now: new Date()
    readonly property var countdown: describe(event, now)
    // Whole calendar days from today to a date, ignoring the time of day.
    function daysUntil(moment, from) {
        const day = new Date(moment.getFullYear(), moment.getMonth(), moment.getDate());
        const today = new Date(from.getFullYear(), from.getMonth(), from.getDate());
        return Math.round((day - today) / 86400000);
    }
    // {value, unit} for the time until an event starts.
    function describe(event, now) {
        if (!event) return null;
        const start = new Date(event.start), end = new Date(event.end);
        if (start <= now && now < end) return {value: event.allDay ? "Today" : "Now", unit: ""};
        const days = daysUntil(start, now);
        if (event.allDay || days >= 1 && start - now >= 86400000)
            return {value: String(days), unit: days === 1 ? "day" : "days"};
        const minutes = Math.max(1, Math.ceil((start - now) / 60000));
        if (minutes < 60) return {value: String(minutes), unit: "min"};
        const hours = Math.floor(minutes / 60);
        return {value: String(hours), unit: hours === 1 ? "hour" : "hours"};
    }

    readonly property real side: Math.min(width, height)
    // The cookie and the lavender field cross-fade as events come and go.
    readonly property var fade: Motion.fallback("default", "effects", Motion.scheme)
    Bar.IconShapeBackground {
        objectName: "calendarCookie"
        opacity: root.event ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
        anchors.centerIn: parent
        width: root.side; height: root.side
        shapeName: "7-sided-cookie"
        elevation: 0
        fillColor: UI.Theme.primary
    }
    Column {
        opacity: root.countdown ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
        anchors.centerIn: parent
        spacing: -root.side * 0.06
        UI.TypeText {
            objectName: "calendarCountdownValue"
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.countdown?.value ?? ""
            typescale: Typography.display.large
            font.pixelSize: Math.round(root.side * (text.length > 3 ? 0.24 : 0.4))
            font.weight: Font.Bold
            lineHeight: font.pixelSize * 1.1
            color: UI.Theme.onPrimary
        }
        UI.TypeText {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: text !== ""
            text: root.countdown?.unit ?? ""
            typescale: Typography.headline.medium
            font.pixelSize: Math.round(root.side * 0.13)
            lineHeight: font.pixelSize * 1.2
            color: UI.Theme.onPrimary
        }
    }

    // Nothing coming up: a lavender field, cut to the same cookie.
    Image {
        id: scenery
        opacity: root.event ? 0 : 1
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
        anchors.centerIn: parent
        width: root.side; height: root.side
        source: "../../assets/images/up-next-lavender.jpg"
        sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2))
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        layer.enabled: visible
        layer.effect: MultiEffect { maskEnabled: true; maskSource: cookie; maskThresholdMin: 0.5; maskSpreadAtMin: 0.5 }
    }
    Image {
        id: cookie
        anchors.fill: scenery
        source: "../../assets/shapes/7-sided-cookie.svg"
        sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2))
        visible: false
        layer.enabled: true
    }
}
