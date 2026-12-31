import QtQuick
import QtQuick.Controls
import QtTest
import Quickshell
import "modules/settings" as Settings

// Settings › Accounts against a fake /etc (ALVARIUM_ACCOUNT_ROOT, set by
// run-accounts-page-runtime), with the helper run directly instead of
// through pkexec: lists people, changes a type, and adds a child's account.
ShellRoot {
    ApplicationWindow {
        id: window
        visible: true
        width: 820; height: 760
        Settings.AccountsPage { id: page; objectName: "accountsStage"; anchors.fill: parent; anchors.margins: 24 }
    }
    function find(item, name) { if (item.objectName === name) return item; for (const child of item.children ?? []) { const found = find(child, name); if (found) return found; } return null; }
    readonly property string helper: decodeURIComponent(Qt.resolvedUrl("scripts/alvarium-account").toString().replace(/^file:\/\//, ""))
    TestCase {
        id: test; when: false
        property string step: ""
        function check() {
            const service = page.service;
            step = "accounts are listed, you first";
            tryVerify(() => service.accounts.length === 2, 3000);
            compare(service.currentUser, "jordan");
            wait(500);  // the installed check has run; this machine may not have it installed
            page.installed = true;
            service.adminCommand = [helper];

            step = "your own type can't be changed here; others' can";
            const yours = find(page, "accountType-jordan"), rileys = find(page, "accountType-riley");
            verify(!yours.enabled);
            verify(rileys.enabled);
            compare(rileys.currentText, "Not set up yet");
            rileys.currentIndex = 2;
            rileys.activated(2);
            tryVerify(() => service.accounts.find(account => account.user === "riley")?.type === "child", 3000);
            compare(find(page, "account-riley").description, "riley · Child");

            step = "adding a child's account";
            find(page, "addAccount").clicked();
            tryVerify(() => page.addDialog.opened, 2000);
            find(page.addDialog.contentItem, "newAccountName").text = "Mia Rose";
            find(page.addDialog.contentItem, "newAccountName").textEdited();
            compare(find(page.addDialog.contentItem, "newAccountUser").text, "miarose");
            find(page.addDialog.contentItem, "newAccountPassword").text = "abc";
            find(page.addDialog.contentItem, "newAccountConfirm").text = "abc";
            compare(page.problem, "The password needs at least 4 characters.");
            find(page.addDialog.contentItem, "newAccountPassword").text = "kids1";
            find(page.addDialog.contentItem, "newAccountConfirm").text = "kids1";
            compare(page.problem, "");
            find(page.addDialog.contentItem, "newAccountType").currentIndex = 1;
            const capture = Quickshell.env("ACCOUNTS_CAPTURE");
            if (capture) { wait(800); window.contentItem.children[0].grabToImage(result => result.saveToFile(capture)); wait(300); }
            page.addDialog.accepted();
            tryVerify(() => service.accounts.some(account => account.user === "miarose" && account.type === "child"), 3000);
            tryVerify(() => !page.addDialog.opened, 2000, "the dialog closes once added");
            console.log("ACCOUNTS_PAGE_RUNTIME_PASS");
        }
    }
    Timer { running: true; interval: 500; onTriggered: { try { test.check(); } catch (error) { console.log("ACCOUNTS_PAGE_RUNTIME_FAIL", test.step, error, error.stack); } finally { Qt.quit(); } } }
}
