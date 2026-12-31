import ".."
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

Controls.Popup {
    id: root

    property string text: ""
    property string actionText: ""
    property bool showClose: false
    property int duration: 5000
    property bool actionOnNewLine: false
    property var queue: []

    signal actionTriggered()

    function show(message, action) {
        if (visible) {
            let q = queue.slice();
            q.push({
                "text": message,
                "action": action || ""
            });
            queue = q;
        } else {
            text = message;
            actionText = action || "";
            open();
        }
    }

    parent: Controls.Overlay.overlay
    x: parent ? (parent.width - width) / 2 : 0
    y: parent ? parent.height - height - Units.dp(16) : 0
    width: Math.min(Units.dp(560), parent ? parent.width - Units.dp(32) : Units.dp(360))
    padding: Spacing.space200
    topPadding: Spacing.space75
    bottomPadding: Spacing.space75
    modal: false
    focus: false
    closePolicy: Controls.Popup.NoAutoClose
    onOpened: lifetime.restart()
    onClosed: {
        if (queue.length) {
            const next = queue[0];
            queue = queue.slice(1);
            Qt.callLater(() => {
                text = next.text;
                actionText = next.action;
                open();
            });
        }
    }

    HoverHandler {
        id: hover
    }

    Timer {
        id: lifetime

        interval: Math.max(4000, root.duration)
        running: root.visible && !hover.hovered && !action.activeFocus && !dismiss.activeFocus
        onTriggered: root.close()
    }

    background: Rectangle {
        color: Theme.inverseSurface
        radius: Units.md.sys.shape.corner.extraSmall
    }

    contentItem: GridLayout {
        columns: root.actionOnNewLine ? 1 : 3
        columnSpacing: Units.dp(8)
        rowSpacing: 0

        TypeText {
            Layout.fillWidth: true
            Layout.minimumHeight: Units.dp(36)
            text: root.text
            color: Theme.inverseOnSurface
            typescale: Typography.body.medium
            wrapMode: Text.Wrap
            verticalAlignment: Text.AlignVCenter
            Accessible.role: Accessible.AlertMessage
        }

        Button {
            id: action

            visible: root.actionText.length > 0
            Layout.alignment: Qt.AlignRight
            text: root.actionText
            variant: "text"
            textColor: Theme.inversePrimary
            onClicked: {
                root.actionTriggered();
                root.close();
            }
        }

        AppBarIconButton {
            id: dismiss

            visible: root.showClose
            symbol: "close"
            iconColor: Theme.inverseOnSurface
            accessibleName: "Dismiss notification"
            onClicked: root.close()
        }

    }

    enter: Transition {
        NumberAnimation {
            property: "opacity"
            from: 0
            to: 1
            duration: Motion.duration(Motion.durationShort3)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingEmphasizedDecelerate
        }

    }

    exit: Transition {
        NumberAnimation {
            property: "opacity"
            to: 0
            duration: Motion.duration(Motion.durationShort2)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingEmphasizedAccelerate
        }

    }

}
