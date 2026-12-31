import QtQuick
import QtQuick.Window
import QtTest
import "modules/login/styles"

// Copied into an exported SDDM theme by scripts/render-login and run there.
// The ids below stand in for SDDM's context objects, so the real Main.qml and
// theme.conf are exercised. @OUT@ is replaced with the screenshot prefix.
Item {
 id: surface
 width: 1920; height: 1080

 QtObject {
  id: config
  property var values: ({})
  function stringValue(key) { return values[key] || ""; }
  Component.onCompleted: {
   const request = new XMLHttpRequest();
   request.open("GET", Qt.resolvedUrl("theme.conf"), false);
   request.send();
   for (const line of request.responseText.split("\n")) {
    const match = line.match(/^([^=\[]+)=(.*)$/);
    if (match) values[match[1].trim()] = match[2].trim();
   }
  }
 }
 QtObject {
  id: sddm
  property bool canReboot: true
  property bool canPowerOff: true
  signal loginFailed()
  signal loginSucceeded()
  function login(user, password, session) {}
  function reboot() {}
  function powerOff() {}
 }
 QtObject {
  id: keyboard
  property var layouts: [{shortName: "gb", longName: "English (UK)"}, {shortName: "us", longName: "English (US)"}]
  property int currentLayout: 0
  property bool capsLock: false
 }
 ListModel { id: userModel; property int lastIndex: 0; ListElement { name: "jordan"; realName: "jordan"; icon: "" } }
 ListModel { id: twoUsers; property int lastIndex: 0; ListElement { name: "jordan"; realName: "jordan"; icon: "" } ListElement { name: "guest"; realName: "Guest"; icon: "" } }
 ListModel { id: sessionModel; property int lastIndex: 0; ListElement { name: "Hyprland" } ListElement { name: "Hyprland (uwsm-managed)" } ListElement { name: "Sway" } }

 Loader { id: loader; anchors.fill: parent }

 TestCase {
  name: "AlvariumLoginRender"
  when: windowShown
  readonly property string prefix: "@OUT@"

  function walk(item, test, out) { if (test(item)) out.push(item); for (const child of item.children || []) walk(child, test, out); return out; }
  function find(name) { return walk(loader.item, i => i.objectName === name, [])[0] || null; }
  function shown(item) { for (let i = item; i; i = i.parent) if (!i.visible || i.opacity <= 0.01) return false; return true; }
  function shot(label) {
   wait(1000);
   let saved = false;
   verify(surface.Window.window.contentItem.grabToImage(r => { saved = r.saveToFile(prefix + label + ".png"); }));
   tryVerify(() => saved, 5000);
  }
  // No visible text may render as pure black: that only happens when a color role fails to resolve.
  function checkText(state) {
   const texts = walk(loader.item, i => i.toString().startsWith("QQuickText") && i.text && shown(i), []);
   verify(texts.length > 0, state + ": no visible text");
   for (const text of texts)
    verify(String(text.color) !== "#000000", state + ": text \"" + text.text + "\" is black");
  }
  function load() {
   loader.source = "";
   loader.source = Qt.resolvedUrl("Main.qml");
   tryVerify(() => loader.status === Loader.Ready, 5000);
   return loader.item;
  }

  function test_1_wallpaper() {
   const scene = load();
   if (!config.stringValue("Wallpaper")) skip("theme.conf has no wallpaper");
   const image = walk(scene, i => i.toString().startsWith("QQuickImage") && String(i.source).endsWith(config.stringValue("Wallpaper")), [])[0];
   verify(image, "no Image uses the configured wallpaper");
   tryVerify(() => image.status === Image.Ready, 5000, "wallpaper did not load from " + image.source);
  }
  // White clock on dark wallpapers, a dark palette tone on light ones.
  function test_1b_clock_tone() {
   const scene = load();
   if (!config.stringValue("Wallpaper")) skip("theme.conf has no wallpaper");
   const tone = find("clockTone");
   verify(tone);
   tryVerify(() => tone.luminance >= 0, 5000, "wallpaper luminance was never measured");
   const hours = find("lockClockHours"), date = find("loginDate");
   wait(1000);
   const ink = c => 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;
   console.log("CLOCK_TONE luminance", tone.luminance.toFixed(3), "light", tone.light, "ink", hours.color, date.color);
   if (tone.light) {
    verify(ink(hours.color) < 0.3, "clock stays light on a light wallpaper");
    verify(ink(date.color) < 0.3, "date stays light on a light wallpaper");
   } else {
    compare(String(hours.color), "#ffffff");
    compare(String(date.color), "#ffffff");
   }
  }
  function test_2_single_account() {
   const scene = load();
   shot("1-idle");
   checkText("idle");
   scene.reveal();
   tryVerify(() => scene.loginName === "jordan", 2000, "single account was not selected automatically");
   shot("2-password");
   checkText("password");
   find("password").text = "x";
   keyboard.capsLock = true;
   sddm.loginFailed();
   verify(scene.messageIsError);
   shot("3-failed");
   checkText("failed");
   keyboard.capsLock = false;
   find("password").text = "hunter2";
   shot("4-ready");
  }
  function test_3_multiple_accounts() {
   const scene = load();
   scene.users = twoUsers;
   scene.reveal();
   wait(200);
   compare(scene.loginName, "", "picker should show with several accounts");
   shot("5-accounts");
   checkText("accounts");
   scene.selectUser("jordan", "jordan", "");
   find("password").text = "hunter2";
   mouseClick(find("sessionChoice"));
   shot("6-session-menu");
  }
  function test_4_power_dialog() {
   const scene = load();
   scene.reveal();
   const dialog = Array.from(scene.resources).find(o => o.objectName === "powerDialog");
   verify(dialog);
   dialog.action = "shut down";
   dialog.open();
   shot("7-power");
  }
  function test_5_compact() {
   surface.width = 600; surface.height = 900;
   const scene = load();
   scene.reveal();
   tryVerify(() => scene.loginName === "jordan", 2000);
   shot("8-compact");
   checkText("compact");
   surface.width = 1920; surface.height = 1080;
  }

  // Stage 2 of the boot: the dot from Plymouth, the burst, the shapes leaving, the clock.
  function test_9_boot_intro() {
   const scene = load();
   scene.bootIntro = true;
   tryVerify(() => find("bootIntro") !== null, 5000);
   const intro = find("bootIntro");
   for (const moment of [0.1, 0.5, 1.1, 1.6, 2.1, 2.5]) {
    intro.seek(moment);
    shot("9-intro-" + moment.toFixed(1));
   }
   intro.seek(intro.total);
   tryVerify(() => find("bootIntro") === null, 2000);
   compare(scene.entranceProgress, 1);
   shot("9-intro-done");
   checkText("after the boot intro");
  }
 }
}
