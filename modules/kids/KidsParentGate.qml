import QtQuick
import "../.."
import "../../components" as UI

// Grown-ups only: a times-table sum stands between the child and the
// settings. Typed on the pad by touch, number keys or the controller.
Item {
    id: root
    required property var space
    property bool shown: false
    property int first: 7
    property int second: 8
    property string typed: ""
    property int focusIndex: 0
    property bool wrong: false
    readonly property var keys: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "backspace", "0", "check"]
    readonly property var fade: Motion.fallback("default", "effects", Motion.scheme)
    visible: opacity > 0
    opacity: shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
    onShownChanged: if (shown) ask()

    function ask() {
        first = 6 + Math.floor(Math.random() * 4);
        second = 6 + Math.floor(Math.random() * 4);
        typed = "";
        wrong = false;
        focusIndex = 0;
    }
    function digit(number) {
        if (typed.length < 3) typed += String(number);
        wrong = false;
    }
    function press(key) {
        if (key === "backspace") typed = typed.slice(0, -1);
        else if (key === "check") check();
        else digit(Number(key));
    }
    function check() {
        if (typed.length === 0) return;
        if (Number(typed) === first * second) {
            space.sound("switch-on");
            space.overlay = "parent";
            return;
        }
        space.sound("switch-off");
        wrong = true;
        if (!Motion.reducedMotion) shake.restart();
        retry.restart();
    }
    function close() { space.closeOverlay(); }
    function input(action) {
        const column = focusIndex % 3;
        if (action === "left" && column > 0) focusIndex--;
        else if (action === "right" && column < 2) focusIndex++;
        else if (action === "up" && focusIndex >= 3) focusIndex -= 3;
        else if (action === "down" && focusIndex < 9) focusIndex += 3;
        else if (action === "activate") press(keys[focusIndex]);
        else if (action === "back") { if (typed.length) typed = typed.slice(0, -1); else close(); }
    }
    Timer { id: retry; interval: 900; onTriggered: root.ask() }

    Rectangle {
        anchors.fill: parent
        color: KidsStyle.scrim
        MouseArea { anchors.fill: parent; onClicked: root.close() }
    }
    Rectangle {
        id: card
        objectName: "kidsParentGate"
        anchors.centerIn: parent
        width: Units.dp(420)
        height: column.implicitHeight + Units.dp(64)
        radius: KidsStyle.cardRadius
        color: KidsStyle.card
        scale: root.shown ? 1 : 0.88
        Behavior on scale {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping; epsilon: 0.001 }
        }
        transform: Translate { id: nudge; x: 0 }
        SequentialAnimation {
            id: shake
            loops: 1
            NumberAnimation { target: nudge; property: "x"; to: -Units.dp(16); duration: 60 }
            NumberAnimation { target: nudge; property: "x"; to: Units.dp(14); duration: 80 }
            NumberAnimation { target: nudge; property: "x"; to: -Units.dp(8); duration: 80 }
            NumberAnimation { target: nudge; property: "x"; to: 0; duration: 80 }
        }
        // Keep taps on the card from closing it.
        MouseArea { anchors.fill: parent }

        KidsRoundButton {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Units.dp(16)
            size: Units.dp(48)
            symbol: "close"
            accessibleName: "Close"
            background: "#EEF0F8"
            onClicked: root.close()
        }

        Column {
            id: column
            anchors.horizontalCenter: parent.horizontalCenter
            y: Units.dp(32)
            spacing: Units.dp(14)
            UI.MaterialIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                icon: "lock"; iconSize: Units.dp(40); fill: 1; color: KidsStyle.pages[0].color
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Grown-ups only"
                font.family: KidsStyle.family; font.pixelSize: Units.dp(26); font.weight: Font.Bold
                color: KidsStyle.ink
            }
            Text {
                objectName: "kidsGateQuestion"
                anchors.horizontalCenter: parent.horizontalCenter
                text: "What is " + root.first + " × " + root.second + "?"
                font.family: KidsStyle.family; font.pixelSize: Units.dp(20)
                color: KidsStyle.inkSoft
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Units.dp(200); height: Units.dp(64); radius: Units.dp(20)
                color: root.wrong ? "#FDE2DE" : "#F4F5FA"
                border.width: Units.dp(2)
                border.color: root.wrong ? "#E0532F" : "#DADDEB"
                Behavior on color { ColorAnimation { duration: root.fade.duration } }
                Text {
                    anchors.centerIn: parent
                    text: root.typed.length ? root.typed : "?"
                    font.family: KidsStyle.family; font.pixelSize: Units.dp(34); font.weight: Font.Bold
                    color: root.typed.length ? KidsStyle.ink : "#B0B3C6"
                }
            }
            Grid {
                anchors.horizontalCenter: parent.horizontalCenter
                columns: 3
                spacing: Units.dp(10)
                Repeater {
                    model: root.keys
                    delegate: KidsKey {
                        required property string modelData
                        required property int index
                        objectName: "kidsKey-" + modelData
                        label: /^\d$/.test(modelData) ? modelData : ""
                        symbol: /^\d$/.test(modelData) ? "" : modelData
                        color: modelData === "check" ? KidsStyle.pages[0].color : "#EEF0F8"
                        foreground: modelData === "check" ? "white" : KidsStyle.ink
                        focused: root.space.keyboardMode && root.focusIndex === index
                        onClicked: { root.focusIndex = index; root.press(modelData); }
                    }
                }
            }
        }
    }
}
