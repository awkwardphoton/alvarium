import QtQuick
import "../modules/login" as Login
Login.LoginScene {
 backend: sddm
 users: userModel
 sessions: sessionModel
 // theme.conf paths are relative to the theme root, not to LoginScene's folder.
 wallpaper: config.stringValue("Wallpaper") ? Qt.resolvedUrl(config.stringValue("Wallpaper")) : ""
 avatarSource: config.stringValue("Avatar") ? Qt.resolvedUrl(config.stringValue("Avatar")) : ""
 clockScale: Number(config.stringValue("ClockScale")) || 2
 // alvarium-boot-handoff writes the time Plymouth handed off; a fresh stamp means this
 // greeter is the first thing after boot. Needs GreeterEnvironment=QML_XHR_ALLOW_FILE_READ=1.
 bootIntro: {
  const request = new XMLHttpRequest();
  try { request.open("GET", "file:///run/alvarium-boot-handoff", false); request.send(); } catch (_) { return false; }
  const stamp = Number(request.responseText);
  return stamp > 0 && Math.abs(Date.now() / 1000 - stamp) < 20;
 }
}
