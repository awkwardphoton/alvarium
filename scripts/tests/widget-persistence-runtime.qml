import QtQuick
import QtTest
import Quickshell
import "modules/desktop" as Desktop

// Moving, resizing, adding or removing a widget keeps the other widgets, and the
// changed one, as they are instead of rebuilding them all.
ShellRoot {
    Desktop.DesktopWidgets { id: desktop }
    FloatingWindow { visible: false; Desktop.DesktopGrid { id: grid; width: 1920; height: 1080 } }
    function findAll(item, name, found) { if (item.objectName === name) found.push(item); for (const child of item.children ?? []) findAll(child, name, found); return found; }
    // The widgets in the first screen's peek layer, in saved order.
    function widgets() {
        return findAll(desktop.screens[0].peekWindow.contentItem, "placedWidget", [])
            .sort((a, b) => a.index - b.index)
            .map(placed => findAll(placed, "widgetLoader", [])[0].item);
    }
    TestCase {
        id: test; when: false
        function check() {
            const saved = DesktopStyle.widgets;
            ShellSettings.set("desktop", "widgets", [
                {type: "weather", column: 0, row: 0, columns: 2, rows: 2},
                {type: "calendar", column: 4, row: 0, columns: 3, rows: 3},
                {type: "weather", column: 8, row: 0, columns: 2, rows: 2}]);
            wait(300);
            const [first, second, third] = widgets();
            verify(first && second && third, "three widgets load");

            verify(desktop.place(1, {type: "calendar", column: 4, row: 2, columns: 3, rows: 3}, grid), "the calendar moves");
            verify(desktop.place(0, {type: "weather", column: 0, row: 0, columns: 4, rows: 2}, grid), "the weather resizes");
            wait(200);
            let now = widgets();
            verify(now[0] === first && now[1] === second && now[2] === third, "moving and resizing keep every widget");
            compare(now[0].columns, 4);

            verify(desktop.add("weather", 2, 2, grid), "a widget is added");
            wait(200);
            now = widgets();
            compare(now.length, 4);
            verify(now[0] === first && now[1] === second && now[2] === third, "adding keeps the others");

            desktop.remove(1);
            wait(200);
            now = widgets();
            compare(now.length, 3);
            verify(now[0] === first && now[1] === third, "removing keeps the others");
            compare(now[1].columns, 2);

            ShellSettings.set("desktop", "widgets", saved);
            wait(200);
            console.log("WIDGET_PERSISTENCE_RUNTIME_PASS");
        }
    }
    Timer { running: true; interval: 2000; onTriggered: { try { test.check(); } catch (error) { console.log("WIDGET_PERSISTENCE_RUNTIME_FAIL", error, error.stack); } finally { Qt.quit(); } } }
    Component.onCompleted: Colors.exportSystemTheme = false
}
