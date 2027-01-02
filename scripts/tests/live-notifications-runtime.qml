import QtQuick
import QtQuick.Controls
import QtTest
import Quickshell
import "."
import "modules/bar" as Bar

// Live notifications from post to end, with their chip and card. Run with
// scripts/tests/run-runtime live-notifications-runtime.
ShellRoot {
    ApplicationWindow {
        id: window
        visible: true
        width: 420; height: 400
        Column {
            width: 344
            Repeater { id: chips; model: ScriptModel { values: LiveNotifications.chipIds } delegate: Bar.LiveChip { required property string modelData; liveId: modelData } }
            Repeater { id: cards; model: ScriptModel { values: LiveNotifications.cardIds } delegate: Bar.LiveCard { required property string modelData; liveId: modelData; width: 344 } }
        }
    }
    TestCase {
        id: test; when: false
        property var sent: []
        property string step: ""
        function check() {
            const live = LiveNotifications;
            live.notify = (record, title, body) => sent.push([record.state, title, body]);
            live.endedDuration = 400;
            step = "post";
            verify(live.post("a", "{}").startsWith("error"));
            compare(live.post("a", JSON.stringify({title: "One", progress: 0.2, actions: [{label: "Go", command: ["true"]}]})), "ok");
            tryCompare(chips, "count", 1); tryCompare(cards, "count", 1);
            compare(chips.itemAt(0).text, "20%");
            const chip = chips.itemAt(0), card = cards.itemAt(0), started = live.records.a.startedAt;

            step = "update keeps the rest, and the same chip and card";
            wait(5);
            compare(live.update("a", JSON.stringify({progress: 0.6, title: "A title far too long to fit on one line of a card"})), "ok");
            compare(live.records.a.actions.length, 1);
            compare(live.records.a.startedAt, started);
            verify(chips.itemAt(0) === chip && cards.itemAt(0) === card);
            compare(chip.text, "60%");
            verify(live.update("nobody", "{}").startsWith("error"));
            wait(50);
            function widest(item) { let right = 0; for (const child of item.children) if (child.visible && child.width) right = Math.max(right, child.mapToItem(card, child.width, 0).x, widest(child)); return right; }
            verify(widest(card) <= card.width, "nothing sticks out of the card");

            step = "newest first";
            compare(live.post("b", '{"title":"Two"}'), "ok");
            compare(live.chipIds.join(), "b,a");

            step = "putting one away keeps it away until it ends";
            live.dismiss("a");
            compare(live.chipIds.join(), "b");
            compare(live.post("a", '{"title":"One","progress":0.9}'), "dismissed");
            compare(live.chipIds.join(), "b");
            compare(live.end("a", '{"title":"One done"}'), "ok");
            compare(live.records.a, undefined);
            compare(sent.length, 1);
            compare(live.post("a", '{"title":"Again"}'), "ok");
            compare(live.chipIds.length, 2);
            live.remove("a");

            step = "ending leaves the card at once and the chip a little later";
            compare(live.end("b", '{"failed":true,"text":"No luck"}'), "ok");
            compare(sent[1].join("|"), "failed|Two|No luck");
            compare(live.cardIds.length, 0);
            compare(chips.itemAt(0).text, "Failed");
            tryCompare(chips, "count", 0, 5000);
            live.post("c", '{"title":"Quiet"}'); live.end("c", '{"notify":false}');
            compare(sent.length, 2);

            step = "a sender that goes quiet";
            live.post("d", '{"title":"Gone","timeout":10}');
            live.post("e", '{"title":"Patient"}');
            live.tick(5); live.post("d", '{"title":"Gone","timeout":10}'); live.tick(5);
            verify(live.records.d);
            live.tick(5);
            verify(!live.records.d && live.records.e);
            console.log("LIVE_NOTIFICATIONS_RUNTIME_PASS");
        }
    }
    Timer { running: true; interval: 300; onTriggered: { try { test.check(); } catch (error) { console.log("LIVE_NOTIFICATIONS_RUNTIME_FAIL", test.step, error, error.stack); } finally { Qt.quit(); } } }
}
