import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Controls.impl as ControlsImpl
import QtQuick.Layouts
import Quickshell
import "../.."
import "../../components" as UI

// First login on an account nobody has set up: is it for a grown-up or a
// child? A grown-up's account needs an administrator's password (asked by
// this screen's own PolkitPrompt); a child's needs none, since it only takes
// freedom away. Once chosen, it quits and scripts/alvarium-session starts the
// right session.
Scope {
    id: root
    property alias window: window
    property alias service: service
    property alias confirmDialog: confirmChild
    property int focusIndex: 0
    // "", "confirm-child" or "done".
    property string stage: ""
    property string chosenType: ""
    readonly property bool windowed: Quickshell.env("ALVARIUM_WELCOME_WINDOWED") === "1"
    // Tests turn this off: quitting during a test's wait aborts Qt.
    property bool quitWhenDone: true

    function choose(type) {
        if (service.busy) return;
        chosenType = type;
        if (type === "child") stage = "confirm-child";
        else service.setType(service.currentUser, "adult");
    }
    function input(key) {
        if (stage === "confirm-child") return;
        if (key === Qt.Key_Left) focusIndex = 0;
        else if (key === Qt.Key_Right) focusIndex = 1;
        else if (key === Qt.Key_Return || key === Qt.Key_Enter || key === Qt.Key_Space) choose(focusIndex === 0 ? "adult" : "child");
    }

    onStageChanged: if (stage === "confirm-child") confirmChild.open(); else confirmChild.close()

    AccountService {
        id: service
        onFinished: (ok, message) => {
            if (!ok) return;
            root.stage = "done";
            if (root.quitWhenDone) leave.restart();
        }
    }
    // A moment to read "All set" before the session starts over.
    Timer { id: leave; interval: 1600; onTriggered: Qt.quit() }
    PolkitPrompt {}

    Controls.ApplicationWindow {
        id: window
        visible: true
        width: 1280
        height: 800
        title: "Welcome to Alvarium"
        color: UI.Theme.surface
        Component.onCompleted: if (!root.windowed) showFullScreen()

        Item {
            objectName: "welcomeStage"
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => root.input(event.key)

            ColumnLayout {
                anchors.centerIn: parent
                width: Math.min(parent.width - Units.dp(64), Units.dp(840))
                spacing: Units.dp(28)
                opacity: root.stage === "done" ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: Motion.fallback("default", "effects", Motion.scheme).duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingDefaultEffects } }

                ControlsImpl.ColorImage {
                    Layout.alignment: Qt.AlignHCenter
                    source: "../../assets/icons/alvarium-owl.svg"
                    sourceSize: Qt.size(Units.dp(72), Units.dp(72))
                    color: UI.Theme.primary
                }
                UI.TypeText {
                    Layout.fillWidth: true
                    text: "Welcome to Alvarium"
                    typescale: Typography.display.small
                    horizontalAlignment: Text.AlignHCenter
                }
                UI.TypeText {
                    Layout.fillWidth: true
                    text: "Who will use this account?"
                    typescale: Typography.title.large
                    color: UI.Theme.onSurfaceVariant
                    horizontalAlignment: Text.AlignHCenter
                }
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: Units.dp(28)
                    WelcomeChoice {
                        objectName: "welcomeAdult"
                        symbol: "person"
                        title: "A grown-up"
                        description: "The full Alvarium desktop: every app, the settings and everything else."
                        note: "Needs an administrator's password."
                        focused: root.focusIndex === 0
                        onChosen: { root.focusIndex = 0; root.choose("adult"); }
                    }
                    WelcomeChoice {
                        objectName: "welcomeChild"
                        symbol: "child_care"
                        title: "A child"
                        description: "Kids Space: big pictures, simple controls, and only the apps and videos a grown-up allows."
                        note: "Changing it later needs a grown-up's password."
                        accent: KidsStyle.pages[1].color
                        accentContainer: KidsStyle.pages[1].soft
                        focused: root.focusIndex === 1
                        onChosen: { root.focusIndex = 1; root.choose("child"); }
                    }
                }
                UI.TypeText {
                    objectName: "welcomeError"
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: root.service.error
                    typescale: Typography.body.medium
                    color: UI.Theme.error
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                }
                UI.Button {
                    Layout.alignment: Qt.AlignHCenter
                    variant: "text"
                    symbol: "logout"
                    text: "Not now, log out"
                    onClicked: Qt.quit()
                }
            }

            // After choosing.
            Column {
                anchors.centerIn: parent
                spacing: Units.dp(16)
                opacity: root.stage === "done" ? 1 : 0
                visible: opacity > 0
                scale: root.stage === "done" ? 1 : 0.9
                Behavior on opacity { NumberAnimation { duration: Motion.fallback("default", "effects", Motion.scheme).duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingDefaultEffects } }
                Behavior on scale {
                    enabled: !Motion.reducedMotion
                    SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping; epsilon: 0.001 }
                }
                UI.TypeText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "All set"
                    typescale: Typography.display.small
                }
                UI.TypeText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.chosenType === "child" ? "Starting Kids Space…" : "Starting Alvarium…"
                    typescale: Typography.title.large
                    color: UI.Theme.onSurfaceVariant
                }
            }

            UI.Dialog {
                id: confirmChild
                objectName: "welcomeConfirmChild"
                parent: window.contentItem
                width: Math.min(Units.dp(460), window.width - Units.dp(48))
                symbol: "child_care"
                title: "Set this up for a child?"
                supportingText: "This account will open Kids Space instead of the desktop. Only a grown-up with an administrator's password can change it back."
                acceptText: "Set up for a child"
                rejectText: "Go back"
                onAccepted: { root.stage = ""; root.service.restrictSelf(); }
                onRejected: if (root.stage === "confirm-child") root.stage = ""
                onClosed: if (root.stage === "confirm-child") root.stage = ""
            }
        }
    }
}
