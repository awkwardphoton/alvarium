import QtQuick
import QtQuick.Controls
import QtTest
import Quickshell
import "modules/bar" as Bar
ShellRoot {
 QtObject {id:mockAudio;property real volume:0.36;property bool muted:false}
 ApplicationWindow {
  id:window;visible:true;width:320;height:600;title:"Alvarium volume preview";color:"#888888"
  Bar.VolumePopupContent {id:popup;anchors.centerIn:parent;width:implicitWidth;height:implicitHeight;audio:mockAudio}
 }
 SignalSpy {id:dismissSpy;target:popup;signalName:"dismissRequested"}
 TestCase {id:test;when:false
 function check(){
  console.log("VOLUME_GEOMETRY",popup.contentPadding,popup.volumeSlider.trackHeight,popup.volumeSlider.value,popup.audio,popup.width,popup.height);compare(popup.contentPadding,8);compare(popup.volumeSlider.trackHeight,40);compare(popup.volumeSlider.orientation,Qt.Vertical);
  compare(popup.muteButton.visualHeight,40);compare(popup.volumeSlider.value,36);
  mouseClick(popup.muteButton);wait(100);console.log("MUTE",mockAudio.muted,popup.muteButton.checked);verify(mockAudio.muted);mouseClick(popup.muteButton);wait(100);console.log("UNMUTE",mockAudio.muted,popup.muteButton.checked);verify(!mockAudio.muted);
  mouseClick(popup.volumeSlider,popup.volumeSlider.width/2,popup.volumeSlider.height*0.35);wait(150);
  console.log("SLIDER_MOVE",mockAudio.volume,popup.volumeSlider.value);verify(mockAudio.volume>0.5 && mockAudio.volume<0.8);
  mockAudio.volume=0.42;wait(200);console.log("EXTERNAL_VOLUME",popup.volumeSlider.value);compare(popup.volumeSlider.value,42);
  popup.grabToImage(result=>result.saveToFile("/tmp/alvarium-volume-popup.png"));wait(300);
  console.log("VOLUME_POPUP_RUNTIME_PASS");
 }
 }
 Timer {interval:1000;running:true;onTriggered:{try{test.check();}catch(error){console.log("VOLUME_POPUP_RUNTIME_FAIL",error,error.stack);}finally{Qt.quit();}}}
}
