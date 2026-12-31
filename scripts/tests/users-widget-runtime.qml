import QtQuick
import QtTest
import Quickshell
import "modules/desktop" as Desktop

// The users widget puts you first, fits as many faces as there's room for,
// falls back to an initial without a picture, and its buttons lock and switch,
// add an account in a terminal and open the user settings.
ShellRoot {
    readonly property string me: Quickshell.env("USER")
    readonly property var people: [
        {name: "zoe", fullName: "Zoe Hart", avatar: "/nonexistent/zoe.png"},
        {name: me, fullName: "Jordan Example", avatar: Quickshell.shellDir + "/assets/avatars/owl.png"},
        {name: "amir", fullName: "Amir Khan", avatar: ""}
    ]
    FloatingWindow {
        implicitWidth: 720; implicitHeight: 260; color: "#303030"
        Item {
            id: canvas
            anchors.fill: parent
            Desktop.UsersWidget { id: small; x: 20; y: 20; width: 192; height: 192; sample: people; dryRun: true }
            Desktop.UsersWidget { id: wide; x: 236; y: 20; width: 400; height: 192; columns: 4; sample: people; dryRun: true }
            Desktop.UsersWidget { id: live; x: 20; y: 20; width: 192; height: 192; visible: false; dryRun: true }
        }
    }
    function findAll(item, name, found) { if (item.objectName === name) found.push(item); for (const child of item.children ?? []) findAll(child, name, found); return found; }
    TestCase {
        id: test; when: false
        function check() {
            compare(small.radius, Units.dp(12), "Card corners"); compare(small.radius, DesktopStyle.cardRadius);
            compare(small.users[0].name, me, "you come first");
            compare(small.users.map(user => user.name).slice(1).join(), "amir,zoe");
            let faces = findAll(small, "userFace", []);
            compare(faces.length, 1, "small, only you");
            verify(faces[0].current);
            tryCompare(findAll(faces[0], "userPicture", [])[0], "status", Image.Ready);
            faces = findAll(wide, "userFace", []);
            verify(faces.length >= 2, "wide, others fit beside you");
            verify(!faces[1].current);
            // Without a picture, an initial.
            compare(findAll(faces[1], "userPicture", [])[0].status, Image.Null);
            mouseClick(findAll(small, "switchUser", [])[0]);
            verify(small.lastCommand.endsWith("/scripts/switch-user"));
            small.lastCommand = "";
            mouseClick(faces[0]);
            compare(wide.lastCommand, "", "your own face does nothing");
            mouseClick(faces[1]);
            verify(wide.lastCommand.endsWith("/scripts/switch-user"), "someone else's face switches");
            mouseClick(findAll(small, "addUser", [])[0]);
            verify(small.lastCommand.startsWith("kitty --title Add a user ") && small.lastCommand.endsWith("/scripts/add-user"));
            mouseClick(findAll(small, "userSettings", [])[0]);
            verify(small.lastCommand.endsWith("call settings openPage user"));
            // The live list comes from the system's accounts.
            tryVerify(() => live.users.some(user => user.name === me), 3000, "reads the accounts");
            verify(live.users.every(user => user.name !== "root" && user.name !== "nobody"));
            const capture = Quickshell.env("USERS_CAPTURE");
            if (capture) { wait(600); canvas.grabToImage(result => result.saveToFile(capture)); wait(600); }
            console.log("USERS_WIDGET_RUNTIME_PASS");
        }
    }
    Timer { running: true; interval: 1200; onTriggered: { try { test.check(); } catch (error) { console.log("USERS_WIDGET_RUNTIME_FAIL", error, error.stack); } finally { Qt.quit(); } } }
    Component.onCompleted: Colors.exportSystemTheme = false
}
