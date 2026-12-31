import QtQuick
import QtTest
import Qt.labs.folderlistmodel
import Quickshell
import "modules/files" as Files
Scope {
    Files.FileExplorer { id: files; location: "file://" + Quickshell.env("ALVARIUM_SEARCH_FIXTURE") }
    Timer { interval: 100; running: true; onTriggered: tests.check() }
    TestCase {
        id: tests
        when: false
        function check() {
            const nameHeading = findChild(files.fileWindow.contentItem,"sort-name");
            const sizeHeading = findChild(files.fileWindow.contentItem,"sort-size");
            verify(nameHeading !== null); verify(sizeHeading !== null);
            tryCompare(files.fileModel,"status",FolderListModel.Ready);
            compare(files.fileModel.get(1,"fileName"),"aaa.bin");
            compare(files.sortDescending,false);
            mouseClick(nameHeading,8,22); compare(files.sortDescending,true);
            tryVerify(() => files.fileModel.get(1,"fileName") === "zzz.jpg");
            mouseClick(nameHeading,8,22); compare(files.sortDescending,false);
            tryVerify(() => files.fileModel.get(1,"fileName") === "aaa.bin");
            mouseClick(sizeHeading,8,22); compare(files.sortDescending,true);
            tryVerify(() => files.fileModel.get(1,"fileName") === "zzz.jpg");
            mouseClick(sizeHeading,8,22); compare(files.sortDescending,false);
            files.query = "needle";
            tryCompare(files,"entryCount",2,5000);
            const view = findChild(files.fileWindow.contentItem,"filesView");
            mouseClick(nameHeading,8,22);
            compare(view.model.count,2); compare(view.model.get(0).fileName,"needle.txt");
            mouseClick(nameHeading,8,22);
            compare(view.model.count,2); compare(view.model.get(0).fileName,"nested needle.txt");
            files.query = "not found"; files.query = "nested";
            tryCompare(files,"entryCount",1,5000);
            files.query = "";
            compare(files.searching,false);
            files.fileWindow.requestActivate(); view.forceActiveFocus();
            keyClick(Qt.Key_L,Qt.ControlModifier);
            const address = findChild(files.fileWindow.contentItem,"locationEditor");
            verify(address.visible); verify(address.activeFocus);
            address.text = Quickshell.env("ALVARIUM_SEARCH_FIXTURE") + "/subfolder";
            keyClick(Qt.Key_Return);
            tryCompare(files,"location","file://" + Quickshell.env("ALVARIUM_SEARCH_FIXTURE") + "/subfolder");
            tryCompare(address,"visible",false);
            mouseClick(view,view.width - 10,view.height - 10,Qt.RightButton);
            tryCompare(files.fileContextMenu,"opened",true);
            verify(files.contextTarget === null);
            keyClick(Qt.Key_Escape); tryCompare(files.fileContextMenu,"visible",false);
            tryCompare(view,"count",1);
            mouseClick(view,10,10,Qt.RightButton);
            tryCompare(files.fileContextMenu,"opened",true);
            compare(files.contextTarget.fileName,"nested needle.txt");
            tryVerify(() => !!files.details.path,5000);
            // Find "Open with" by its submenu; items above it come and go.
            let openWith = null;
            for (let i = 0; i < files.fileContextMenu.count && !openWith; i++) openWith = files.fileContextMenu.itemAt(i).subMenu ?? null;
            verify(!!openWith, "Open with submenu");
            compare(openWith.count,files.details.apps.length + 1);
            files.fileContextMenu.close();
            files.savePlaces([{name:"Test place",path:Quickshell.env("ALVARIUM_SEARCH_FIXTURE"),icon:"folder"}]);
            compare(files.places.length,1); compare(files.places[0].name,"Test place");
            console.log("FILES_SEARCH_RUNTIME_PASS"); Qt.quit();
        }
    }
}
