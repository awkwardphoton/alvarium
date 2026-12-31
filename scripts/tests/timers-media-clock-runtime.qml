import QtQuick
import QtTest
import Quickshell
import "modules/desktop" as Desktop

// The timers widget starts, pauses and cancels timers from its presets and
// sheet; the digital clock shows the soonest; the media card lays out its
// controls by width.
ShellRoot {
    FloatingWindow {
        implicitWidth: 1100; implicitHeight: 560; color: "#303030"
        Item {
            id: canvas
            anchors.fill: parent
            Desktop.TimersWidget { id: timers; x: 20; y: 20; width: 304; height: 192 }
            Desktop.DigitalClockWidget { id: digital; x: 20; y: 244; width: 416; height: 192 }
            Desktop.MediaCard { id: narrow; x: 460; y: 20; width: 192; height: 304 }
            Desktop.MediaCard { id: wide; x: 680; y: 20; width: 304; height: 416 }
        }
    }
    FloatingWindow {
        implicitWidth: 520; implicitHeight: 560; color: "#303030"
        Desktop.TimerSheet { id: sheet; anchors.fill: parent; property int got: 0; onStarted: seconds => got = seconds }
    }
    function findAll(item, name, found) { if (item.objectName === name) found.push(item); for (const child of item.children ?? []) findAll(child, name, found); return found; }
    TestCase {
        id: test; when: false
        function check() {
            Timers.sound = "";
            compare(Timers.label(300), "5m"); compare(Timers.label(5400), "1h 30m"); compare(Timers.clock(272), "4:32"); compare(Timers.clock(3872), "1:04:32");
            compare(findAll(timers, "timerPreset", []).map(pill => pill.text).join(), "5m,15m,30m");
            mouseClick(findAll(timers, "timerPreset", [])[1]);
            compare(Timers.timers.length, 1);
            wait(300);
            let tiles = findAll(timers, "timerTile", []);
            compare(tiles.length, 1);
            verify(Timers.remaining(Timers.timers[0]) > 890);
            // Presets give way to the running timer, leaving 5m and the plus.
            compare(findAll(timers, "timerPreset", []).map(pill => pill.text).join(), "5m");
            verify(digital.upcoming.text.endsWith(" left"), "the digital clock shows the timer");
            // Pausing keeps the same tile and holds the time.
            Timers.toggle(Timers.timers[0].id);
            compare(findAll(timers, "timerTile", [])[0], tiles[0]);
            verify(tiles[0].paused);
            const held = tiles[0].secondsLeft;
            wait(1200);
            compare(tiles[0].secondsLeft, held);
            // The sheet starts any length.
            sheet.shown = true;
            wait(800);
            sheet.hours = 1; sheet.minutes = 5;
            mouseClick(findAll(sheet, "timerStart", [])[0]);
            tryCompare(sheet, "got", 3900, 1000);
            Timers.start(sheet.got);
            wait(300);
            compare(findAll(timers, "timerTile", []).length, 2);
            // The media card keeps shuffle and repeat for wider sizes.
            verify(findAll(narrow, "mediaCardProgress", [])[0].width > 80);
            verify(wide.roomy && !narrow.roomy);
            const capture = Quickshell.env("WIDGETS_CAPTURE");
            if (capture) { wait(800); for (const [name, widget] of Object.entries({timers, digital, narrow, wide})) widget.grabToImage(result => result.saveToFile(capture + "-" + name + ".png")); wait(800); }
            for (const timer of Timers.timers.slice()) Timers.cancel(timer.id);
            compare(findAll(timers, "timerPreset", []).length, 3);
            console.log("TIMERS_MEDIA_CLOCK_RUNTIME_PASS");
        }
    }
    Timer { running: true; interval: 2500; onTriggered: { try { test.check(); } catch (error) { console.log("TIMERS_MEDIA_CLOCK_RUNTIME_FAIL", error, error.stack); } finally { Qt.quit(); } } }
    Component.onCompleted: Colors.exportSystemTheme = false
}
