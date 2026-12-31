import QtQuick
import QtTest
import Quickshell
import "."
import "modules/sound" as Sound

// Sound Studio loads the saved tokens, previews through the generator, edits
// notes and tokens in its working copy, flags notes outside the key, and
// reverts; narrow, the sounds move into a menu. Saving is covered by
// test_alvarium_sounds.py.
ShellRoot {
    Sound.SoundStudio { id: app }
    readonly property var studio: app.view
    function find(item, name) { if (item.objectName === name) return item; for (const child of item.children ?? []) { const found = find(child, name); if (found) return found; } return null; }
    TestCase {
        id: test; when: false
        function check() {
            tryVerify(() => studio.doc !== null, 3000, "the tokens load");
            compare(studio.selected, "button-pressed");
            tryVerify(() => (studio.preview.waveform ?? []).length === 240, 5000, "the generator previews the sound");
            verify(!studio.dirty);
            // Keys outside A major can't be used.
            verify(studio.allowedNotes.includes("C#5") && !studio.allowedNotes.includes("C5"));
            compare(studio.allowedNotes[0], "A2"); compare(studio.allowedNotes[studio.allowedNotes.length - 1], "A6");
            // Toggling keys edits the notes, in the order pressed.
            studio.selected = "notification-standard";
            studio.toggleNote("C#5"); studio.toggleNote("E5");
            compare(studio.item.notes.join(), "A4,E5");
            verify(studio.dirty);
            const piano = find(app.window.contentItem, "piano");
            verify(piano, "the keyboard is shown");
            compare(find(piano, "pianoKey-E5").position, 1);
            verify(!find(piano, "pianoKey-C5").playable);
            tryVerify(() => studio.errors.length === 0 && studio.preview.durationMs > 0, 5000);
            // A token change reaches every sound using it, and the preview follows.
            // 35 ms stagger, 220 ms decay, half the 180 ms room and the 40 ms tail.
            tryVerify(() => studio.preview.durationMs === 385, 5000, "the preview follows the selected sound");
            studio.edit(next => next.envelopes.notePluck.decayMs = 120);
            tryVerify(() => studio.preview.durationMs === 285, 5000, "shorter decay, shorter sound");
            // A key the notes leave is reported, not hidden.
            studio.edit(next => next.scale.root = "Ab");
            tryVerify(() => studio.errors.some(error => error.includes("A4 is not in Ab major")), 5000);
            // Names must suit a file and be free.
            verify(!studio.rename("Bad Name"));
            verify(!studio.rename("notification-low"));
            verify(studio.rename("chime"));
            compare(studio.soundNames.indexOf("chime"), 3, "renaming keeps the order");
            studio.revert();
            verify(!studio.dirty);
            compare(studio.selected, "button-pressed");
            tryVerify(() => studio.errors.length === 0, 5000);
            studio.addSound();
            compare(studio.selected, "button-pressed-copy");
            studio.removeSound();
            verify(!studio.dirty);
            // Wide, the sounds are a list; narrower, they become a menu that
            // follows the selection. The compositor sizes the window, so size
            // the view itself.
            studio.anchors.fill = undefined;
            studio.width = Units.dp(1200);
            tryVerify(() => !studio.compact && find(app.window.contentItem, "soundList").visible, 2000);
            const menu = find(app.window.contentItem, "soundMenu");
            verify(!menu.visible);
            studio.width = Units.dp(760);
            tryVerify(() => studio.compact && !find(app.window.contentItem, "soundList").visible, 2000);
            verify(menu.visible);
            compare(menu.currentText, studio.selected);
            studio.selected = "timer-start";
            compare(menu.currentText, "timer-start");
            menu.activated(0);
            compare(studio.selected, studio.soundNames[0]);
            // Narrower, the sound and the shared tokens take turns on tabs.
            const recipe = find(app.window.contentItem, "recipeView"), tokens = find(app.window.contentItem, "tokenPanel"), panes = find(app.window.contentItem, "studioPanes");
            verify(recipe.visible && tokens.visible && !panes.visible);
            studio.width = Units.dp(600);
            tryVerify(() => studio.narrow && panes.visible, 2000);
            verify(recipe.visible && !tokens.visible);
            panes.currentIndex = 1;
            verify(!recipe.visible && tokens.visible);
            tryVerify(() => Math.abs(tokens.width - studio.width) < 1, 2000, "the tokens fill the width");
            panes.currentIndex = 0;
            studio.anchors.fill = app.window.contentItem;
            const capture = Quickshell.env("STUDIO_CAPTURE");
            if (capture) { studio.selected = "timer-complete"; wait(1500); app.window.contentItem.grabToImage(result => result.saveToFile(capture)); wait(800); }
            console.log("SOUND_STUDIO_RUNTIME_PASS");
        }
    }
    Timer { running: true; interval: 1500; onTriggered: { try { test.check(); } catch (error) { console.log("SOUND_STUDIO_RUNTIME_FAIL", error, error.stack); } finally { Qt.quit(); } } }
    Component.onCompleted: Colors.exportSystemTheme = false
}
