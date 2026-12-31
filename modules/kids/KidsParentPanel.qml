import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import Quickshell.Io
import "../.."
import "../../components" as UI

// The grown-ups' settings, reached through the parent gate (or straight
// away on first run): the child's name, which apps appear, where videos and
// books come from, reading aloud, and the way out of Kids Space. Uses the desktop's own
// controls and colours, so it reads as "not for the child".
FocusScope {
    id: root
    required property var space
    property bool shown: false
    property var draft: ({})
    property string query: ""
    readonly property var fade: Motion.fallback("default", "effects", Motion.scheme)
    readonly property var shownApps: space.apps.filter(entry => !query || entry.name.toLocaleLowerCase().includes(query.toLocaleLowerCase()))
    visible: opacity > 0
    opacity: shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
    onShownChanged: {
        if (!shown) return;
        draft = JSON.parse(JSON.stringify(space.config));
        query = "";
        nameField.text = draft.name;
        videoField.text = draft.videoFolder;
        bookField.text = draft.bookFolder;
        searchField.text = "";
        readingCheck.running = true;
        forceActiveFocus();
    }

    // Whether books can find words in scans and listen to a child reading.
    Process {
        id: readingCheck
        property bool ocr: false
        property bool listen: false
        command: ["python3", root.space.localPath("../../scripts/kids-book"), "--check"]
        stdout: SplitParser {
            onRead: line => {
                try { const found = JSON.parse(line); readingCheck.ocr = found.ocr === true; readingCheck.listen = found.listen === true; } catch (error) {}
            }
        }
    }

    function toggle(id, on) {
        const next = Object.assign({}, draft);
        next.apps = draft.apps.filter(other => other !== id);
        if (on) next.apps.push(id);
        draft = next;
    }
    function done() {
        space.update({name: nameField.text.trim(), apps: draft.apps, videoFolder: videoField.text.trim() || "~/Videos/Kids",
            bookFolder: bookField.text.trim() || "~/Documents/Kids Books", speech: draft.speech !== false});
        space.firstRun = false;
        space.closeOverlay();
    }
    function input(action) { if (action === "back") done(); }
    Keys.onEscapePressed: done()

    Rectangle {
        anchors.fill: parent
        color: KidsStyle.scrim
        // Stops clicks reaching the page underneath.
        MouseArea { anchors.fill: parent }
    }
    Rectangle {
        id: sheet
        objectName: "kidsParentPanel"
        anchors.centerIn: parent
        width: Math.min(parent.width - Units.dp(48), Units.dp(880))
        height: Math.min(parent.height - Units.dp(48), Units.dp(820))
        radius: Units.dp(32)
        color: UI.Theme.surfaceContainer
        scale: root.shown ? 1 : 0.92
        Behavior on scale {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping; epsilon: 0.001 }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Units.dp(28)
            spacing: Units.dp(16)

            UI.TypeText {
                text: root.space.firstRun ? "Set up Kids Space" : "Kids Space settings"
                typescale: Typography.headline.medium
            }
            UI.TypeText {
                Layout.fillWidth: true
                text: "Choose what your child can open. Everything else stays out of reach until the sum on the lock button is answered."
                typescale: Typography.body.medium
                color: UI.Theme.onSurfaceVariant
                wrapMode: Text.Wrap
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: Units.dp(12)
                UI.TextField { id: nameField; objectName: "kidsNameField"; Layout.fillWidth: true; label: "Child's name"; leadingIcon: "face" }
                UI.TextField { id: videoField; Layout.fillWidth: true; label: "Videos folder"; leadingIcon: "smart_display" }
                UI.TextField { id: bookField; Layout.fillWidth: true; label: "Books folder"; leadingIcon: "auto_stories" }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: Units.dp(16)
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Units.dp(2)
                    UI.TypeText { text: "Read things out loud"; typescale: Typography.body.large }
                    UI.TypeText {
                        objectName: "kidsSpeechStatus"
                        Layout.fillWidth: true
                        text: root.space.speechEngine.startsWith("piper") ? "Names, jokes and facts are spoken with Piper (" + root.space.speechEngine.slice(6) + ")."
                            : root.space.speechEngine === "espeak-ng" ? "Names, jokes and facts are spoken with espeak-ng. For the natural voice, run sudo scripts/install-kids-voice."
                            : "No voice is installed yet: run sudo scripts/install-kids-voice, or install espeak-ng."
                        typescale: Typography.body.medium
                        color: UI.Theme.onSurfaceVariant
                        wrapMode: Text.Wrap
                    }
                    UI.TypeText {
                        objectName: "kidsReadingStatus"
                        Layout.fillWidth: true
                        text: readingCheck.listen && readingCheck.ocr ? "Books can be read along with, and scanned books are read with Tesseract."
                            : readingCheck.listen ? "Books can be read along with. For scanned books with no text, run sudo scripts/install-kids-reading."
                            : "For practice reading in books, and scanned books, run sudo scripts/install-kids-reading."
                        typescale: Typography.body.medium
                        color: UI.Theme.onSurfaceVariant
                        wrapMode: Text.Wrap
                    }
                }
                UI.Switch {
                    objectName: "kidsSpeechSwitch"
                    checked: root.draft.speech !== false
                    onToggled: root.draft = Object.assign({}, root.draft, {speech: checked})
                }
            }
            RowLayout {
                Layout.fillWidth: true
                UI.TypeText {
                    Layout.fillWidth: true
                    text: "Apps · " + root.draft.apps?.length + " allowed"
                    typescale: Typography.title.medium
                }
                UI.TextField {
                    id: searchField
                    Layout.preferredWidth: Units.dp(280)
                    label: "Find an app"
                    leadingIcon: "search"
                    onTextChanged: root.query = text.trim()
                }
            }
            ListView {
                id: appList
                objectName: "kidsAppList"
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: Units.dp(2)
                model: root.shownApps
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    readonly property bool allowed: (root.draft.apps ?? []).includes(modelData.id)
                    width: appList.width
                    height: Units.dp(64)
                    radius: Units.dp(16)
                    color: allowed ? UI.Theme.secondaryContainer : "transparent"
                    Behavior on color { ColorAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Units.dp(14)
                        anchors.rightMargin: Units.dp(14)
                        spacing: Units.dp(14)
                        Image {
                            Layout.preferredWidth: Units.dp(36)
                            Layout.preferredHeight: Units.dp(36)
                            source: root.space.iconFor(row.modelData)
                            sourceSize: Qt.size(Units.dp(72), Units.dp(72))
                            asynchronous: true
                        }
                        UI.TypeText {
                            Layout.fillWidth: true
                            text: row.modelData.name
                            typescale: Typography.body.large
                            elide: Text.ElideRight
                        }
                        UI.TypeText {
                            text: KidsStyle.pages[["play", "read", "watch", "create"].indexOf(root.space.pageFor(row.modelData)) + 1].label
                            typescale: Typography.label.large
                            color: UI.Theme.onSurfaceVariant
                        }
                        UI.Switch {
                            checked: row.allowed
                            onToggled: root.toggle(row.modelData.id, checked)
                        }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                UI.Button {
                    objectName: "kidsLeave"
                    variant: "text"
                    symbol: "logout"
                    text: "Leave Kids Space"
                    onClicked: Qt.quit()
                }
                Item { Layout.fillWidth: true }
                UI.Button {
                    objectName: "kidsDone"
                    variant: "filled"
                    symbol: "check"
                    text: "Done"
                    onClicked: root.done()
                }
            }
        }
    }
}
