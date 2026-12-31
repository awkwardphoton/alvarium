import QtQuick
import QtTest
import Quickshell
import "modules/settings" as Settings
ShellRoot {
 Settings.SettingsApp {id:settings;page:"appearance"}
 function find(item,name){if(item.objectName===name)return item;for(const child of item.children ?? []){const r=find(child,name);if(r)return r;}return null;}
 TestCase {id:test;when:false
  function check(){
   const content=settings.settingsWindow.contentItem;
   const desktop=find(content,"desktopWallpaperPreview"),lock=find(content,"lockscreenWallpaperPreview"),carousel=find(content,"suggestedWallpapers");
   console.log("PREVIEWS",!!desktop,!!lock,desktop?.lockScreen,lock?.lockScreen);verify(!!desktop && !!lock);verify(!desktop.lockScreen && lock.lockScreen);
   console.log("CAROUSEL",carousel?.count,JSON.stringify(settings.suggestedWallpapers));verify(Math.abs(desktop.width-lock.width)<=1,"Previews have equal widths");compare(desktop.wallpaper,lock.wallpaper);verify(carousel.count>0);compare(carousel.count,settings.suggestedWallpapers.length);
   verify(settings.suggestedWallpapers.every(item=>item.path.startsWith(settings.wallpaperDirectory)));
   const more=find(content,"moreWallpapers");console.log("MORE",more.enabled,JSON.stringify(more.mapToItem(content,0,0)),more.width,more.height,settings.settingsWindow.height);mouseClick(more);wait(400);console.log("PICKER",settings.wallpaperPicker.visible);verify(settings.wallpaperPicker.visible,"More wallpapers opens the picker");
   settings.wallpaperPicker.close();wait(200);
   find(content,"wallpaperPreviewRow").grabToImage(result=>result.saveToFile("/tmp/alvarium-wallpaper-previews.png"));wait(400);
   console.log("SETTINGS_WALLPAPER_RUNTIME_PASS",carousel.count);
  }
 }
 Timer {running:true;interval:1800;onTriggered:{try{test.check();}catch(error){console.log("SETTINGS_WALLPAPER_RUNTIME_FAIL",error,error.stack);}finally{Qt.quit();}}}
 Component.onCompleted:settings.open()
}
