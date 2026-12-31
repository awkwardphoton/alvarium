import QtQuick
import QtTest
import Quickshell
import "."
import "modules/music" as Music
Scope {
 Music.MusicPlayer { id:music }
 Timer {interval:250;running:true;onTriggered:tests.check()}
 TestCase {
    id:tests;when:false
    function check() {
        const window=music.applicationWindow,bar=findChild(window.contentItem,"nebulaPlayback"),transport=findChild(window.contentItem,"playbackTransport"),left=findChild(window.contentItem,"playbackLeft"),right=findChild(window.contentItem,"playbackRight");
        console.log("controls objects",!!window,!!bar,!!transport,!!left,!!right);verify(!!window);verify(!!transport);
        for(const width of [1180,1000,800,799,600,360]) {
            window.width=width;wait(50);console.log("controls geometry",width,bar.width,transport.x,transport.width,left.x,left.width,right.x,right.width);
            verify(Math.abs(transport.x+transport.width/2-bar.width/2)<=0.51,"transport centered at "+width);
            verify(left.x+left.width+15<=transport.x,"left content fits at "+width);
            verify(transport.x+transport.width+15<=right.x,"right content fits at "+width);
            const play=findChild(window.contentItem,"playPauseButton"),point=play.mapToItem(bar,play.width/2,0);
            console.log("play center",point.x,bar.width/2);verify(Math.abs(point.x-bar.width/2)<=0.51,"play button centered at "+width);
        }
        console.log("MUSIC_CONTROLS_RUNTIME_PASS");Qt.quit();
    }
 }
}
