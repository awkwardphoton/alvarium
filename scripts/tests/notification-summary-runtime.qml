import QtQuick
import QtQuick.Controls as Controls
import QtTest
import Quickshell
import "modules/bar" as Bar

// The notification summary: offered only for two or more notifications,
// sends their text to the model only when asked, shows the model's answer
// or error, and offers to update once the notifications change. Talks to an
// unreachable endpoint with no unit to start, so no model ever runs.
Scope {
    Controls.ApplicationWindow {
        id: window
        visible: true; width: 420; height: 600
        color: Colors.surface
        Bar.NotificationSummary { id: summary; x: 20; y: 20; width: 376 }
        Timer { interval: 300; running: true; onTriggered: tests.check() }
        TestCase {
            id: tests; when: false
            function find(item, name) { if (item.objectName === name) return item; for (const child of item.children ?? []) { const found = find(child, name); if (found) return found; } return null; }
            function check() {
                AssistService.endpoint = "http://127.0.0.1:9/v1";
                AssistService.serverUnit = "";
                const one = {id: 4, appName: "Messages", summary: "Riley", body: "are we still on for <b>Saturday</b>?"};
                const two = {id: 7, appName: "Calendar", summary: "Design review", body: "Moved from 2 pm to 3 pm"};
                summary.notifications = [one];
                wait(400);
                verify(!summary.available);
                verify(!summary.visible);
                summary.notifications = [one, two];
                wait(400);
                verify(summary.visible);
                const offer = find(summary, "notificationSummaryOffer");
                compare(offer.text, "Summarise 2 notifications");
                // Markup is stripped and each notification is one line.
                const prompt = summary.prompt();
                verify(prompt.indexOf("- Calendar") < prompt.indexOf("- Messages"));
                verify(prompt.includes("- Messages: Riley — are we still on for Saturday?"));
                verify(prompt.includes("- Calendar: Design review — Moved from 2 pm to 3 pm"));
                compare(AssistService.state, "idle");
                mouseClick(offer);
                verify(summary.requested);
                compare(AssistService.requester, "notifications");
                tryCompare(AssistService, "state", "error", 8000);
                const text = find(summary, "notificationSummaryText");
                verify(text.text.startsWith("Couldn't reach"));
                // A streamed answer shows in the card.
                AssistService.state = "thinking";
                AssistService.handle('{"event": "text", "text": "Riley asked about Saturday."}');
                AssistService.handle('{"event": "done", "reason": "stop"}');
                compare(summary.assistState, "done");
                compare(text.text, "Riley asked about Saturday.");
                verify(!summary.stale);
                // New notifications make it stale and offer an update.
                summary.notifications = [one, two, {id: 9, appName: "Amazon", summary: "Delivery", body: "Tomorrow"}];
                verify(summary.stale);
                wait(100);
                verify(find(summary, "notificationSummaryRefresh").visible);
                // Another feature's answers don't show here.
                AssistService.requester = "elsewhere";
                compare(summary.assistState, "idle");
                compare(text.text, "");
                AssistService.requester = "notifications";
                // Dropping below the minimum closes it.
                summary.notifications = [one];
                verify(!summary.requested);
                console.log("NOTIFICATION_SUMMARY_RUNTIME_PASS"); Qt.quit();
            }
        }
    }
}
