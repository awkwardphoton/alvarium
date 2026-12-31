import QtQuick
import QtTest
import Quickshell
import "modules/desktop" as Desktop

// The bus widget without a stop, with arrivals at each size, and the stop picker.
ShellRoot {
    FloatingWindow {
        id: window
        implicitWidth: 1100; implicitHeight: 900; color: "#5d6b73"
        Item { id: canvas; anchors.fill: parent
        Desktop.BusWidget { id: empty; x: 20; y: 20; width: 192; height: 192; columns: 2; rows: 2 }
        Desktop.BusWidget { id: small; x: 232; y: 20; width: 192; height: 192; columns: 2; rows: 2 }
        Desktop.BusWidget { id: wide; x: 444; y: 20; width: 416; height: 192; columns: 4; rows: 2 }
        Desktop.BusWidget { id: tall; x: 20; y: 232; width: 416; height: 416; columns: 4; rows: 4 }
        Desktop.BusStopPicker { id: picker; x: 444; y: 232; width: 640; height: 640 }
        }
    }
    function find(item, name) { if (item.objectName === name) return item; for (const child of item.children ?? []) { const found = find(child, name); if (found) return found; } return null; }
    function findAll(item, name, found) { if (item.objectName === name) found.push(item); for (const child of item.children ?? []) findAll(child, name, found); return found; }
    function inMinutes(minutes) { return new Date(Date.now() + minutes * 60000).toISOString(); }
    function sample(widget, rows) {
        widget.result = {stop: {id: "490000173RC", name: "Regent Street / St James's", letter: "Y", towards: "Hyde Park Corner Or Oxford Circus"}, arrivals: rows};
        widget.sync(rows);
    }
    TestCase {
        id: tests; when: false
        function check() {
            const requests = [];
            empty.configureRequested.connect(() => requests.push("empty"));
            const choose = find(empty, "chooseBusStop");
            verify(choose && choose.visible, "a widget without a stop offers to choose one");
            choose.clicked();
            compare(requests, ["empty"]);

            const rows = [
                {vehicle: "a", line: "139", destination: "Golders Green", expected: inMinutes(0.5)},
                {vehicle: "b", line: "88", destination: "Parliament Hill Fields", expected: inMinutes(6.5)},
                {vehicle: "c", line: "N3", destination: "Oxford Circus", expected: inMinutes(12.5)},
                {vehicle: "d", line: "12", destination: "Dulwich Library", expected: inMinutes(15.5)}];
            for (const widget of [small, wide, tall]) sample(widget, rows);
            compare(small.due(rows[0].expected), "Due");
            compare(small.due(rows[1].expected), "6 min");
            // A new prediction reorders buses by vehicle, keeping one row each.
            const next = [rows[1], Object.assign({}, rows[0], {expected: inMinutes(8.5)}), rows[3]];
            sample(tall, next);
            compare(tall.buses.map(bus => bus.line), ["88", "139", "12"]);
            sample(tall, rows);
            // From 3 rows, chips pick one line; the choice is saved through optionChanged.
            wait(300);
            const lineChips = findAll(tall, "busLineChip", []).sort((a, b) => a.x - b.x);
            compare(lineChips.map(chip => chip.text), ["All", "12", "88", "139", "N3"]);
            const options = [];
            tall.optionChanged.connect((key, value) => options.push(key + "=" + value));
            lineChips[2].clicked();
            compare(options, ["line=88"]);
            tall.line = "88";
            compare(tall.buses.map(bus => bus.line), ["88"]);
            tall.line = "";
            compare(tall.buses.length, 4);

            picker.shown = true;
            picker.result = {stops: [
                {id: "490000173RC", name: "Oxford Circus Station", letter: "RC", towards: "Marble Arch Or Great Portland Street", code: "71995", lines: ["12", "88", "N3"]},
                {id: "490000173RG", name: "Oxford Circus Station", letter: "RG", towards: "Trafalgar Square Or Green Park", code: "52972", lines: ["22", "94"]},
                {id: "210021004140", name: "Elstree Studios", letter: "", indicator: "opp", towards: "", code: "", lines: ["107", "292"],
                    routes: [{line: "107", destination: "New Barnet Station"}, {line: "292", destination: "Colindale Superstores"}]}]};
            wait(900);
            const stopOptions = findAll(picker, "busStopOption", []);
            compare(stopOptions.length, 3);
            // Outside London a stop is told apart by its indicator and where each route goes.
            compare(stopOptions[2].heading, "107 to New Barnet Station · 292 to Colindale Superstores");
            let chosen = "";
            picker.chosen.connect(stop => chosen = stop);
            mouseClick(stopOptions[1]);
            compare(chosen, "490000173RG");
            const capture = Quickshell.env("BUS_WIDGET_CAPTURE");
            if (capture) { canvas.grabToImage(result => result.saveToFile(capture)); wait(800); }
            console.log("BUS_WIDGET_RUNTIME_PASS");
        }
    }
    Timer { interval: 1500; running: true; onTriggered: { try { tests.check(); } catch (error) { console.log("BUS_WIDGET_RUNTIME_FAIL", error, error.stack); } finally { Qt.quit(); } } }
    Component.onCompleted: Colors.exportSystemTheme = false
}
