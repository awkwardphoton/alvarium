import QtQuick
import QtQuick.Controls as Controls
import QtTest
import Quickshell
import "components" as UI
Scope {
    Controls.ApplicationWindow {
        id: window
        visible: true; width: 1000; height: 700
        UI.Search {
            id: search
            width: 400; x: 40; y: 40
            suggestions: ["Albums", "Artists", "Playlists"]
            property var activated: null
            property string submitted: ""
            onResultActivated: result => activated = result
            onSearchRequested: query => submitted = query
        }
        Timer { interval: 100; running: true; onTriggered: tests.test_interaction() }
        TestCase {
            id: tests
            name: "Search"
            when: false
            function test_interaction() {
                compare(search.implicitHeight,56);
                search.open(); tryCompare(search,"expanded",true);
                const dock = findChild(search,"searchResults");
                const loading = findChild(search,"searchLoadingIndicator");
                search.busy = true; verify(loading.visible); verify(loading.running);
                search.busy = false; verify(!loading.visible); verify(!loading.running);
                verify(dock !== null); compare(dock.x,40); compare(dock.y,98); compare(dock.width,search.width);
                search.width = 280; compare(dock.width,280);
                search.width = 520; compare(dock.width,520);
                search.width = 400;
                const barInput = findChild(search,"searchBarInput");
                verify(barInput.activeFocus); verify(!barInput.readOnly);
                search.close(); tryCompare(search,"expanded",false);
                search.x = 220; search.y = 160;
                search.open(); tryCompare(search,"expanded",true);
                compare(dock.x,220); compare(dock.y,218);
                for (const character of "art") keyClick(character); compare(search.text,"art"); compare(search.matchingSuggestions.length,1); verify(barInput.activeFocus);
                keyClick(Qt.Key_Down); keyClick(Qt.Key_Return);
                compare(search.activated,"Artists"); tryCompare(search,"expanded",false);
                search.clear(); search.open(); tryCompare(search,"expanded",true);
                for (const character of "query") keyClick(character); keyClick(Qt.Key_Return); compare(search.submitted,"query");
                keyClick(Qt.Key_Escape); tryCompare(search,"expanded",false);
                search.open(); tryCompare(search,"expanded",true);
                mouseClick(window.contentItem,900,650); tryCompare(search,"expanded",false);
                search.layout = "fullScreen"; verify(search.fullScreen);
                search.open(); tryCompare(search,"expanded",true);
                keyClick(Qt.Key_Escape); tryCompare(search,"expanded",false);
                search.layout = "docked"; search.y = 500;
                search.open(); tryCompare(search,"expanded",true);
                compare(dock.y,558); verify(dock.y + dock.height <= window.height);
                search.close(); tryCompare(search,"expanded",false);
                search.enabled = false; search.open(); compare(search.expanded,false);
                search.compact = true; compare(search.implicitHeight,48); compare(search.barHeight,48);
                search.enabled = true; search.inlineSearch = true; search.text = "";
                search.open(); verify(search.editing); compare(search.expanded,false);
                for (const character of "app name") keyClick(character);
                compare(search.text,"app name");
                keyClick(Qt.Key_Return); compare(search.submitted,"app name");
                console.log("SEARCH_RUNTIME_PASS");
                Qt.quit();
            }
        }
    }
}
