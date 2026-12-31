import QtQuick
import QtTest
import Quickshell
import "modules/installer"

// The installer against a test prefix (ALVARIUM_INSTALLER_PREFIX, set by
// run-installer-runtime): walks every page, picks a photo and a name, runs
// the install (root steps only described) and checks what landed in the
// prefix; then a failing backend, and Try again skipping finished steps.
// INSTALLER_CAPTURE=<dir> saves a screenshot of each page.
ShellRoot {
    Installer { id: installer }
    function find(item, name) { if (item.objectName === name) return item; for (const child of item.children ?? []) { const found = find(child, name); if (found) return found; } return null; }
    function read(path) { const request = new XMLHttpRequest(); request.open("GET", "file://" + path, false); request.send(); return request.responseText; }
    readonly property string prefix: Quickshell.env("ALVARIUM_INSTALLER_PREFIX")
    readonly property string capture: Quickshell.env("INSTALLER_CAPTURE")
    TestCase {
        id: test; when: false
        property string step: ""
        function shot(name) {
            if (!capture) return;
            wait(900);
            let done = false;
            find(installer.window.contentItem, "installerLayout").grabToImage(result => { result.saveToFile(capture + "/" + name + ".png"); done = true; });
            tryVerify(() => done, 3000);
        }
        function check() {
            const backend = installer.backend;
            step = "the check reports this computer";
            tryVerify(() => !!installer.report, 15000, "no report: " + installer.backend.checkError);
            compare(installer.report.prefix, prefix, "prefix");
            compare(installer.hyprState, "missing");
            shot("1-welcome");
            installer.next();
            compare(installer.stepId, "check");
            shot("2-check");

            step = "your name and photo";
            installer.next();
            compare(installer.stepId, "profile");
            installer.profileName = "Ada: Lovelace";
            verify(!installer.nameValid);
            verify(!installer.canGoNext, "an invalid name blocks Next");
            installer.profileName = "Ada Lovelace";
            installer.photo = "file://" + Quickshell.env("INSTALLER_PHOTO");
            verify(installer.hasNewPhoto);
            shot("3-profile");

            step = "options";
            installer.next();
            compare(installer.stepId, "options");
            installer.venvChoices = {};   // no network in the test
            installer.cursors = false;
            installer.systemWide = true;
            installer.login = "sddm";
            shot("4-options");

            step = "review";
            installer.next();
            compare(installer.stepId, "review");
            const lines = installer.summary().map(line => line.text).join("\n");
            verify(lines.includes("Ada Lovelace"), lines);
            verify(lines.includes("Write a Hyprland config"), lines);
            shot("5-review");

            step = "install into the prefix";
            installer.next();
            compare(installer.stepId, "install");
            tryVerify(() => backend.finished, 60000);
            verify(backend.succeeded, backend.message + "\n" + backend.logLines.map(line => line.text).join("\n"));
            verify(backend.tasks.every(task => task.state === "done"));
            verify(backend.tasks.some(task => task.id === "account" && task.root));
            verify(backend.logLines.some(line => line.id === "login" && line.text.includes("install-sddm")), "root steps are described");
            verify(read(prefix + "/.config/hypr/hyprland.lua").includes(installer.report.root + "/shell.qml"));
            const settings = JSON.parse(read(prefix + "/alvarium-settings.json"));
            compare(settings.lockscreen.userName, "Ada Lovelace");
            compare(settings.lockscreen.userImage, prefix + "/.local/share/alvarium/avatar.png");
            verify(read(prefix + "/.local/share/applications/org.alvarium.Music.desktop").includes("Nebula"));
            shot("6-install");
            installer.next();
            compare(installer.stepId, "finish");
            shot("7-finish");

            step = "a failure, then Try again skips what finished";
            backend.command = [Quickshell.env("INSTALLER_FAKE_BACKEND")];
            installer.go(4);
            installer.next();
            step = "fake: finishes";
            tryVerify(() => backend.finished, 10000);
            step = "fake: fails " + JSON.stringify(backend.tasks) + " " + backend.message;
            verify(!backend.succeeded, "should fail: " + JSON.stringify(backend.tasks) + backend.message);
            compare(backend.failedTask, "second", "failedTask " + JSON.stringify(backend.tasks));
            compare(backend.message, "second broke");
            compare(backend.tasks[0].state, "done");
            verify(!installer.canGoNext);
            shot("8-failed");
            step = "fake: retry";
            find(installer.window.contentItem, "installerRetry").clicked();
            tryVerify(() => backend.finished && backend.succeeded, 10000);
            verify(backend.tasks.every(task => task.state === "done"));
            console.log("INSTALLER_RUNTIME_PASS");
        }
    }
    Timer { running: true; interval: 500; onTriggered: { try { test.check(); } catch (error) { console.log("INSTALLER_RUNTIME_FAIL", test.step, error, error.stack); } finally { Qt.quit(); } } }
}
