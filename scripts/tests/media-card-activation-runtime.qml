import QtQuick
import QtQuick.Controls as Controls
import QtTest
import Quickshell
import "."
import "modules/bar" as Bar
import "modules/bar/MediaWindowMatch.js" as Match
Scope {
 Controls.ApplicationWindow {
    id:window;visible:true;width:500;height:300
    property int opens:0
    QtObject {
        id:mockPlayer
        property bool isPlaying:false
        property bool canTogglePlaying:true
        property bool canGoNext:true
        property bool canGoPrevious:true
        property bool canSeek:true
        property bool lengthSupported:true
        property bool positionSupported:true
        property bool shuffleSupported:true
        property bool canControl:true
        property bool shuffle:false
        property real length:100
        property real position:50
        property string identity:"Test player"
        property string desktopEntry:"test.player"
        property int toggles:0
        property int skips:0
        function togglePlaying(){toggles++}
        function previous(){skips++}
        function next(){skips++}
    }
    Bar.NowPlayingTile { id:card;width:400;height:176;player:mockPlayer;activateAction:()=>window.opens++ }
    Timer {interval:200;running:true;onTriggered:tests.check()}
    TestCase {
        id:tests;when:false
        function check() {
            console.log("media: background",!!card.player);mouseClick(card,180,20);compare(window.opens,1);
            console.log("media: play");mouseClick(findChild(card,"mediaPlayPause"));compare(mockPlayer.toggles,1);compare(window.opens,1);
            mouseClick(findChild(card,"mediaPrevious"));mouseClick(findChild(card,"mediaNext"));compare(mockPlayer.skips,2);compare(window.opens,1);
            mouseClick(findChild(card,"mediaShuffle"));verify(mockPlayer.shuffle);compare(window.opens,1);
            mouseClick(findChild(card,"mediaSeek"),50,16);compare(window.opens,1);
            mockPlayer.canTogglePlaying=false;mouseClick(findChild(card,"mediaPlayPause"));compare(window.opens,1);
            console.log("media: matching");const windows=[{appId:"chrome",title:"Other tab"},{appId:"chrome",title:"The song - YouTube Music"},{appId:"editor",title:"The song"}];
            compare(Match.find(windows,{desktopEntry:"chrome.desktop",identity:"YouTube Music",trackTitle:"The song"},"").title,windows[1].title);
            compare(Match.find(windows,{desktopEntry:"unknown",identity:"Unknown",trackTitle:"The song"},""),null);
            compare(Match.find([{appId:"quickshell",title:"Nebula Music Player"}],{desktopEntry:"org.alvarium.Music",identity:"Nebula Music Player"},"").title,"Nebula Music Player");
            console.log("MEDIA_CARD_ACTIVATION_RUNTIME_PASS");Qt.quit();
        }
    }
 }
}
