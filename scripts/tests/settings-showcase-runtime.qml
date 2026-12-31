import QtQuick
import Quickshell
import "modules/settings" as Settings
ShellRoot {
 Settings.SettingsApp {id:settings;page:"showcase"}
 function find(item,name){if(item.objectName===name)return item;for(const child of item.children ?? []){const result=find(child,name);if(result)return result;}return null;}
 Timer {running:true;interval:1600;onTriggered:{
  const content=settings.settingsWindow.contentItem;
  const entry=find(content,"settingsNavigation-showcase"),qml=find(content,"openQmlShowcase"),web=find(content,"openWebShowcase");
  console.log(entry && entry.checked && qml?.enabled && web?.enabled ? "SETTINGS_SHOWCASE_RUNTIME_PASS" : "SETTINGS_SHOWCASE_RUNTIME_FAIL");Qt.quit();
 }}
 Component.onCompleted:settings.open()
}
