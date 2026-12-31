import QtQuick
import QtQuick.Controls as Controls
import QtTest
import Quickshell
import "components" as UI
import "modules/music" as Music

Scope {
    Controls.ApplicationWindow {
        id: window
        visible: true; width: 600; height: 400
        property int triggered: 0
        UI.Menu {
            id: menu
            UI.MenuItem { id: action; text: "Edit"; leadingIcon: "edit"; onTriggered: window.triggered++ }
            UI.MenuItem { id: selected; text: "Selected"; checkable: true; checked: true }
            UI.MenuSeparator { id: separator }
            UI.Menu { id: submenu; title: "Submenu"; UI.MenuItem { text: "Child" } }
        }
        Music.MetadataEditor { id: editor }
        UI.ComboBox {
            id: combo
            model: ["One", "Two"]
            property int activations: 0
            onActivated: activations++
        }
        Timer { interval: 300; running: true; onTriggered: tests.check() }
        TestCase {
            id: tests
            when: false
            function check() {
                editor.openGroup([{url:"file:///tmp/test-one.flac",title:"One",track:"1",artist:"Artist",album:"First"}, {url:"file:///tmp/test-two.flac",title:"Two",track:"2",artist:"Artist",album:"Second"}], "artist");
                verify(editor.bulk); compare(editor.targets.length,2); compare(editor.selectedFields.length,0);
                editor.close();
                menu.open(); tryCompare(menu,"opened",true);
                verify(selected.checked); verify(action.implicitHeight >= 44);
                menu.vibrant = true; verify(action.vibrant);
                menu.layout = "grouped"; separator.style = "gap";
                compare(separator.contentItem.implicitHeight,2); verify(selected.lastInGroup);
                action.forceActiveFocus(); keyClick(Qt.Key_Return);
                compare(window.triggered,1); tryCompare(menu,"visible",false);
                menu.open(); tryCompare(menu,"opened",true);
                submenu.open(); tryCompare(submenu,"opened",true); verify(menu.submenuOpen);
                submenu.close(); tryCompare(submenu,"visible",false);
                menu.close(); tryCompare(menu,"visible",false);
                menu.open(); tryCompare(menu,"opened",true);
                keyClick(Qt.Key_Escape); tryCompare(menu,"visible",false);
                combo.popup.open(); tryCompare(combo.popup,"opened",true);
                compare(combo.popup.count,2);
                combo.popup.itemAt(1).forceActiveFocus(); keyClick(Qt.Key_Return);
                compare(combo.currentIndex,1); compare(combo.activations,1);
                tryCompare(combo.popup,"visible",false);
                combo.model = [{label:"Alpha"},{label:"Beta"},{label:"Gamma"}]; combo.textRole = "label";
                compare(combo.popup.count,3); compare(combo.popup.itemAt(2).text,"Gamma");
                console.log("MENU_RUNTIME_PASS"); Qt.quit();
            }
        }
    }
}
