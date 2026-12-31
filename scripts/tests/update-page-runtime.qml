import QtQuick
import QtQuick.Controls
import QtTest
import Quickshell
import "modules/settings" as Settings

// Settings › System update against the throwaway world update_fixture.py
// builds (set up by run-update-page-runtime): system updates from a fake
// pacman and yay, Alvarium releases from a fake gh and a local repository.
ShellRoot {
    ApplicationWindow {
        id: window
        visible: true
        width: 820; height: 1400
        Settings.UpdatePage { id: page; visible: false; anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 24 }
    }
    // The whole Settings app too, for System › System update.
    Settings.SettingsApp { id: settings }
    function find(item, name) { if (item.objectName === name) return item; for (const child of item.children ?? []) { const found = find(child, name); if (found) return found; } return null; }
    TestCase {
        id: test; when: false
        property string step: ""
        function check() {
            const service = page.service;
            step = "opening the page checks both";
            page.visible = true;
            tryVerify(() => service.system !== null && service.alvarium !== null, 10000);

            step = "system updates";
            compare(page.pacmanCount, 3);
            compare(page.aurCount, 1);
            tryVerify(() => find(page, "restartNote").shown);
            verify(find(page, "pacmanRow").description.indexOf("3 updates waiting") === 0);
            verify(find(page, "aurRow").description.indexOf("yay-bin") > 0);

            compare(page.summary, "4 system updates · Alvarium Juniper is available");

            step = "Alvarium releases and the changelog";
            compare(service.alvarium.current, "fern");
            compare(page.newer.map(release => release.tag).join(","), "ivy,juniper");
            compare(page.targetTag, "juniper");
            compare(find(page, "alvariumRow").title, "Alvarium Fern");
            verify(find(page, "notes-ivy") !== null);
            verify(find(page, "notes-juniper").included);
            compare(find(page, "updateAlvarium").text, "Update to Juniper");

            step = "choosing an older release leaves later notes out";
            find(page, "release-ivy").clicked();
            compare(page.targetTag, "ivy");
            verify(!find(page, "notes-juniper").included);
            verify(find(page, "notes-ivy").included);
            compare(find(page, "updateAlvarium").text, "Update to Ivy");
            const capture = Quickshell.env("UPDATE_CAPTURE");
            if (capture) { wait(900); page.grabToImage(result => console.log("UPDATE_CAPTURED", result.saveToFile(capture))); wait(300); }

            step = "updating the system";
            find(page, "updateSystem").clicked();
            tryVerify(() => service.systemUpdate.state === "done", 10000);
            tryVerify(() => page.pacmanCount === 0, 10000, "checks again once it's done");
            compare(find(page, "pacmanRow").description, "Up to date");

            step = "updating Alvarium";
            find(page, "updateAlvarium").clicked();
            tryVerify(() => service.alvariumUpdate.state === "done", 15000);
            compare(service.alvariumUpdate.message, "Alvarium is now at ivy.");
            tryVerify(() => service.alvarium?.current === "ivy", 10000);
            compare(page.newer.map(release => release.tag).join(","), "juniper");
            compare(find(page, "alvariumRow").title, "Alvarium Ivy");
            compare(page.summary, "1 system update · Alvarium Juniper is available");

            step = "System › System update opens the page";
            settings.open();
            settings.page = "system";
            const content = settings.settingsWindow.contentItem;
            const row = find(content, "systemUpdateRow");
            tryVerify(() => row.description === "1 system update · Alvarium Juniper is available", 10000);
            find(content, "openSystemUpdate").clicked();
            compare(settings.page, "update");
            verify(find(content, "settingsNavigation-update") === null, "only under System, not in the sidebar");
            verify(find(content, "settingsNavigation-system").checked, "System stays highlighted");
            console.log("UPDATE_PAGE_RUNTIME_PASS");
        }
    }
    Timer { running: true; interval: 500; onTriggered: { try { test.check(); } catch (error) { console.log("UPDATE_PAGE_RUNTIME_FAIL", test.step, error, error.stack); } finally { Qt.quit(); } } }
}
