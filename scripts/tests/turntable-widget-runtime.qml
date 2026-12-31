import QtQuick
import QtTest
import Quickshell
import "modules/desktop" as Desktop

// The turntable follows the current player: its buttons say play or pause, and
// its small button does whichever action its settings chose.
ShellRoot {
    FloatingWindow {
        implicitWidth: 760; implicitHeight: 420; color: "#303030"
        Item {
            id: canvas
            anchors.fill: parent
            Desktop.TurntableWidget { id: small; x: 20; y: 20; width: 192; height: 192 }
            Desktop.TurntableWidget { id: large; x: 240; y: 20; width: 304; height: 304; columns: 3; rows: 3; action: "shuffle" }
        }
    }
    FloatingWindow {
        implicitWidth: 520; implicitHeight: 520; color: "#303030"
        Desktop.TurntableOptions {
            id: sheet
            anchors.fill: parent
            shown: true
            action: "shuffle"
            property var saved: []
            onOptionChanged: (key, value) => saved.push([key, value])
        }
    }
    function find(item, name) { if (item.objectName === name) return item; for (const child of item.children ?? []) { const found = find(child, name); if (found) return found; } return null; }
    TestCase {
        id: test; when: false
        function check() {
            for (const widget of [small, large]) {
                const play = find(widget, "turntablePlay"), next = find(widget, "turntableNext"), art = find(widget, "turntableArt");
                verify(play && next && art, "the record and both buttons exist");
                compare(play.Accessible.name, widget.playing ? "Pause" : "Play");
                // The play button sits on the record's lower-left edge and skip on its upper right.
                verify(play.x < widget.width / 3 && play.y + play.height > widget.height * 0.8);
                verify(next.x > widget.width / 2 && next.y < widget.height / 3);
                // Paused or playing, the play button's shape says which.
                compare(play.radius > play.width * 0.45, widget.playing);
            }
            // The small button follows the chosen action.
            compare(find(small, "turntableNext").Accessible.name, "Next track");
            verify(find(large, "turntableNext").Accessible.name.startsWith("Shuffle, "));
            large.action = "repeat";
            verify(find(large, "turntableNext").Accessible.name.startsWith("Repeat, "));
            large.action = "previous";
            compare(find(large, "turntableNext").Accessible.name, "Previous track");
            // The sheet offers every action, marks the chosen one and reports a new choice.
            const choices = [];
            (function collect(item) { if (item.objectName === "turntableAction") choices.push(item); for (const child of item.children ?? []) collect(child); })(sheet);
            compare(choices.length, 4);
            compare(choices.filter(choice => choice.selected).map(choice => choice.modelData.action).join(), "shuffle");
            mouseClick(choices[3]);
            compare(JSON.stringify(sheet.saved), JSON.stringify([["action", "repeat"]]));
            const capture = Quickshell.env("TURNTABLE_CAPTURE");
            if (capture) { canvas.grabToImage(result => result.saveToFile(capture)); wait(800); }
            console.log("TURNTABLE_WIDGET_RUNTIME_PASS", small.playing ? "playing" : "not playing", NowPlaying.trackTitle);
        }
    }
    Timer { running: true; interval: 2500; onTriggered: { try { test.check(); } catch (error) { console.log("TURNTABLE_WIDGET_RUNTIME_FAIL", error, error.stack); } finally { Qt.quit(); } } }
    Component.onCompleted: Colors.exportSystemTheme = false
}
