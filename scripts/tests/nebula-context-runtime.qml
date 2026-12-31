import QtQuick
import QtTest
import Quickshell
import "modules/music" as Music
ShellRoot {
    Music.MusicPlayer {
        id:music
        scanOnStart:false
        artistImagesEnabled:false
        preferencesLocation:"file:///tmp/nebula-context-test.ini"
        mprisServiceName:"NebulaContextTest"
        ipcTarget:"nebula-context-test"
    }
    function visual(item,name){if(item.objectName===name)return item;for(const child of item.children ?? []){const result=visual(child,name);if(result)return result;}return null;}
    TestCase {
        id:test;when:false
        function check(){
            music.tracks=[{url:"file:///tmp/a.flac",title:"A",artist:"Artist",album:"Album",duration:100,art:""},{url:"file:///tmp/b.flac",title:"B",artist:"Artist",album:"Album",duration:100,art:""}];
            music.changePage("Songs");wait(250);
            const song=visual(music.applicationWindow.contentItem,"nebulaSong0");
            console.log("SONG_ROW",!!song,music.tracks.length,music.filteredTracks.length,music.page);verify(!!song,"Song row exists");
            mouseClick(song,30,30,Qt.RightButton);wait(100);
            const menu=music.songContextMenu;
            console.log("SONG_MENU",!!menu,menu?.visible);verify(!!menu && menu.visible,"Right-click opens shared menu");
            compare(menu.track.url,"file:///tmp/a.flac");compare(music.currentIndex,-1);
            menu.close();wait(200);song.forceActiveFocus();keyClick(Qt.Key_Menu);wait(100);verify(menu.visible);menu.close();wait(200);
            music.queue=music.tracks.slice();music.currentIndex=0;
            music.enqueueTracks([music.tracks[1]],true);
            compare(music.queue.length,3);compare(music.queue[1].title,"B");compare(music.currentIndex,0);
            const favouriteButton=visual(music.applicationWindow.contentItem,"playbackFavourite");
            verify(!!favouriteButton);
            const wasFavourite=music.favouriteUrls.includes(music.currentTrack.url);
            mouseClick(favouriteButton);wait(100);
            compare(music.favouriteUrls.includes(music.currentTrack.url),!wasFavourite);
            mouseClick(favouriteButton);wait(100);
            compare(music.favouriteUrls.includes(music.currentTrack.url),wasFavourite);
            const view=visual(music.applicationWindow.contentItem,"nebulaNowPlaying");view.open();wait(500);
            const queueFavourite=visual(music.applicationWindow.contentItem,"queueFavourite0");verify(!!queueFavourite);
            mouseClick(queueFavourite);wait(100);compare(music.favouriteUrls.includes(music.queue[0].url),!wasFavourite);
            mouseClick(queueFavourite);wait(100);view.close();wait(500);
            music.changePage("Artists");wait(250);
            const artist=visual(music.applicationWindow.contentItem,"nebulaGroup-Artist");verify(!!artist);
            mouseClick(artist,40,40,Qt.RightButton);wait(100);verify(music.groupContextMenu.visible);music.groupContextMenu.close();wait(200);
            const playlistId=music.playlistName("","Context test","");music.changePage("Playlists");wait(200);
            const playlist=visual(music.applicationWindow.contentItem,"nebulaPlaylist-"+playlistId);verify(!!playlist);
            mouseClick(playlist,30,30,Qt.RightButton);wait(100);verify(music.playlistContextMenu.visible);music.playlistContextMenu.close();
            console.log("NEBULA_CONTEXT_RUNTIME_PASS");
        }
    }
    Timer {interval:500;running:true;onTriggered:{try{test.check();}catch(e){console.error("NEBULA_CONTEXT_RUNTIME_FAIL",e,e.stack);}Qt.quit();}}
}
