pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl as ControlsImpl
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import "../.."
import "../../components" as UI

PanelWindow {
    id: root
    property var triggerItem: null
    property var notificationModel: NotificationCenter.historyModel
    readonly property real shadeTop: Units.dp(36)
    readonly property real barGap: Math.max(0,shadeTop-Units.topBarHeight)
    readonly property real maximumShadeHeight: Math.max(1,root.height-shadeTop-Units.shelfHeight-barGap)
    readonly property real naturalShadeHeight: Units.dp(16)*3+footer.implicitHeight
        +(mediaCard.visible ? mediaCard.implicitHeight+bodyLayout.spacing : 0)
        +(liveCards.visible ? liveCards.implicitHeight+bodyLayout.spacing : 0)
        +(notificationSummary.visible ? notificationSummary.implicitHeight+bodyLayout.spacing : 0)
        +Math.max(history.count===0 && !liveCards.visible ? Units.dp(96) : 0,notificationRows.implicitHeight)
    readonly property real shadeHeight: surface.height
    readonly property bool cardsExpanding: {
        for(let i=0;i<history.count;i++) if(history.itemAtIndex(i)?.expansionAnimating) return true;
        return false;
    }
    property bool screenshotFocusSuspended: false
    // quickshell ipc -p shell.qml call notifications toggleShade | summarise
    // Only the shade on the focused monitor answers.
    IpcHandler {
        target: "notifications"
        enabled: !!root.screen && root.screen.name === Hyprland.focusedMonitor?.name
        function toggleShade(): void { root.toggle(); }
        function summarise(): void { if (!root.visible) root.open(); notificationSummary.summarise(); }
    }
    signal historyRequested()
    signal clearAllRequested()
    onClearAllRequested: clearAll()
    property var clearAllQueue: []
    property var clearAllPending: []
    readonly property bool clearingAll: clearAllQueue.length > 0
        || clearAllCascade.running || clearAllFinish.running
    function clearAll() {
        if (clearingAll) return;
        const ids = [];
        for (let index = 0; index < notificationModel.count; ++index)
            ids.push(notificationModel.get(index).notificationId);
        clearAllQueue = ids;
        clearAllPending = ids.slice();
        dismissNext();
        if (clearAllQueue.length > 0) clearAllCascade.start();
    }
    function dismissNext() {
        if (clearAllQueue.length === 0) return;
        const id = clearAllQueue[0];
        clearAllQueue = clearAllQueue.slice(1);
        // Look up the row again: preceding wipe animations may have removed
        // cards since the queue was captured.
        let row = null;
        for (let index = 0; index < notificationModel.count; ++index) {
            if (notificationModel.get(index).notificationId === id) {
                row = history.itemAtIndex(index);
                break;
            }
        }
        if (row && row.notification?.id === id) row.dismiss();
        else {
            // Virtualized cards outside the viewport have no visible animation.
            const notification = NotificationCenter.notifications.find(item => item.id === id);
            if (notification) notification.dismiss();
        }
        if (clearAllQueue.length === 0) {
            clearAllCascade.stop();
            clearAllFinish.restart();
        }
    }
    function finishClearAll() {
        // A delegate can disappear during relayout before its wipe finishes.
        // Complete dismissal for the original batch using stable IDs.
        const remaining = NotificationCenter.notifications.filter(
            notification => clearAllPending.includes(notification.id));
        clearAllPending = [];
        for (const notification of remaining) notification.dismiss();
    }
    Timer {
        id: clearAllCascade
        interval: Motion.durationShort4
        repeat: true
        onTriggered: root.dismissNext()
    }
    Timer {
        id: clearAllFinish
        interval: Motion.durationShort4
        onTriggered: root.finishClearAll()
    }
    signal notificationSettingsRequested()
    Connections {
        target: PanelEffects
        function onCloseRequested() {
            if (!ScreenshotState.selecting && !root.screenshotFocusSuspended) root.close();
        }
    }
    visible: false
    function open() {
        PanelEffects.show(root);
        exitMotion.stop();
        NotificationCenter.shadeOpen = true;
        NotificationCenter.popupModel.clear();
        visible = true;
        surface.y = Units.dp(36) - Units.dp(48);
        surface.opacity = 0;
        enterMotion.restart();
        armGrab.restart();
    }
    function close() {
        if (!visible || exitMotion.running) return;
        PanelEffects.hide(root);
        enterMotion.stop();
        exitMotion.restart();
    }
    function toggle() { if (visible && !exitMotion.running) close(); else open(); }
    onVisibleChanged: if (!visible) {
        PanelEffects.hide(root);
        armGrab.stop();
        screenshotFocusResume.stop();
        screenshotFocusSuspended = false;
        NotificationCenter.shadeOpen = false;
    }
    screen: triggerItem?.QsWindow.window?.screen ?? Quickshell.screens[0] ?? null
    anchors { top: true; bottom: true; left: true; right: true }
    implicitWidth: screen?.width ?? 1920
    implicitHeight: screen?.height ?? 1080
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "alvarium-notification-shade"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.visible && !exitMotion.running && !ScreenshotState.selecting && !root.screenshotFocusSuspended
        ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    Connections {
        target: ScreenshotState
        function onSelectingChanged() {
            if (ScreenshotState.selecting) {
                root.screenshotFocusSuspended = true;
                screenshotFocusResume.stop();
                armGrab.stop();
            }
            else if (root.visible && !exitMotion.running) armGrab.restart();
        }
    }
    PanelDismissArea {
        anchors.fill: parent
        panel: surface
        active: root.visible && !exitMotion.running && !ScreenshotState.selecting && !root.screenshotFocusSuspended
        onDismissRequested: root.close()
    }
    Timer {
        id: armGrab
        interval: 120
        onTriggered: {
            if (root.visible && !exitMotion.running && !ScreenshotState.selecting) {
                surface.forceActiveFocus();
                if (root.screenshotFocusSuspended) screenshotFocusResume.restart();
            }
        }
    }
    // slurp releases its keyboard grab asynchronously. Allow compositor focus
    // events to settle before restoring outside-click dismissal.
    Timer {
        id: screenshotFocusResume
        interval: Motion.durationMedium1
        onTriggered: root.screenshotFocusSuspended = false
    }
    ParallelAnimation {
        id: enterMotion
        NumberAnimation { target: surface; property: "y"; to: Units.dp(36); duration: Motion.duration(Motion.durationMedium4); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate }
        NumberAnimation { target: surface; property: "opacity"; to: 1; duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
    }
    ParallelAnimation {
        id: exitMotion
        NumberAnimation { target: surface; property: "y"; to: Units.dp(36) - Units.dp(48); duration: Motion.duration(Motion.durationShort4); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedAccelerate }
        NumberAnimation { target: surface; property: "opacity"; to: 0; duration: Motion.duration(Motion.durationShort4); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
        onFinished: root.visible = false
    }
    Rectangle {
        id: surface
        x: root.width - Units.dp(24) - width
        y: Units.dp(36)
        width: Units.dp(376)
        height: Math.min(root.maximumShadeHeight,root.naturalShadeHeight)
        Behavior on height {
            enabled: root.visible && !root.cardsExpanding && !Motion.reducedMotion
            NumberAnimation { duration:Motion.duration(Motion.durationMedium2); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingEmphasizedDecelerate }
        }
        radius: Units.md.sys.shape.corner.extraLarge
        color: Colors.surface
        SurfaceElevation {
            anchors.fill: parent
            z: -1
            radius: surface.radius
            level: ElevationStyle.notificationShadeLevel
        }
        focus: true
        Keys.onEscapePressed: if (!ScreenshotState.selecting && !root.screenshotFocusSuspended) root.close()
        ColumnLayout {
            id:bodyLayout
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: footer.top
            anchors.margins: Units.dp(16)
            spacing: Spacing.space200
            // What's in progress stays above everything that has happened.
            Column {
                id: liveCards
                Layout.fillWidth: true
                Layout.preferredHeight: implicitHeight
                visible: LiveNotifications.cardIds.length > 0
                spacing: Units.dp(8)
                Repeater {
                    model: ScriptModel { values: LiveNotifications.cardIds }
                    delegate: LiveCard {
                        required property string modelData
                        liveId: modelData
                        width: liveCards.width
                    }
                }
            }
            SwipeMediaCard {
                id: mediaCard
                Layout.fillWidth: true
                Layout.preferredHeight: implicitHeight
                Layout.minimumHeight: implicitHeight
            }
            NotificationSummary {
                id: notificationSummary
                Layout.fillWidth: true
                Layout.preferredHeight: implicitHeight
                notifications: NotificationCenter.notifications
            }
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Column {
                    anchors.centerIn: parent
                    visible: history.count === 0 && !liveCards.visible
                    spacing: Units.dp(12)
                    UI.MaterialIcon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        icon: "emoji_events"
                        iconSize: Units.dp(24)
                        color: Colors.onSecondaryContainer
                    }
                    Text {
                        text: "You're all caught up"
                        color: Colors.onSecondaryContainer
                        font: Typography.md.sys.typescale["body-small"].font
                    }
                }
                Flickable {
                    id: history
                    anchors.fill: parent
                    clip: true
                    flickableDirection: Flickable.VerticalFlick
                    boundsBehavior: Flickable.DragAndOvershootBounds
                    boundsMovement: Flickable.StopAtBounds
                    property bool wheelScrolling: false
                    property real scrollTarget: 0
                    onDraggingChanged: if (dragging) {
                        wheelScrolling = false;
                        scrollMotion.stop();
                    }
                    QtObject {
                        id: wheelPosition
                        property real position: 0
                        onPositionChanged: if (history.wheelScrolling) history.contentY = Math.max(0,
                            Math.min(Math.max(0, history.contentHeight - history.height), position))
                        Behavior on position {
                            enabled: !Motion.reducedMotion && (history.wheelScrolling)
                            SpringAnimation {
                                id: scrollMotion
                                spring: Motion.qtSpring(Motion.springSlowSpatialStiffness)
                                damping: Motion.springSlowSpatialDamping / 3
                                epsilon: 0.1
                            }
                        }
                    }
                    property real edgePull: 0
                    SpringAnimation {
                        id: edgeReturn
                        target: history
                        property: "edgePull"
                        to: 0
                        spring: Motion.qtSpring(Motion.springSlowSpatialStiffness)
                        damping: Motion.springSlowSpatialDamping / 3
                        epsilon: 0.1
                    }
                    WheelHandler {
                        target: null
                        onWheel: event => {
                            const delta = event.pixelDelta.y !== 0 ? event.pixelDelta.y
                                : event.angleDelta.y / 120 * Units.dp(32);
                            if (delta === 0) return;
                            if (!history.wheelScrolling) {
                                history.cancelFlick();
                                wheelPosition.position = history.contentY;
                                history.scrollTarget = history.contentY;
                                history.wheelScrolling = true;
                            }
                            const maximum = Math.max(0, history.contentHeight - history.height);
                            const requested = history.scrollTarget - delta;
                            history.scrollTarget = Math.max(0, Math.min(maximum, requested));
                            wheelPosition.position = history.scrollTarget;
                            const excess = requested - history.scrollTarget;
                            if (excess !== 0) {
                                edgeReturn.stop();
                                history.edgePull = -Units.dp(8) * Math.tanh(excess / Units.dp(48));
                                edgeReturn.start();
                            }
                            event.accepted = true;
                        }
                    }
                    contentWidth: width
                    contentHeight: notificationRows.height
                    readonly property int count: notificationRepeater.count
                    function itemAtIndex(index) { return notificationRepeater.itemAt(index); }
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AlwaysOff }
                    Column {
                        id: notificationRows
                        width: history.width
                        spacing: 0
                        transform: Translate {
                            y: history.edgePull - Units.dp(8)
                                * Math.tanh(history.verticalOvershoot / Units.dp(48))
                        }
                        Repeater {
                            id: notificationRepeater
                            model: root.notificationModel
                            delegate: SwipeNotification {
                                required property int index
                                required property var notificationObject
                                required property string groupKey
                                required property bool firstInGroup
                                required property bool lastInGroup
                                notification: notificationObject
                                groupHeading: ""
                                groupFirst: firstInGroup
                                groupLast: lastInGroup
                                // Own the gap in the row's height so its initial layout
                                // reserves it even before expandable content settles.
                                trailingSpacing: !lastInGroup ? Units.dp(4)
                                    : index < history.count - 1 ? Units.notificationSpacing : 0
                                width: history.width
                            }
                        }
                    }
                }
            }
        }
        RowLayout {
            id: footer
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: Units.dp(16)
            anchors.rightMargin: Units.dp(16)
            anchors.bottomMargin: Units.dp(16)
            spacing: Spacing.space100
            UI.Button {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.minimumWidth: 0
                Accessible.name: "Notification history"
                backgroundColor: Colors.surfaceContainerHigh
                textColor: Colors.onSurfaceVariant
                onClicked: root.historyRequested()
                contentItem: UI.MaterialIcon {
                    icon: "history"
                    iconSize: Units.dp(20)
                    color: Colors.onSurfaceVariant
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
            UI.Button {
                Layout.preferredWidth: Units.dp(208)
                Layout.minimumWidth: Units.dp(208)
                Layout.maximumWidth: Units.dp(208)
                text: "Clear all"
                enabled: NotificationCenter.notifications.length > 0 && !root.clearingAll
                font: Typography.md.sys.typescale["label-small"].font
                Accessible.name: "Clear all notifications"
                backgroundColor: Colors.surfaceContainerHigh
                textColor: Colors.onSurfaceVariant
                onClicked: root.clearAllRequested()
            }
            UI.Button {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.minimumWidth: 0
                Accessible.name: "Notification settings"
                backgroundColor: Colors.surfaceContainerHigh
                textColor: Colors.onSurfaceVariant
                onClicked: root.notificationSettingsRequested()
                contentItem: UI.MaterialIcon {
                    icon: "notification_settings"
                    iconSize: Units.dp(20)
                    color: Colors.onSurfaceVariant
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }
    }
}
