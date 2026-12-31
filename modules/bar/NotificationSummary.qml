import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI
import "../../components/assist" as Assist

// Offers a summary of the notifications in the shade, written by the local
// model through AssistService. Nothing is sent until it is asked for. The
// summary stays until it is dismissed; if notifications change meanwhile it
// offers to update.
Item {
    id: root
    // Quickshell notification objects, in any order.
    property var notifications: []
    // Fewer than this and there is nothing worth summarising.
    property int minimumCount: 2
    readonly property int count: notifications.length
    readonly property bool available: count >= minimumCount
    // Set while the summary card is open.
    property bool requested: false
    // The notifications the shown summary covers, as a sorted id list.
    property string summaryKey: ""
    readonly property string currentKey: notifications.map(notification => notification.id).sort((a, b) => a - b).join(",")
    readonly property bool stale: requested && summaryKey !== currentKey
    readonly property bool mine: AssistService.requester === "notifications"
    readonly property string assistState: requested && mine ? AssistService.state : "idle"
    readonly property bool writing: assistState === "thinking"
    readonly property var fade: Motion.fallback("default", "effects", Motion.scheme)
    readonly property var spring: Motion.md.sys.motion.spring["default"].spatial

    implicitHeight: available || requested ? (requested ? card.implicitHeight : offer.implicitHeight) : 0
    visible: implicitHeight > 0.5
    clip: true
    Behavior on implicitHeight {
        enabled: !Motion.reducedMotion
        NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate }
    }

    onAvailableChanged: if (!available && requested) dismiss()

    function prompt() {
        // Newest first, so the cut-off drops the oldest.
        const newest = notifications.slice().sort((a, b) => b.id - a.id).slice(0, 20);
        const lines = newest.map(notification => {
            const body = String(notification.body || "").replace(/<[^>]*>/g, "").replace(/\s+/g, " ").trim().slice(0, 240);
            const title = String(notification.summary || "").trim();
            return "- " + (notification.appName || "An app") + (title ? ": " + title : "") + (body ? " — " + body : "");
        });
        return "Summarise these notifications, newest first" + (count > newest.length ? " (" + (count - newest.length) + " older ones left out)" : "")
            + ":\n" + lines.join("\n");
    }
    function summarise() {
        summaryKey = currentKey;
        requested = true;
        AssistService.ask("You summarise a person's desktop notifications for them. Write one to three short, plain sentences that group related "
            + "notifications and lead with anything that needs action or has a time. Speak to the person as \"you\". No preamble, no lists, no markdown.",
            prompt(), {maxTokens: 220, requester: "notifications"});
    }
    function dismiss() {
        if (mine && AssistService.busy) AssistService.cancel();
        requested = false;
    }

    // Closed: one suggestion chip.
    UI.Reveal {
        id: offer
        anchors.left: parent.left
        anchors.right: parent.right
        implicitHeight: chip.implicitHeight
        shown: !root.requested && root.available
        hiddenScale: 1
        Assist.AssistChip {
            id: chip
            objectName: "notificationSummaryOffer"
            text: "Summarise " + root.count + " notifications"
            assistState: "idle"
            onClicked: root.summarise()
        }
    }

    // Open: the summary card.
    UI.Reveal {
        anchors.left: parent.left
        anchors.right: parent.right
        implicitHeight: card.implicitHeight
        shown: root.requested
        hiddenScale: 0.96
        Assist.AssistSurface {
            id: card
            objectName: "notificationSummaryCard"
            width: parent.width
            radius: Units.md.sys.shape.corner.large
            color: Colors.surfaceContainerHigh
            padding: Units.dp(16)
            spacing: Spacing.space100
            assistState: root.assistState
            RowLayout {
                Layout.fillWidth: true
                spacing: Spacing.space100
                Assist.AssistMark { size: Units.dp(20); assistState: root.assistState }
                UI.TypeText {
                    Layout.fillWidth: true
                    text: AssistService.startingServer && root.mine ? "Starting your local model…" : "Summary"
                    typescale: Typography.title.small
                    color: Colors.onSurface
                    elide: Text.ElideRight
                }
                UI.IconButton {
                    objectName: "notificationSummaryRefresh"
                    visible: root.stale && !AssistService.busy
                    size: 0
                    variant: "standard"
                    symbol: "refresh"
                    accessibleName: "Update summary"
                    onClicked: root.summarise()
                }
                UI.IconButton {
                    size: 0
                    variant: "standard"
                    symbol: "close"
                    accessibleName: AssistService.busy && root.mine ? "Stop summary" : "Close summary"
                    onClicked: root.dismiss()
                }
            }
            Item {
                Layout.fillWidth: true
                implicitHeight: root.writing ? placeholder.implicitHeight : summary.implicitHeight
                Behavior on implicitHeight {
                    enabled: !Motion.reducedMotion
                    NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve }
                }
                Assist.AssistPlaceholder {
                    id: placeholder
                    anchors.left: parent.left
                    anchors.right: parent.right
                    lines: 2
                    shown: root.writing
                    assistState: root.assistState
                }
                UI.Reveal {
                    id: summary
                    anchors.left: parent.left
                    anchors.right: parent.right
                    implicitHeight: summaryText.implicitHeight
                    hiddenScale: 1
                    shown: !root.writing
                    UI.TypeText {
                        id: summaryText
                        objectName: "notificationSummaryText"
                        width: parent.width
                        text: root.assistState === "error" ? AssistService.errorMessage
                            : root.mine ? AssistService.text : ""
                        typescale: Typography.body.medium
                        color: root.assistState === "error" ? Colors.error : Colors.onSurface
                        wrapMode: Text.WordWrap
                    }
                }
            }
            UI.Reveal {
                Layout.fillWidth: true
                implicitHeight: attribution.implicitHeight
                shown: root.assistState === "done"
                Assist.AssistAttribution {
                    id: attribution
                    width: parent.width
                    assistState: root.assistState
                    source: AssistService.modelName.length ? AssistService.modelName : "a local model"
                    note: root.stale ? "Notifications changed since." : "Check important details."
                }
            }
        }
    }
}
