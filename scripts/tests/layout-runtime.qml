import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import QtTest
import Quickshell
import "."
import "components" as UI
import "modules/music" as Music
import "modules/music/Queue.js" as Queue
Scope {
    Controls.ApplicationWindow {
        id:window;visible:true;width:1800;height:900
        UI.ListDetailScaffold { id:list;width:1000;height:400;resizable:true;listContent:Item { property int retained:42 } detailContent:Item {} }
        UI.SupportingPaneScaffold { id:support;y:410;width:1000;height:400;extraVisible:true;mainContent:Item {} supportingContent:Item {} extraContent:Item {} }
        UI.LayoutScaffold { id:safe;x:1100;width:600;height:400;safeLeft:20;safeRight:30;safeTop:10;safeBottom:40 }
        Music.NowPlayingView { id:now;width:1000;height:800;visible:false }
        UI.LayoutsGallery { id:gallery;visible:false;width:1000 }
        Component { id:persistentPane;UI.ListDetailScaffold { width:1000;height:400;resizable:true } }
        UI.PaneResizeHandle { id:handle;x:1700;height:300;onResizeRequested:value=>handle.value=value }
        SignalSpy { id:moveSpy;target:now;signalName:"moveRequested" }
        SignalSpy { id:removeSpy;target:now;signalName:"removeRequested" }
        Timer { interval:200;running:true;onTriggered:tests.check() }
        TestCase {
            id:tests;when:false
            function check() {
                const values=[599,600,839,840,1199,1200,1599,1600];
                const names=["compact","medium","medium","expanded","expanded","large","large","extraLarge"];
                for(let i=0;i<values.length;i++)compare(UI.LayoutTokens.widthClass(Units.dp(values[i])),names[i]);
                compare(UI.LayoutTokens.feedColumns(Units.dp(599)),1);compare(UI.LayoutTokens.feedColumns(Units.dp(1000)),3);
                compare(safe.contentItem.width,550);compare(safe.contentItem.height,350);
                const prefUrl="file:///tmp/alvarium-layout-test-"+Date.now()+".ini";
                let first=persistentPane.createObject(window,{preferenceKey:"test",preferenceLocation:prefUrl});first.preferredListWidth=412;first.paneCollapsed=true;first.savePanePreferences();first.destroy();wait(30);
                let second=persistentPane.createObject(window,{preferenceKey:"test",preferenceLocation:prefUrl});compare(second.preferredListWidth,412);verify(second.paneCollapsed);second.destroy();
                verify(list.expanded);list.width=500;wait(20);verify(!list.expanded);verify(list.canGoBack);list.goBack();verify(list.listVisible);list.showDetail();verify(list.detailVisible);
                list.width=1400;wait(20);verify(list.expanded);list.paneCollapsed=true;verify(!list.expanded);list.showList();verify(list.expanded);
                verify(support.sideBySide);support.width=500;wait(20);verify(!support.sideBySide);const host=findChild(support,"supportingPaneHost");verify(host.y>0);support.width=1800;wait(20);verify(support.showExtra);
                support.mirrored=true;wait(20);verify(findChild(support,"supportingPaneHost").x<findChild(support,"mainPaneHost").x);verify(findChild(support,"extraPaneHost").x>findChild(support,"mainPaneHost").x);
                handle.forceActiveFocus();keyClick(Qt.Key_Right);compare(handle.value,Units.dp(376));handle.mirrored=true;keyClick(Qt.Key_Right);compare(handle.value,Units.dp(360));
                handle.mirrored=false;
                mousePress(handle,24,150);mouseMove(handle,44,150,20);mouseMove(handle,84,150,20);mouseRelease(handle,84,150);verify(handle.value>Units.dp(360));
                const afterDrag=handle.value;mousePress(handle,24,150);mouseMove(handle,44,150,20);mouseMove(handle,64,150,20);mouseRelease(handle,64,150);verify(handle.value>afterDrag);verify(handle.value<=handle.maximumValue);
                let q=Queue.move([{url:"a"},{url:"a"},{url:"b"}],1,1,2);compare(q.index,2);q=Queue.remove(q.items,q.index,0);compare(q.index,1);verify(!q.restart);q=Queue.remove(q.items,q.index,1);verify(q.restart);compare(q.index,0);
                now.queue=[{title:"Song",artist:"Artist",album:"Album",duration:120},{title:"Second",artist:"Artist",duration:60}];now.track=now.queue[0];now.currentIndex=0;now.open();wait(30);verify(now.visible);wait(450);verify(findChild(now,"heroArtwork").x>0);verify(findChild(now,"heroArtwork").y>0);const reorder=findChild(now,"queueReorder0");verify(!!reorder);reorder.forceActiveFocus();keyClick(Qt.Key_Down);compare(moveSpy.count,1);compare(moveSpy.signalArguments[0][1],1);findChild(now,"queueRow0").dismiss();compare(removeSpy.count,0);wait(250);compare(removeSpy.count,1);now.width=400;wait(30);now.close();verify(!now.visible);
                console.log("LAYOUT_RUNTIME_PASS");Qt.quit();
            }
        }
    }
}
