import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import QtTest
import Quickshell
import "."
import "components" as UI
import "modules/music" as Music
Scope {
    Controls.ApplicationWindow {
        id: window
        visible:true;width:1000;height:800
        UI.Progress {id:progress;x:20;y:30;width:300;from:0;to:100;value:50;stepSize:5;seek:true;onSeekRequested:value=>progress.value=value}
        UI.Card {
            id:tile;x:20;y:100;width:200;height:180;interactive:true;label:"Album"
            property Item button: UI.IconButton {id:child;parent:tile;x:140;y:10;symbol:"more_vert"}
        }
        Music.MetadataEditor {id:editor;enter:null;exit:null}
        UI.Dialog {id:dialog;enter:null;exit:null;closeOnAccept:false;title:"Save";UI.TextField {text:"Example"}}
        SignalSpy {id:tileClick;target:tile;signalName:"clicked"}
        SignalSpy {id:childClick;target:child;signalName:"clicked"}
        SignalSpy {id:acceptSpy;target:dialog;signalName:"accepted"}
        Timer {interval:200;running:true;onTriggered:tests.check()}
        TestCase {
            id:tests;when:false
            function check() {
                console.log("nebula: seek keyboard and accessible actions");
                progress.forceActiveFocus();keyClick(Qt.Key_Right);compare(progress.value,55);
                keyClick(Qt.Key_End);compare(progress.value,100);keyClick(Qt.Key_Right);compare(progress.value,100);
                keyClick(Qt.Key_Home);compare(progress.value,0);keyClick(Qt.Key_PageUp);compare(progress.value,50);
                progress.Accessible.increaseAction();compare(progress.value,55);
                progress.from=100;progress.to=0;progress.value=50;keyClick(Qt.Key_Right);compare(progress.value,45);keyClick(Qt.Key_End);compare(progress.value,0);progress.from=0;progress.to=100;progress.value=55;
                progress.enabled=false;progress.adjustSeek(1);compare(progress.value,55);progress.enabled=true;
                progress.seek=false;verify(!progress.activeFocusOnTab);progress.seek=true;
                console.log("nebula: nested card action");
                mouseClick(child);compare(childClick.count,1);compare(tileClick.count,0);
                mouseClick(tile,20,140);compare(tileClick.count,1);
                tile.forceActiveFocus();keyClick(Qt.Key_Return);compare(tileClick.count,2);
                console.log("nebula: async dialog actions");
                dialog.open();tryCompare(dialog,"opened",true);dialog.accept();compare(acceptSpy.count,1);verify(dialog.visible);
                dialog.rejectEnabled=false;dialog.reject();verify(dialog.visible);dialog.rejectEnabled=true;dialog.reject();tryCompare(dialog,"visible",false);
                console.log("nebula: metadata dialog");
                editor.openTrack({url:"file:///tmp/never-written.flac",title:"Test song",artist:"Artist",album:"Album",art:"",track:"1",date:"2026",genre:""});
                tryCompare(editor,"opened",true);compare(editor.padding,Units.dp(24));verify(editor.acceptEnabled);verify(!editor.closeOnAccept);editor.reject();tryCompare(editor,"visible",false);
                window.width=360;
                editor.openGroup([{url:"file:///tmp/a.flac",title:"A",artist:"Artist",album:"Album",art:"",track:"1",date:"2026",genre:""},{url:"file:///tmp/b.flac",title:"B",artist:"Artist",album:"Album",art:"",track:"2",date:"2026",genre:""}],"album");
                tryCompare(editor,"opened",true);tryCompare(editor,"width",336);verify(editor.bulk);compare(editor.targets.length,2);editor.reject();
                console.log("NEBULA_COMPONENTS_RUNTIME_PASS");Qt.quit();
            }
        }
    }
}
