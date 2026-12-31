import QtQuick
import QtQuick.Controls
import QtQuick.Window

ApplicationWindow {
    width: 1280; height: 720; visible: true
    title: "Alvarium login preview — any password simulates failure"
    QtObject {
        id: mock
        property bool canReboot: true
        property bool canPowerOff: true
        signal loginFailed()
        signal loginSucceeded()
        function login(user, password, session) { failure.restart(); }
        function reboot() { greeter.message = "Preview: restart requested"; }
        function powerOff() { greeter.message = "Preview: shutdown requested"; }
    }
    Timer { id: failure; interval: 800; onTriggered: mock.loginFailed() }
    ListModel { id: people; property int lastIndex: 0; ListElement { name: "jordan"; icon: "" } }
    ListModel { id: desktops; property int lastIndex: 0; ListElement { name: "Hyprland" } ListElement { name: "Plasma (Wayland)" } }
    Timer {
        interval: 300; running: true
        onTriggered: { greeter.reveal(); greeter.selectUser("jordan", "Jordan", ""); capture.restart(); }
    }
    Timer {
        id: capture; interval: 700
        onTriggered: {
            function find(item) {
                if (item.objectName === "password") return item;
                for (const child of item.children || []) { const found = find(child); if(found) return found; }
                return null;
            }
            const password = find(greeter);
            password.text = "test";
            submitLater.restart();
        }
    }
    Timer { id: submitLater; interval: 500; onTriggered: { greeter.grabToImage(result => result.saveToFile("/tmp/alvarium-login.png")); delaySubmit.restart(); } }
    Timer { id: delaySubmit; interval: 200; onTriggered: { greeter.submit(); verify.restart(); } }
    Timer {
        id: verify; interval: 1200
        onTriggered: {
            if (greeter.busy || greeter.message !== "Couldn’t sign in. Please try again.") throw new Error("Failed login did not recover");
            console.log("PASS: user selection, password submission, failed-login recovery"); Qt.quit();
        }
    }
    Main {
        id: greeter; anchors.fill: parent
        backend: mock; users: people; sessions: desktops
        wallpaper: Qt.resolvedUrl("wallpaper.png")
        avatarSource: Qt.resolvedUrl("../assets/avatars/owl.png")
        accent: "#feb0d2"
    }
}
