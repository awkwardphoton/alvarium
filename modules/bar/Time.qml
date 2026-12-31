import QtQuick
import Quickshell
import "../.."

Row {
    id: root
    property color foregroundColor: Colors.lightBackground
    spacing: Units.dp(14)
    height: Units.topBarHeight

    readonly property var weekdays: ["Sun", "Mon", "Tue", "Wed", "Thur", "Fri", "Sat"]
    readonly property var months: ["Jan", "Feb", "Mar", "Apr", "May", "Jun",
        "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

    readonly property string timeText: {
        const date = clock.date;
        const hours = date.getHours();
        const minutes = String(date.getMinutes()).padStart(2, "0");
        return `${hours % 12 || 12}:${minutes}`;
    }
    readonly property string dateText: {
        const date = clock.date;
        return `${weekdays[date.getDay()]}, ${months[date.getMonth()]} ${date.getDate()}`;
    }

    Text {
        id: timeLabel
        height: root.height
        verticalAlignment: Text.AlignVCenter
        text: root.timeText
        color: root.foregroundColor
        font: Typography.title.small.font
    }

    Text {
        height: root.height
        verticalAlignment: Text.AlignVCenter
        text: root.dateText
        color: timeLabel.color
        font: timeLabel.font
    }

    FontLoader {
        id: googleSans
        source: "../../assets/fonts/GoogleSansFlex.ttf"
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
}
