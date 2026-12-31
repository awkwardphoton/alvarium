import QtQuick
import QtQuick.Controls as Controls
import QtTest
import Quickshell
import "modules/assistant" as AssistantModule

// The Muse app chat: listed while Muse answers and gone when it doesn't,
// filled from Muse's history with spoken and unprompted messages marked,
// never renamed or deleted from its row. Made-up messages only, in a
// scratch state file, with ALVARIUM_MUSE_OFFLINE set so your real chat is
// never read and nothing is announced.
Scope {
    Component.onCompleted: Assistant.pathOverride = Quickshell.env("XDG_RUNTIME_DIR") + "/assistant-test.json"
    Controls.ApplicationWindow {
        id: window
        visible: true; width: 360; height: 120
        color: Colors.surface
        Timer { interval: 400; running: true; onTriggered: tests.check() }
        TestCase {
            id: tests; when: false
            function find(item, name) { if (item.objectName === name) return item; for (const child of item.children ?? []) { const found = find(child, name); if (found) return found; } return null; }
            function check() {
                verify(MuseChat.offline);
                verify(!MuseChat.wanted);
                tryVerify(() => Assistant.loaded, 3000);
                Assistant.backend = "local";
                verify(!Assistant.chats.some(chat => chat.id === Assistant.museAppChat));
                Assistant.backend = "muse";
                verify(Assistant.chats.some(chat => chat.id === Assistant.museAppChat));
                const chat = Assistant.chats.find(entry => entry.id === Assistant.museAppChat);
                compare(Assistant.chatTitle(chat), "Muse app");
                Assistant.museName = "Testy";
                Assistant.adoptMuseHistory([
                    {seq: 10, role: "user", text: "What's on today?", at: 1000, kind: "message", voice: false, attachments: 0},
                    {seq: 11, role: "assistant", text: "A quiet day.", at: 2000, kind: "message", voice: true, attachments: 0},
                    {seq: 14, role: "assistant", text: "Reminder: call Sam.", at: 3000, kind: "scheduled_delivery", voice: false, attachments: 0},
                    {seq: 15, role: "user", text: "", at: 4000, kind: "message", voice: false, attachments: 2},
                ]);
                const turns = Assistant.allTurns[Assistant.museAppChat];
                compare(turns.length, 4);
                compare(turns[1].notes, "Spoken");
                compare(turns[1].speaker, "Testy");
                compare(turns[2].notes, "Sent by Testy on its own");
                compare(turns[3].content, "[2 attachments in the Muse app]");
                compare(Assistant.chats.find(entry => entry.id === Assistant.museAppChat).updated, 4000);
                // Opened, it shows those turns.
                Assistant.openChat(Assistant.museAppChat);
                verify(Assistant.inMuseApp);
                compare(Assistant.turns.count, 4);
                // Its row has Muse's face and no rename or delete.
                const row = rowComponent.createObject(window.contentItem, {chat: Assistant.chats.find(entry => entry.id === Assistant.museAppChat), current: true, width: 340});
                verify(row.museApp);
                compare(row.withName, "Testy");
                wait(100);
                const buttons = [];
                (function walk(item) { if (item.symbol !== undefined && item.accessibleName !== undefined) buttons.push(item); for (const child of item.children ?? []) walk(child); })(row);
                verify(buttons.length >= 2);
                verify(buttons.every(button => !button.visible));
                row.destroy();
                // Back to the local model, the chat goes.
                Assistant.backend = "local";
                verify(!Assistant.chats.some(entry => entry.id === Assistant.museAppChat));
                verify(!Assistant.inMuseApp);
                console.log("MUSE_CHAT_RUNTIME_PASS"); Qt.quit();
            }
        }
        Component { id: rowComponent; AssistantModule.AssistantChatRow {} }
    }
}
