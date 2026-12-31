// Copy to the Alvarium root. Use /tmp/nebula-index-runtime.ini and a 64-file
// test library at /tmp/alvarium-music-benchmark/library (title tag Runtime).
// Set ALVARIUM_MUSIC_CACHE=/tmp/alvarium-music-benchmark/cache; opens on workspace 9.
import QtQuick
import QtTest
import Quickshell
import "modules/music" as Music
ShellRoot {
 Music.MusicPlayer {id:music;preferencesLocation:"file:///tmp/nebula-index-runtime.ini";artistImagesEnabled:false;ipcTarget:"nebula-index-test";mprisServiceName:"NebulaIndexTest"}
 TestCase {id:test;when:false
 function check(){
  compare(music.tracks.length,64);compare(music.scanStatus,"");compare(music.message,"");compare(music.tracks[0].title,"Runtime");
  music.changePage("Songs");wait(200);compare(music.filteredTracks.length,64);
  console.log("NEBULA_INDEX_RUNTIME_PASS");
 }
 }
 Timer {running:true;interval:2000;onTriggered:{try{test.check();}catch(error){console.log("NEBULA_INDEX_RUNTIME_FAIL",error,error.stack);}finally{Qt.quit();}}}
}
