import QtQuick
import QtTest
import Quickshell
import "modules/lock" as Lock
import "modules/login/styles" as LoginStyles
import "."

// The lock screen drives the shared login scene through a stand-in for PAM.
Scope {
    QtObject {
        id: auth
        property bool screensaverActive: false
        property bool busy: false
        property bool responseVisible: false
        property bool unlocking: false
        property string status: ""
        property var responses: []
        signal authenticationFailed()
        function activity() {}
        function authenticate(response) { responses = responses.concat([response]); }
    }
    FloatingWindow {
        id: window
        visible: true; implicitWidth: 1280; implicitHeight: 720
        Lock.LockContent { id: content; anchors.fill: parent; authentication: auth }
        TestCase {
        id: tests; when: false
        function find(item, name) { if (item.objectName === name) return item; for (const child of item.children ?? []) { const found = find(child, name); if (found) return found; } return null; }
        function check() {
            const scene = find(content, "lockScene");
            verify(scene, "lock content does not use the login scene");
            compare(String(LoginStyles.Theme.primary), String(Colors.primary), "scene colors do not follow the shell");
            compare(LoginStyles.Theme.mode, ColorSettings.mode);
            verify(!scene.revealed);
            // The window may not have keyboard focus; typing is covered by sddm/tests.
            scene.reveal();
            tryVerify(() => scene.loginName === (Quickshell.env("USER") || "user"), 2000, "the account was not selected");
            const password = find(scene, "password");
            password.text = "hi";
            scene.submit();
            compare(auth.responses.length, 1);
            compare(auth.responses[0], "hi");
            verify(scene.busy);
            auth.authenticationFailed();
            verify(scene.messageIsError);
            verify(!scene.busy);
            auth.status = "Verification code:";
            compare(scene.message, "Verification code:");
            auth.screensaverActive = true;
            tryVerify(() => !scene.revealed, 2000, "the screensaver did not close the panel");
            compare(password.text, "");
            auth.screensaverActive = false;
            auth.unlocking = true;
            compare(scene.message, "Welcome back");
            console.log("LOCK_SCENE_RUNTIME_PASS");
        }
        }
    }
    Timer { running: true; interval: 1500; onTriggered: { try { tests.check(); } catch (error) { console.log("LOCK_SCENE_RUNTIME_FAIL", error, error.stack); } finally { Qt.quit(); } } }
}
