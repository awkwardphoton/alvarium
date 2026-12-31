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
    Main {
        id: greeter; anchors.fill: parent
        backend: mock; users: people; sessions: desktops
        wallpaper: Qt.resolvedUrl("wallpaper.png")
        avatarSource: Qt.resolvedUrl("../assets/avatars/owl.png")
        accent: "#feb0d2"
    }
}
