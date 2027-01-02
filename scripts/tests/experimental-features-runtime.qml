import QtQuick
import QtQuick.Controls
import QtTest
import Quickshell
import Quickshell.Io
import "modules/settings" as Settings

// Settings › System update › Experimental features, in a throwaway copy of
// Alvarium made by run-experimental-features-runtime: two features listed,
// one switched on, and the switch saved to that copy's settings.json.
ShellRoot {
    ApplicationWindow {
        id: window
        visible: true
        width: 720; height: 640
        Settings.ExperimentalSection { id: section; x: 24; y: 24; width: parent.width - 48 }
    }
    function find(item, name) { if (item.objectName === name) return item; for (const child of item.children ?? []) { const found = find(child, name); if (found) return found; } return null; }
    FileView { id: saved; path: decodeURIComponent(Qt.resolvedUrl("settings.json").toString().replace(/^file:\/\//, "")); blockLoading: true; printErrors: false }
    function savedEnabled() {
        saved.reload();
        try { return JSON.parse(saved.text()).experimental?.enabled ?? null; } catch (error) { return null; }
    }
    TestCase {
        id: test; when: false
        property string step: ""
        function check() {
            step = "this release's features are listed, off to start with";
            tryVerify(() => ExperimentalFeatures.features.length === 2, 3000);
            tryVerify(() => ShellSettings.fileRead, 3000);
            tryVerify(() => find(section, "experimental-alpha") !== null && find(section, "experimental-beta") !== null, 2000);
            verify(!find(section, "experimentalNone").shown, "no empty state when there are features");
            verify(!ExperimentalFeatures.isOn("alpha"));
            verify(!ExperimentalFeatures.isOn("beta"));
            verify(!find(section, "experimental-alpha").checked);

            step = "a saved switch for a feature this release doesn't list does nothing";
            compare(ExperimentalFeatures.enabled.gone, true);
            verify(!ExperimentalFeatures.isOn("gone"));

            step = "only a feature that needs a reload says so";
            verify(find(section, "experimentalReload-beta").shown);
            verify(!find(section, "experimentalReload-alpha").shown);

            step = "switching one on saves it, alongside the other groups";
            const alpha = find(section, "experimental-alpha");
            alpha.toggle();
            alpha.toggled();
            verify(ExperimentalFeatures.isOn("alpha"));
            const capture = Quickshell.env("EXPERIMENTAL_CAPTURE");
            if (capture) { wait(900); section.grabToImage(result => result.saveToFile(capture)); wait(300); }
            tryVerify(() => ShellSettings.status === "Changes saved", 4000, "saved (status: " + ShellSettings.status + ")");
            tryVerify(() => JSON.stringify(savedEnabled()) === JSON.stringify({alpha: true}), 3000,
                "settings.json has only alpha on: " + JSON.stringify(savedEnabled()));
            saved.reload();
            compare(JSON.parse(saved.text()).idle.screenOffDelay, 300, "the idle group is kept");

            step = "switching it off again";
            alpha.toggle();
            alpha.toggled();
            verify(!ExperimentalFeatures.isOn("alpha"));
            tryVerify(() => JSON.stringify(savedEnabled()) === "{}", 3000, "settings.json has none on: " + JSON.stringify(savedEnabled()));

            step = "a release with none says so";
            ExperimentalFeatures.registryPath = decodeURIComponent(Qt.resolvedUrl("experimental/empty.json").toString().replace(/^file:\/\//, ""));
            tryVerify(() => ExperimentalFeatures.features.length === 0, 3000);
            tryVerify(() => find(section, "experimentalNone").shown, 2000);
            verify(find(section, "experimental-alpha") === null);
            console.log("EXPERIMENTAL_FEATURES_RUNTIME_PASS");
        }
    }
    Timer { running: true; interval: 500; onTriggered: { try { test.check(); } catch (error) { console.log("EXPERIMENTAL_FEATURES_RUNTIME_FAIL", test.step, error, error.stack); } finally { Qt.quit(); } } }
}
