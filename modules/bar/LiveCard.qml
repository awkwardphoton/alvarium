pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI
import "../../LiveNotifications.js" as Live

// A live notification in the shade, laid out like NotificationCard. It can be
// swiped away, or dismissed with Delete; Clear all leaves it alone.
Item {
    id: root
    required property string liveId
    property var record: LiveNotifications.records[liveId] ?? null
    readonly property var live: record ?? ({title: "", text: "", icon: "", progress: null, actions: [], command: [], startedAt: 0})
    readonly property bool clickable: live.command.length > 0
    readonly property int minutes: Math.max(0, Math.floor((NotificationCenter.now - live.startedAt) / 60000))
    readonly property string age: minutes === 0 ? "Now" : minutes < 60 ? minutes + "m" : Math.floor(minutes / 60) + "h"
    property real swipeOffset: 0
    property bool dismissing: false
    implicitHeight: Math.max(avatar.height, content.implicitHeight) + Units.notificationPadding * 2
    objectName: "liveCard-" + liveId

    function dismiss() {
        if (dismissing) return;
        settling.stop();
        dismissing = true;
        settling.to = swipeOffset < 0 ? -width : width;
        settling.start();
    }
    function finishSwipe() {
        settling.stop();
        dismissing = Math.abs(swipeOffset) > width * 0.25;
        settling.to = dismissing ? (swipeOffset < 0 ? -width : width) : 0;
        settling.start();
    }
    NumberAnimation {
        id: settling
        target: root
        property: "swipeOffset"
        duration: Motion.duration(Motion.durationShort4)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: root.dismissing ? Motion.easingEmphasizedAccelerate : Motion.easingEmphasizedDecelerate
        onFinished: if (root.dismissing) LiveNotifications.dismiss(root.liveId)
    }

    Rectangle {
        id: card
        anchors.fill: parent
        radius: Units.md.sys.shape.corner.extraLarge
        color: Colors.surfaceContainerHigh
        enabled: !root.dismissing
        transform: Translate { x: root.swipeOffset }
        opacity: Math.max(0, 1 - Math.abs(root.swipeOffset) / Math.max(1, root.width))
        activeFocusOnTab: true
        Accessible.role: root.clickable ? Accessible.Button : Accessible.StaticText
        Accessible.name: [root.live.title, root.live.text, Live.chipText(root.live)].filter(part => part).join(", ")
        Accessible.description: "Swipe sideways or press Delete to put it away"
        Accessible.onPressAction: LiveNotifications.run(root.live.command)
        Keys.onDeletePressed: root.dismiss()
        Keys.onReturnPressed: LiveNotifications.run(root.live.command)
        Keys.onSpacePressed: LiveNotifications.run(root.live.command)
        TapHandler { enabled: root.clickable; onTapped: LiveNotifications.run(root.live.command) }
        HoverHandler { id: hover; cursorShape: root.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor }
        DragHandler {
            target: null
            acceptedButtons: Qt.LeftButton
            yAxis.enabled: false
            onActiveTranslationChanged: if (active) root.swipeOffset = activeTranslation.x
            onActiveChanged: {
                if (active) { settling.stop(); root.dismissing = false; }
                else root.finishSwipe();
            }
            onCanceled: { root.dismissing = false; settling.to = 0; settling.restart(); }
        }
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: Colors.onSurface
            opacity: root.clickable ? StateLayer.opacityFor(true, false, false, hover.hovered) : 0
        }
        UI.FocusRing { targetRadius: parent.radius; shown: card.activeFocus }

        Rectangle {
            id: avatar
            x: Units.notificationPadding
            y: Units.notificationPadding
            width: Units.dp(40)
            height: width
            radius: width / 2
            color: Colors.primaryContainer
            UI.MaterialIcon {
                anchors.centerIn: parent
                icon: root.live.icon
                iconSize: Units.dp(24)
                color: Colors.onPrimaryContainer
            }
        }
        ColumnLayout {
            id: content
            anchors.left: avatar.right
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Units.notificationPadding
            spacing: Units.dp(2)
            Item {
                Layout.fillWidth: true
                implicitHeight: title.implicitHeight
                UI.TypeText {
                    id: title
                    width: Math.min(implicitWidth, parent.width - ageText.implicitWidth - Units.dp(6)
                        - (chipText.text ? chipText.implicitWidth + Units.dp(12) : 0))
                    text: root.live.title
                    textFormat: Text.PlainText
                    typescale: Typography.title.medium
                    color: Colors.onSurface
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }
                UI.TypeText {
                    id: ageText
                    anchors.left: title.right
                    anchors.leftMargin: Units.dp(6)
                    anchors.baseline: title.baseline
                    text: "· " + root.age
                    typescale: Typography.body.medium
                    color: Colors.onSurfaceVariant
                }
                // What the chip says: the percentage, or the sender's own few characters.
                UI.TypeText {
                    id: chipText
                    anchors.right: parent.right
                    anchors.baseline: title.baseline
                    text: Live.chipText(root.live)
                    textFormat: Text.PlainText
                    typescale: Typography.label.large
                    color: Colors.primary
                }
            }
            UI.TypeText {
                Layout.fillWidth: true
                visible: text.length > 0
                text: root.live.text
                textFormat: Text.PlainText
                typescale: Typography.body.medium
                color: Colors.onSurfaceVariant
                wrapMode: Text.Wrap
                elide: Text.ElideRight
                maximumLineCount: 2
            }
            LiveProgress {
                Layout.fillWidth: true
                Layout.topMargin: Units.dp(6)
                visible: root.live.progress !== null
                progress: root.live.progress
            }
            Flow {
                visible: root.live.actions.length > 0
                Layout.fillWidth: true
                Layout.topMargin: Units.dp(4)
                Layout.leftMargin: -Units.dp(12)
                Layout.bottomMargin: -Units.dp(8)
                Repeater {
                    // Posts arrive often; only new buttons when they change.
                    model: root.live.actions.length
                    delegate: UI.Button {
                        required property int index
                        readonly property var choice: root.live.actions[index] ?? {label: "", command: []}
                        text: choice.label
                        variant: "text"
                        onClicked: LiveNotifications.run(choice.command)
                    }
                }
            }
        }
    }
}
