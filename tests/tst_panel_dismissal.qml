import QtQuick
import QtQuick.Controls
import QtTest
import "../modules/bar" as Bar

TestCase {
    id: test
    name: "PanelDismissal"
    width: 400
    height: 320
    visible: true
    when: windowShown
    property int dismissals: 0
    Bar.PanelDismissArea {
        id: dismissal
        anchors.fill: parent
        panel: card
        onDismissRequested: test.dismissals++
    }
    Rectangle {
        id: card
        x: 100; y: 80; width: 200; height: 160
        color: "white"
        TextField { id: editor; x: 15; y: 15; width: 170; height: 40 }
    }
    function init() {
        dismissals = 0;
        dismissal.active = true;
        dismissal.keyboardEnabled = true;
    }
    function test_outsideClick() {
        mouseClick(dismissal, 20, 20);
        compare(dismissals, 1);
    }
    function test_insideClickStaysOpen() {
        mouseClick(card, 100, 110);
        compare(dismissals, 0);
    }
    function test_escapeWithFocusedControl() {
        editor.forceActiveFocus();
        tryCompare(editor, "activeFocus", true);
        keyClick(Qt.Key_Escape);
        compare(dismissals, 1);
    }
    function test_disabledKeyboardDuringCapture() {
        dismissal.keyboardEnabled = false;
        editor.forceActiveFocus();
        keyClick(Qt.Key_Escape);
        compare(dismissals, 0);
    }
    function test_inactivePanelDoesNotInterceptEscape() {
        dismissal.active = false;
        editor.forceActiveFocus();
        keyClick(Qt.Key_Escape);
        compare(dismissals, 0);
    }
}
