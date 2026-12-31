import QtQuick
import QtQuick.Controls as Controls
import QtTest
import Quickshell
import "components" as UI
import "components/assist" as Assist
Scope {
    Controls.ApplicationWindow {
        id: window
        visible: true; width: 1000; height: 1400
        color: UI.Theme.surface
        Controls.ScrollView { anchors.fill: parent; UI.AssistGallery { id: gallery; width: 960; x: 20 } }
        Assist.AssistGradient { id: gradient; width: 200; height: 40; angle: 0; position: 1; tailLength: 1 }
        Timer { interval: 300; running: true; onTriggered: tests.check() }
        TestCase {
            id: tests; when: false
            function check() {
                // Every state is offered, and the selector drives the gallery.
                compare(AssistStyle.states.length, 6);
                for (const state of AssistStyle.states) {
                    gallery.assistState = state;
                    wait(120);
                    compare(AssistStyle.busy(state), ["listening", "thinking", "generating"].includes(state));
                    verify(AssistStyle.glow(state) >= 0);
                }
                compare(AssistStyle.cycle("done"), 0);
                verify(AssistStyle.cycle("thinking") > 0);
                // Fixed bubble colours per scheme, with their own error set.
                const dark = AssistStyle.tokens.colors.dark;
                ColorSettings.mode = "dark";
                compare(AssistStyle.tail, Qt.color(dark.tail));
                compare(AssistStyle.edge, Qt.color(dark.edge));
                ColorSettings.mode = "light";
                compare(AssistStyle.body, Qt.color(AssistStyle.tokens.colors.light.body));
                compare(AssistStyle.edgeFor("error"), Qt.color(AssistStyle.tokens.colors.light.errorEdge));
                // Light density rises from rest to thinking.
                verify(AssistStyle.density("idle") < AssistStyle.density("generating"));
                verify(AssistStyle.density("generating") < AssistStyle.density("thinking"));
                // The edge sits at the far side when position is 1 and moves with it.
                compare(gradient._edge, 100);
                gradient.position = 0.5; compare(gradient._edge, 0);
                gradient.angle = 90; compare(gradient._half, 20);
                // Busy states start the anticipation-and-release pulse.
                const orb = findChild(gallery, "assistOrb");
                verify(orb);
                gallery.assistState = "idle"; wait(50);
                gallery.assistState = "thinking"; wait(50);
                verify(orb.busy);
                // Placeholder words fill every line but the last, which stops short.
                const placeholder = Qt.createQmlObject('import "components/assist" as Assist; Assist.AssistPlaceholder { width: 400 }', window.contentItem);
                const rows = placeholder.rows;
                compare(rows.length, 3);
                for (let i = 0; i < 2; ++i) fuzzyCompare(rows[i].reduce((a, b) => a + b, 0) + (rows[i].length - 1) * placeholder.gap, 400, 0.5);
                verify(rows[2].reduce((a, b) => a + b, 0) <= 400 * 0.55);
                placeholder.destroy();
                // Service events map onto assist states.
                AssistService.state = "thinking";
                AssistService.handle('{"event": "model", "model": "koboldcpp/Test-7B"}');
                compare(AssistService.modelName, "Test-7B");
                AssistService.handle('{"event": "thinking", "text": "hmm"}');
                compare(AssistService.state, "thinking");
                AssistService.handle('{"event": "text", "text": "\\n\\n"}');
                compare(AssistService.state, "thinking");
                AssistService.handle('{"event": "text", "text": "\\nHello"}');
                AssistService.handle('{"event": "text", "text": " there "}');
                compare(AssistService.state, "generating");
                compare(AssistService.text, "Hello there ");
                AssistService.handle('{"event": "done", "reason": "stop"}');
                compare(AssistService.state, "done");
                compare(AssistService.text, "Hello there");
                AssistService.state = "thinking"; AssistService.text = "";
                AssistService.handle('{"event": "done", "reason": "length"}');
                compare(AssistService.state, "error");
                AssistService.handle('{"event": "error", "message": "nope"}');
                compare(AssistService.errorMessage, "nope");
                // A Muse voice call follows the gadget's events. (Never
                // MuseCall.start() here: that would call your real Muse.)
                MuseCall.handle('{"event": "state", "state": "listening"}');
                verify(MuseCall.active);
                compare(MuseCall.assistState, "listening");
                MuseCall.handle('{"event": "state", "state": "speaking"}');
                compare(MuseCall.assistState, "generating");
                MuseCall.handle('{"event": "caption", "text": "Hello there"}');
                compare(MuseCall.caption, "Hello there");
                MuseCall.handle('{"event": "error", "message": "The call failed (OSError)"}');
                verify(!MuseCall.active);
                verify(MuseCall.shown);
                compare(MuseCall.assistState, "error");
                MuseCall.dismiss();
                compare(MuseCall.state, "idle");
                // A model that was drafting: its text so far becomes reasoning.
                AssistService.state = "thinking"; AssistService.text = ""; AssistService.reasoning = "";
                AssistService.handle('{"event": "text", "text": "Draft answer."}');
                AssistService.handle('{"event": "rewind"}');
                compare(AssistService.state, "thinking");
                compare(AssistService.text, "");
                compare(AssistService.reasoning, "Draft answer.");
                AssistService.handle('{"event": "text", "text": "\\n\\nReal answer."}');
                AssistService.handle('{"event": "done", "reason": "stop"}');
                compare(AssistService.text, "Real answer.");
                AssistService.state = "idle";
                const capture = Quickshell.env("ASSIST_CAPTURE");
                if (capture) { gallery.assistState = Quickshell.env("ASSIST_STATE") || "thinking"; wait(900); gallery.grabToImage(result => { result.saveToFile(capture); console.log("ASSIST_RUNTIME_PASS"); Qt.quit(); }); return; }
                console.log("ASSIST_RUNTIME_PASS"); Qt.quit();
            }
        }
    }
}
