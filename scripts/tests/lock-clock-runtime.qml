import QtQuick
import QtTest
import Quickshell
import "modules/lock" as Lock
import "modules/settings" as Settings
ShellRoot {
 Settings.SettingsApp {id:settings;page:"appearance"}
 function find(item,name){if(item.objectName===name)return item;for(const child of item.children ?? []){const r=find(child,name);if(r)return r;}return null;}
 TestCase {id:test;when:false
  function check(){
   const content=settings.settingsWindow.contentItem,preview=find(content,"lockscreenWallpaperPreview"),hours=find(preview,"lockClockHours"),slider=find(content,"lockscreenClockSize");
   verify(!!slider);compare(slider.from,0.75);compare(slider.to,2);const tone=find(preview,"lockscreenClockTone");verify(!!tone);
   // White on dark wallpapers, a dark palette tone on light ones.
   const ink=c=>0.2126*c.r+0.7152*c.g+0.0722*c.b;
   console.log("CLOCK_TONE",tone.luminance,tone.light,hours.color);
   if(tone.light)verify(ink(hours.color)<0.3);else compare(hours.color.toString(),"#ffffff");
   const face=hours.parent.parent.parent,wasLight=face.onLight;
   face.onLight=true;wait(800);verify(ink(hours.color)<0.3,"onLight clock is not dark: "+hours.color);
   face.onLight=false;wait(800);compare(hours.color.toString(),"#ffffff");
   face.onLight=Qt.binding(()=>tone.light);
   const base=hours.font.pixelSize;
   // Change only the preview component instance; never persist a test setting.
   face.sizeScale=1.5;wait(100);console.log("CLOCK_SCALE",base,face.clockFont.pixelSize,hours.font.pixelSize,face.sizeScale);compare(hours.font.pixelSize,Math.round(face.clockFont.pixelSize*1.5));
   face.sizeScale=1;wait(100);
   // Each Pixel style resolves to its font, or to the clock font when missing.
   const flex=face.clockFont.family;
   for(const style of ["calligraphy","flex","growth","handwriting","inflate","numOverlap"]){
    face.clockStyle=style;wait(50);
    console.log("CLOCK_STYLE",style,face.resolvedFamily,face.styleAvailable);
    if(!face.styleAvailable)compare(face.resolvedFamily,flex);
    if(style==="flex"||style==="numOverlap"){verify(face.styleAvailable);verify(face.resolvedFamily.startsWith(flex));}
   }
   // NumOverlap draws separate digits with the minutes pulled into the hours.
   const minutes=find(face,"lockClockMinutes");
   verify(!hours.visible);
   const hoursLine=hours.parent,minutesLine=minutes.parent;
   verify(minutesLine.y<hoursLine.y+hoursLine.height-face.pixelSize*0.3);
   preview.grabToImage(result=>result.saveToFile("/tmp/alvarium-numoverlap-clock.png"));wait(300);
   face.clockStyle="flex";wait(50);verify(hours.visible);
   preview.grabToImage(result=>result.saveToFile("/tmp/alvarium-elevated-clock.png"));wait(300);
   console.log("LOCK_CLOCK_RUNTIME_PASS");
  }
 }
 Timer {running:true;interval:1800;onTriggered:{try{test.check();}catch(error){console.log("LOCK_CLOCK_RUNTIME_FAIL",error,error.stack);}finally{Qt.quit();}}}
 Component.onCompleted:settings.open()
}
