import QtQuick
import QtTest
import Quickshell
import "modules/desktop" as Desktop

// The clock's hands point at the time, and the date sits opposite the seconds
// dot as it goes round.
ShellRoot {
    FloatingWindow {
        implicitWidth: 560; implicitHeight: 340; color: "#303030"
        Item {
            id: canvas
            anchors.fill: parent
            Desktop.ClockWidget { id: small; x: 20; y: 20; width: 192; height: 192 }
            Desktop.ClockWidget { id: large; x: 232; y: 20; width: 304; height: 304; columns: 3; rows: 3 }
        }
    }
    function find(item, name) { if (item.objectName === name) return item; for (const child of item.children ?? []) { const found = find(child, name); if (found) return found; } return null; }
    function centre(item, widget) { return Qt.point(item.x + item.width / 2 - widget.width / 2, item.y + item.height / 2 - widget.height / 2); }
    TestCase {
        id: test; when: false
        function check() {
            for (const widget of [small, large]) {
                const dot = find(widget, "clockSeconds"), date = find(widget, "clockDate");
                verify(dot && date && find(widget, "clockHour") && find(widget, "clockMinute"));
                compare(date.text, Qt.formatDate(widget.now, "ddd d"));
                // The date is the dot turned half way round the centre, its foot to the centre.
                const a = centre(dot, widget), b = centre(date, widget);
                const angleA = Math.atan2(a.x, -a.y) * 180 / Math.PI, angleB = Math.atan2(b.x, -b.y) * 180 / Math.PI;
                verify(Math.abs(((angleA - angleB) % 360 + 540) % 360 - 180) > 179, "date is opposite the seconds");
                verify(Math.abs(Math.hypot(b.x, b.y) - date.radius) < 1, "date on its circle");
                verify(Math.abs(((angleB - date.rotation) % 360 + 540) % 360 - 180) < 0.5, "date's foot faces the centre");
            }
            // Hands point at the time.
            const hand = find(small, "clockMinute");
            compare(Math.round(hand.transform[0].angle) % 360, small.now.getMinutes() * 6);
            const date = find(small, "clockDate");
            verify(date.rotation >= 0 && date.rotation < 360);
            // A minute past 12 springs on from 12 instead of back.
            verify(small.minuteAngle > 360 && small.hourAngle === Math.floor(small.localSeconds / 60) * 0.5);
            compare(((small.minuteAngle % 360) + 360) % 360, small.now.getMinutes() * 6);
            const capture = Quickshell.env("CLOCK_CAPTURE");
            if (capture) { canvas.grabToImage(result => result.saveToFile(capture)); wait(800); }
            console.log("CLOCK_WIDGET_RUNTIME_PASS", Qt.formatTime(small.now, "hh:mm:ss"));
        }
    }
    Timer { running: true; interval: 3500; onTriggered: { try { test.check(); } catch (error) { console.log("CLOCK_WIDGET_RUNTIME_FAIL", error, error.stack); } finally { Qt.quit(); } } }
    Component.onCompleted: Colors.exportSystemTheme = false
}
