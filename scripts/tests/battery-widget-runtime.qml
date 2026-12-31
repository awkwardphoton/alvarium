import QtQuick
import QtTest
import Quickshell
import "modules/desktop" as Desktop

// The battery widget sets devices side by side when short and wide, stacks
// them with names when tall, and reads live devices from UPower and Bluetooth.
ShellRoot {
    readonly property var two: [
        {key: "a", name: "Pixel 6 Pro", icon: "smartphone", level: 0.66, charging: false},
        {key: "b", name: "MX Anywhere 3S", icon: "mouse", level: 0.08, charging: false}
    ]
    readonly property var four: [
        {key: "a", name: "This computer", icon: "laptop", level: 1, charging: true},
        {key: "b", name: "Left · Pixel Buds", icon: "headphones", level: 0.25, charging: false},
        {key: "c", name: "Right · Pixel Buds", icon: "headphones", level: 0.5, charging: false},
        {key: "d", name: "Case · Pixel Buds", icon: "headphones", level: 0.66, charging: true}
    ]
    FloatingWindow {
        implicitWidth: 900; implicitHeight: 460; color: "#303030"
        Item {
            id: canvas
            anchors.fill: parent
            Desktop.BatteryWidget { id: wide; x: 20; y: 20; width: 192; height: 80; columns: 2; rows: 1; sample: two }
            Desktop.BatteryWidget { id: tall; x: 20; y: 132; width: 192; height: 192; sample: two }
            Desktop.BatteryWidget { id: many; x: 244; y: 132; width: 416; height: 192; columns: 4; sample: four }
            Desktop.BatteryWidget { id: empty; x: 244; y: 20; width: 192; height: 80; rows: 1; sample: [] }
            Desktop.BatteryWidget { id: live; x: 692; y: 132; width: 192; height: 192 }
        }
    }
    function findAll(item, name, found) { if (item.objectName === name) found.push(item); for (const child of item.children ?? []) findAll(child, name, found); return found; }
    TestCase {
        id: test; when: false
        function check() {
            let tiles = findAll(wide, "batteryTile", []);
            compare(tiles.length, 2);
            compare(tiles[0].y, tiles[1].y, "short and wide, tiles sit side by side");
            verify(!tiles[0].showName);
            tiles = findAll(tall, "batteryTile", []);
            verify(tiles[1].y > tiles[0].y && tiles[0].x === tiles[1].x, "tall, tiles stack");
            verify(tiles[0].showName);
            verify(tiles[1].low && !tiles[0].low, "8% reads as low");
            compare(tiles[0].Accessible.name, "Pixel 6 Pro, 66%");
            tiles = findAll(many, "batteryTile", []);
            compare(tiles.length, 4);
            verify(tiles.every(tile => tile.showName), "wide enough for names");
            compare(new Set(tiles.map(tile => tile.x)).size, 2, "four make two columns inside the 16 dp padding");
            verify(tiles.every(tile => tile.x >= Spacing.space200 && tile.y >= Spacing.space200));
            compare(tiles[0].Accessible.name, "This computer, 100%, charging");
            // A level changing keeps the same tile.
            const first = findAll(tall, "batteryTile", [])[0];
            tall.sample = [Object.assign({}, two[0], {level: 0.7}), two[1]];
            compare(findAll(tall, "batteryTile", [])[0], first);
            compare(empty.keys.length, 0);
            for (const device of live.devices) verify(device.level >= 0 && device.level <= 1, device.name + " level is a fraction");
            const capture = Quickshell.env("BATTERY_CAPTURE");
            if (capture) { wait(1200); for (const [name, widget] of Object.entries({wide, tall, many, empty, live})) widget.grabToImage(result => result.saveToFile(capture + "-" + name + ".png")); wait(800); }
            console.log("BATTERY_WIDGET_RUNTIME_PASS", JSON.stringify(live.devices.map(device => [device.name, device.level, device.charging])));
        }
    }
    Timer { running: true; interval: 2500; onTriggered: { try { test.check(); } catch (error) { console.log("BATTERY_WIDGET_RUNTIME_FAIL", error, error.stack); } finally { Qt.quit(); } } }
    Component.onCompleted: Colors.exportSystemTheme = false
}
