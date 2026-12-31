import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import QtTest
import Quickshell
import "components" as UI
import "."
Scope {
    Controls.ApplicationWindow {
        id:window;visible:true;width:1200;height:900
        UI.Checkbox {id:checkbox;x:20;y:20;text:"Checkbox";tristate:true}
        Row {x:300;y:20;UI.RadioButton {id:radioA;text:"A";checked:true} UI.RadioButton {id:radioB;text:"B"}}
        UI.IconButton {id:icon;x:20;y:100;symbol:"favorite";checkable:true}
        UI.Switch {id:toggle;x:120;y:100;icons:["cross","tick"]}
        UI.SegmentedButton {id:segments;x:20;y:170;width:300;segments:[{text:"A"},{text:"B"},{text:"C"}]}
        UI.SplitButton {id:split;x:400;y:100;text:"Save";actions:[{text:"Copy"},{text:"Export"}]}
        UI.Card {id:card;x:800;y:20;width:200;height:100;interactive:true;label:"Clickable"}
        UI.TextField {id:field;x:20;y:250;label:"Name";supportingText:"Help";maximumCharacters:5}
        UI.Chip {id:chip;x:400;y:250;text:"Filter";variant:"filter"}
        UI.Tabs {id:tabs;x:20;y:350;width:400;tabs:[{text:"One"},{text:"Disabled",enabled:false},{text:"Three"}]}
        UI.NavigationBar {id:nav;x:500;y:350;width:400;destinations:[{text:"Home",icon:"home"},{text:"Files",icon:"folder"}]}
        UI.Sliders {id:slider;x:20;y:460;width:300;from:0;to:100;value:50;showLabel:true}
        UI.Sliders {id:vertical;x:400;y:460;width:52;height:300;orientation:Qt.Vertical;from:0;to:100;value:50}
        UI.Sliders {id:range;x:550;y:460;width:300;variant:"range";from:0;to:100;first.value:25;second.value:75}
        UI.Lists {x:550;y:550;width:400;UI.ListItem {id:list;text:"Expandable";expandedContent:Item {implicitHeight:40;Text {text:"More detail"}}}}
        UI.Dialog {id:dialog;title:"Confirm";supportingText:"Dialog body";enter:null;exit:null}
        UI.BottomSheet {id:bottom;enter:null;exit:null;Text {text:"Body"}}
        UI.SideSheet {id:side;enter:null;exit:null;Text {text:"Body"}}
        UI.ModalNavigationDrawer {id:drawer;enter:null;exit:null;destinations:[{text:"Home",icon:"home"}]}
        UI.Snackbar {id:snack;enter:null;exit:null}
        UI.DatePicker {id:date;enter:null;exit:null}
        UI.TimePicker {id:time;enter:null;exit:null}
        SignalSpy {id:removeSpy;target:chip;signalName:"removed"}
        SignalSpy {id:cardSpy;target:card;signalName:"clicked"}
        SignalSpy {id:splitSpy;target:split;signalName:"actionTriggered"}
        SignalSpy {id:dateSpy;target:date;signalName:"accepted"}
        SignalSpy {id:timeSpy;target:time;signalName:"accepted"}
        Timer {interval:100;running:true;onTriggered:tests.check()}
        TestCase {
            id:tests;when:false
            function check() {
                console.log("catalogue: selection controls");
                mouseClick(checkbox);compare(checkbox.checkState,Qt.PartiallyChecked);mouseClick(checkbox);compare(checkbox.checkState,Qt.Checked);mouseClick(checkbox);compare(checkbox.checkState,Qt.Unchecked);
                checkbox.enabled=false;mouseClick(checkbox);compare(checkbox.checkState,Qt.Unchecked);
                mouseClick(radioB);verify(radioB.checked);verify(!radioA.checked);
                for(let i=0;i<5;i++){icon.size=i;compare(icon.visualHeight,[32,40,56,96,136][i]);compare(icon.visualWidth,[32,40,56,96,136][i]);}
                icon.size=1;mouseClick(icon);verify(icon.checked);compare(icon.cornerRadius,12);
                compare(toggle.thumbSize,24);mousePress(toggle);compare(toggle.thumbSize,28);mouseRelease(toggle);verify(toggle.checked);compare(toggle.height,48);
                segments.choose(0);compare(segments.selectedIndices.length,1);segments.choose(1);compare(segments.currentIndex,1);segments.multiSelect=true;segments.choose(2);compare(segments.selectedIndices.length,2);segments.choose(1);compare(segments.currentIndex,2);
                console.log("catalogue: native input and keyboard");
                field.forceActiveFocus();for(let k=0;k<6;k++)keyClick(Qt.Key_A+k);compare(field.text,"abcde");verify(field.floating);verify(field.implicitHeight>=76);
                mouseClick(chip);verify(chip.checked);chip.variant="input";mouseClick(chip,chip.width-Units.dp(17),chip.height/2);compare(removeSpy.count,1);chip.variant="filter";
                tabs.currentIndex=0;tabs.move(0,1);compare(tabs.currentIndex,2);keyClick(Qt.Key_Left);compare(tabs.currentIndex,0);
                nav.move(0,1);compare(nav.currentIndex,1);
                mouseClick(card);compare(cardSpy.count,1);
                slider.forceActiveFocus();keyClick(Qt.Key_Right);verify(slider.value>50);verify(slider.keyboardMotion);
                mouseClick(vertical,26,30);verify(vertical.value>70);mouseClick(vertical,26,270);verify(vertical.value<30);
                compare(range.first.value,25);compare(range.second.value,75);range.first.handle.forceActiveFocus();keyClick(Qt.Key_Right);verify(range.first.value>25);compare(range.second.value,75);
                mouseClick(list);verify(list.expanded);wait(300);verify(list.height>56);
                console.log("catalogue: date validation and range selection");
                verify(date.parseDate("2024-02-29")!==null);compare(date.parseDate("2025-02-29"),null);compare(date.parseDate("2024-13-01"),null);compare(date.parseDate("1800-01-01"),null);
                date.range=true;date.open();wait(40);date.choose(new Date(2026,9,25));verify(date.choosingEnd);date.choose(new Date(2026,9,20));compare(date.draftDate.getDate(),20);compare(date.draftEnd.getDate(),25);date.commit();compare(dateSpy.count,1);verify(!date.visible);
                console.log("catalogue: time dial and input");
                time.use24Hour=false;time.hour=15;time.open();wait(30);time.setHour(4);compare(time.draftHour,16);time.draftMinute=45;time.commit();compare(time.hour,16);compare(time.minute,45);compare(timeSpy.count,1);
                time.use24Hour=true;time.open();wait(30);time.setHour(23);compare(time.draftHour,23);time.commit();compare(time.hour,23);
                time.mode="input";time.open();wait(30);const minuteInput=findChild(time.contentItem,"minuteInput");verify(minuteInput!==null);minuteInput.text="99";verify(!time.validInput);time.commit();verify(time.visible);minuteInput.text="30";verify(time.validInput);time.commit();compare(time.minute,30);
                console.log("catalogue: popups");
                dialog.open();wait(20);verify(dialog.visible);dialog.acceptEnabled=false;dialog.accept();verify(dialog.visible);dialog.acceptEnabled=true;dialog.accept();verify(!dialog.visible);
                dialog.open();wait(20);keyClick(Qt.Key_Escape);wait(20);verify(!dialog.visible);
                for(const popup of [bottom,side,drawer]){popup.open();wait(30);verify(popup.visible);keyClick(Qt.Key_Escape);wait(30);verify(!popup.visible);}
                snack.show("First");snack.show("Second","Undo");compare(snack.queue.length,1);snack.close();wait(30);verify(snack.visible);compare(snack.text,"Second");snack.close();
                split.menu.popup();wait(30);verify(split.menu.visible);mouseClick(split.menu.itemAt(1));compare(splitSpy.count,1);split.menu.close();
                console.log("MATERIAL_CATALOGUE_RUNTIME_PASS");Qt.quit();
            }
        }
    }
}
