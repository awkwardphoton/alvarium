import QtQuick
import QtQuick.Controls as Controls
import QtTest
import Quickshell
import "modules/bar" as Bar

// The Muse call screen, driven by the gadget's events alone: it never calls
// MuseCall.start(), which would ring your real Muse. Set MUSE_CAPTURE to a
// directory to save a picture of each state.
Scope {
    Controls.ApplicationWindow {
        id: window
        visible: true; width: 420; height: 800
        color: Colors.surface
        Bar.MuseCallCard { id: card; anchors.centerIn: parent; height: 600; width: 300 }
        // The floating call bar is a layer window, so only on Wayland.
        Loader { id: barLoader; source: Quickshell.env("QT_QPA_PLATFORM") === "wayland" ? "modules/bar/MuseCallBar.qml" : "" }
        Loader { id: windowLoader; source: Quickshell.env("QT_QPA_PLATFORM") === "wayland" ? "modules/bar/MuseCallWindow.qml" : "" }
        Timer { interval: 300; running: true; onTriggered: tests.check() }
        TestCase {
            id: tests; when: false
            function find(item, name) { if (item.objectName === name) return item; for (const child of item.children ?? []) { const found = find(child, name); if (found) return found; } return null; }
            function snap(name) {
                const dir = Quickshell.env("MUSE_CAPTURE");
                if (!dir) return;
                wait(1200);
                let done = false;
                card.grabToImage(result => { result.saveToFile(dir + "/" + name + ".png"); done = true; });
                tryVerify(() => done, 3000);
            }
            function check() {
                MuseCall.handle('{"event": "state", "state": "connecting"}');
                compare(find(card, "museCallStatus").text, "Calling…");
                snap("connecting");
                MuseCall.handle('{"event": "state", "state": "listening"}');
                verify(MuseCall.active);
                verify(MuseCall.connectedAt > 0);
                compare(find(card, "museCallStatus").text, "0:00");
                verify(find(card, "museCallMute").visible);
                verify(find(card, "museCallHangUp").active);
                MuseCall.handle('{"event": "state", "state": "speaking"}');
                MuseCall.handle('{"event": "caption", "text": "Hi! It is a cold, bright afternoon here. What are you up to?"}');
                snap("speaking");
                // Muting comes back from the gadget as an event.
                MuseCall.handle('{"event": "muted", "muted": true}');
                verify(MuseCall.muted);
                compare(find(card, "museCallMuteButton").checked, true);
                MuseCall.handle('{"event": "muted", "muted": false}');
                compare(find(card, "museCallMuteButton").checked, false);
                // The call floats in its own window, inside the screen and below the top bar.
                if (windowLoader.item) {
                    tryCompare(windowLoader.item, "visible", true, 2000);
                    const floating = find(windowLoader.item.contentItem, "museCallWindowCard");
                    wait(600);
                    verify(floating.x >= 0 && floating.x + floating.width <= windowLoader.item.width);
                    verify(floating.y >= Units.topBarHeight && floating.y + floating.height <= windowLoader.item.height);
                    fuzzyCompare(floating.height / floating.width, 2, 0.01);
                    const dir = Quickshell.env("MUSE_CAPTURE");
                    if (dir) { let done = false; floating.grabToImage(r => { r.saveToFile(dir + "/window.png"); done = true; }); tryVerify(() => done, 3000); }
                }
                // Minimised, the call screen gives way to the call bar.
                MuseCall.minimise();
                verify(MuseCall.minimised);
                if (barLoader.item) {
                    tryCompare(barLoader.item, "visible", true, 2000);
                    if (windowLoader.item) tryCompare(windowLoader.item, "visible", false, 2000);
                    const bar = find(barLoader.item.contentItem, "museCallBar");
                    wait(900);
                    compare(find(bar, "museCallBarDetail").text.split(" · ")[1], "Speaking");
                    const dir = Quickshell.env("MUSE_CAPTURE");
                    if (dir) { let done = false; bar.grabToImage(r => { r.saveToFile(dir + "/bar.png"); done = true; }); tryVerify(() => done, 3000); }
                }
                MuseCall.minimised = false;
                // A video call swaps to Muse's picture with the dark bar.
                MuseCall.video = true;
                verify(card.videoMode);
                tryVerify(() => find(card, "museCallVoice").visible, 2000);
                snap("video");
                MuseCall.video = false;
                MuseCall.handle('{"event": "ended", "reason": "hung up"}');
                verify(!MuseCall.active);
                verify(find(card, "museCallStatus").text.startsWith("Call ended"));
                snap("ended");
                MuseCall.minimise();
                MuseCall.dismiss();
                compare(MuseCall.state, "idle");
                // A finished call doesn't leave the bar behind.
                verify(!MuseCall.minimised);
                // Hey Muse: listening shows no call screen, and its own stop
                // or failure never becomes a call screen either.
                verify(!Assistant.museWakeWord);
                MuseCall.connectedAt = 0;
                MuseCall.state = "waiting";
                verify(!MuseCall.shown && !MuseCall.active);
                MuseCall.handle('{"event": "error", "message": "Hey Muse isn\'t set up"}');
                compare(MuseCall.state, "waiting");
                compare(MuseCall.wakeError, "Hey Muse isn't set up");
                MuseCall.handle('{"event": "ended", "reason": "hung up"}');
                compare(MuseCall.state, "waiting");
                MuseCall.handle('{"event": "state", "state": "waiting"}');
                verify(!MuseCall.connectedAt);
                // A wake becomes a voice call with the call screen.
                MuseCall.wakeError = "";
                MuseCall.handle('{"event": "woke"}');
                compare(MuseCall.state, "connecting");
                verify(MuseCall.shown && !MuseCall.video);
                MuseCall.handle('{"event": "state", "state": "listening"}');
                verify(MuseCall.connectedAt > 0);
                // A false wake that heard nothing more goes quietly.
                MuseCall.handle('{"event": "ended", "reason": "no_speech"}');
                compare(MuseCall.state, "idle");
                console.log("MUSE_CALL_RUNTIME_PASS"); Qt.quit();
            }
        }
    }
}
