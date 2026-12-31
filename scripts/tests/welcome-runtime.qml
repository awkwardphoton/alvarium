import QtQuick
import QtTest
import Quickshell
import "modules/accounts" as Accounts

// The Welcome screen against a fake /etc (ALVARIUM_ACCOUNT_ROOT, set by
// run-welcome-runtime): a cancelled grown-up request explains itself, and
// choosing a child, once confirmed, records it. Commands stand in for pkexec.
ShellRoot {
    Accounts.Welcome { id: welcome; quitWhenDone: false }
    function find(item, name) { if (item.objectName === name) return item; for (const child of item.children ?? []) { const found = find(child, name); if (found) return found; } return null; }
    readonly property string helper: decodeURIComponent(Qt.resolvedUrl("scripts/alvarium-account").toString().replace(/^file:\/\//, ""))
    TestCase {
        id: test; when: false
        property string step: ""
        function check() {
            const content = welcome.window.contentItem;
            const service = welcome.service;
            step = "accounts load";
            tryVerify(() => service.accounts.length === 2, 3000);
            compare(service.currentUser, "riley");
            compare(service.current.type, "none");
            const capture = Quickshell.env("WELCOME_CAPTURE");
            if (capture) { wait(800); find(content, "welcomeStage").grabToImage(result => result.saveToFile(capture)); wait(300); }

            step = "a grown-up request that is cancelled says so";
            service.adminCommand = ["sh", "-c", "exit 126", "--"];
            mouseClick(find(content, "welcomeAdult"));
            tryVerify(() => !service.busy, 3000);
            compare(service.error, "Cancelled.");
            verify(find(content, "welcomeError").visible);

            step = "choosing a child asks first, then records it";
            service.restrictCommand = ["env", "PKEXEC_UID=1001", helper, "restrict-self"];
            welcome.input(Qt.Key_Right);
            compare(welcome.focusIndex, 1);
            welcome.input(Qt.Key_Return);
            compare(welcome.stage, "confirm-child");
            tryVerify(() => welcome.confirmDialog.opened, 2000, "the confirm dialog opens");
            welcome.confirmDialog.accept();
            tryVerify(() => welcome.stage === "done", 3000, "the account is set up");
            tryVerify(() => service.current?.type === "child", 3000);
            console.log("WELCOME_RUNTIME_PASS");
        }
    }
    Timer { running: true; interval: 500; onTriggered: { try { test.check(); } catch (error) { console.log("WELCOME_RUNTIME_FAIL", test.step, error, error.stack); } finally { Qt.quit(); } } }
}
