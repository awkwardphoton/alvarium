import QtQuick
import QtQuick.Controls as Controls
import QtTest
import Quickshell
import "modules/bar" as Bar

// The assistant conversation: turns are added for you and the reply, the
// reply follows the streamed answer and its state, earlier turns go with the
// next request, a failure shows its message and isn't resent, and New chat
// clears it. Talks to an unreachable endpoint with no unit to start, so no
// model ever runs, and a scratch state file, so your chats are untouched.
Scope {
    Component.onCompleted: {
        Assistant.pathOverride = Quickshell.env("XDG_RUNTIME_DIR") + "/assistant-test.json";
        Assistant.defaultCharacter = "";
    }
    Controls.ApplicationWindow {
        id: window
        visible: true; width: 640; height: 400
        color: Colors.surface
        Bar.AssistantMessage { id: userTurn; x: 20; width: 600; role: "user"; content: "Hello there" }
        Bar.AssistantMessage { id: replyTurn; x: 20; y: 80; width: 600; role: "assistant"; content: "**Hi!**"; turnState: "done"; last: true }
        Timer { interval: 300; running: true; onTriggered: tests.check() }
        TestCase {
            id: tests; when: false
            function find(item, name) { if (item.objectName === name) return item; for (const child of item.children ?? []) { const found = find(child, name); if (found) return found; } return null; }
            function check() {
                AssistService.endpoint = "http://127.0.0.1:9/v1";
                AssistService.serverUnit = "";
                // A user turn is a bubble; a reply is Markdown text.
                verify(userTurn.implicitHeight > 0);
                compare(find(replyTurn, "assistantReplyText").textFormat, Text.MarkdownText);
                Assistant.clear();
                Assistant.send("  What's up?  ");
                compare(Assistant.turns.count, 2);
                compare(Assistant.turns.get(0).content, "What's up?");
                compare(Assistant.turns.get(1).phase, "thinking");
                verify(Assistant.systemPrompt().includes("notifications"));
                // An unreachable server fails the reply with its reason.
                tryCompare(Assistant.turns.get(1), "phase", "error", 8000);
                verify(Assistant.turns.get(1).content.startsWith("Couldn't reach"));
                // Streaming fills the newest reply.
                Assistant.turns.setProperty(1, "phase", "thinking");
                AssistService.state = "thinking";
                AssistService.handle('{"event": "text", "text": "Not much,"}');
                compare(Assistant.turns.get(1).phase, "generating");
                AssistService.handle('{"event": "text", "text": " you?"}');
                AssistService.handle('{"event": "done", "reason": "stop"}');
                compare(Assistant.turns.get(1).content, "Not much, you?");
                compare(Assistant.turns.get(1).phase, "done");
                // A finished reply isn't touched by the next request starting.
                Assistant.send("Tell me more");
                compare(Assistant.turns.count, 4);
                compare(Assistant.turns.get(1).content, "Not much, you?");
                compare(Assistant.turns.get(3).phase, "thinking");
                tryCompare(Assistant.turns.get(3), "phase", "error", 8000);
                // Stopping with no words yet removes the empty reply.
                Assistant.send("One more");
                Assistant.stop();
                compare(Assistant.turns.count, 5);
                compare(Assistant.turns.get(4).role, "user");
                // Images go with their turn and show in your bubble.
                Assistant.clear();
                Assistant.send("", ["/tmp/shot-1.png"]);
                compare(Assistant.turns.count, 2);
                compare(Assistant.turns.get(0).images, "/tmp/shot-1.png");
                tryCompare(Assistant.turns.get(1), "phase", "error", 8000);
                const withImage = Qt.createQmlObject('import "modules/bar" as Bar; Bar.AssistantMessage { width: 600; role: "user"; images: "/tmp/shot-1.png" }', window.contentItem);
                compare(withImage.imagePaths.length, 1);
                verify(withImage.implicitHeight >= Units.dp(96));
                withImage.destroy();
                Assistant.clear();
                compare(Assistant.turns.count, 0);
                // With Muse answering, a reply comes back through
                // scripts/assist-muse; this test's runtime directory has no
                // gadget socket, so it fails at once and nothing is sent.
                // (The Model page isn't loaded here: importing modules/assistant
                // from a test makes a second Assistant with the real state file.)
                compare(Assistant.backend, "local");
                Assistant.backend = "muse";
                verify(Assistant.usesMuse);
                Assistant.send("hello Muse");
                tryCompare(Assistant.turns.get(1), "phase", "error", 8000);
                verify(Assistant.turns.get(1).content.indexOf("Muse isn't connected") >= 0, Assistant.turns.get(1).content);
                // The reply is your Muse's, by name, and the chat is listed under it.
                compare(Assistant.turns.get(1).speaker, "Muse");
                compare(Assistant.speakerOf(Assistant.turns.get(1)), "Muse");
                compare(Assistant.current.via, "muse");
                Assistant.museName = "Marisol";
                compare(Assistant.speakerName, "Marisol");
                compare(Assistant.assistantName, "Marisol");
                Assistant.museName = "";
                Assistant.backend = "local";
                Assistant.clear();
                console.log("ASSISTANT_RUNTIME_PASS"); Qt.quit();
            }
        }
    }
}
