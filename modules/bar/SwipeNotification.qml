pragma ComponentBehavior: Bound
import QtQuick
import "../.."

Item {
    id: row
    property bool persistent: true
    property double receivedAt: NotificationCenter.receivedTimes[row.notification?.id] ?? Date.now()
    signal popupExpired()
    required property var notification
    width: Units.notificationWidth
    property bool groupFirst: true
    property bool groupLast: true
    property real trailingSpacing: 0
    property string groupHeading: ""
    readonly property real headingHeight: groupHeading.length > 0 ? groupTitle.implicitHeight + Units.dp(16) : 0
    implicitHeight: headingHeight + card.height + trailingSpacing
    height: implicitHeight
    property real swipeOffset: 0
    property bool dismissing: false
    readonly property bool expansionAnimating:card.expansionAnimating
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
    Text {
        id: groupTitle
        y: Units.dp(8)
        width: parent.width
        visible: row.groupHeading.length > 0
        text: row.groupHeading
        font: Typography.md.sys.typescale["label-small"].font
        color: Colors.onSurfaceVariant
        elide: Text.ElideRight
    }
    SurfaceElevation {
        x:card.x; y:card.y
        width:card.width; height:card.height
        visible:!row.persistent
        level:ElevationStyle.notificationPopupLevel
        radius:card.radius
        transform:Translate { x:row.swipeOffset }
        opacity:card.opacity
    }
    NotificationCard {
        id: card
        y: row.headingHeight
        notification: row.notification
        persistent: row.persistent
        onPopupExpired:row.popupExpired()
        managedDismissal: true
        onDismissRequested: row.dismiss()
        enabled: !row.dismissing && !removing
        receivedAt: row.receivedAt
        width: row.width
        height: implicitHeight
        topCornerRadius: row.groupFirst ? Units.md.sys.shape.corner.extraLarge : Units.md.sys.shape.corner.small
        bottomCornerRadius: row.groupLast ? Units.md.sys.shape.corner.extraLarge : Units.md.sys.shape.corner.small
        transform: Translate { x: row.swipeOffset }
        opacity: Math.max(0, 1 - Math.abs(row.swipeOffset) / row.width)
        DragHandler {
            id: swipe
            target: null
            acceptedButtons: Qt.LeftButton
            yAxis.enabled: false
            onActiveTranslationChanged: if (active) row.swipeOffset = activeTranslation.x
            onActiveChanged: {
                if (active) { settling.stop(); row.dismissing = false; }
                else row.finishSwipe();
            }
            onCanceled: { row.dismissing = false; settling.to = 0; settling.restart(); }
        }
    }
    NumberAnimation {
        id: settling
        target: row
        property: "swipeOffset"
        duration: Motion.duration(Motion.durationShort4)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: row.dismissing ? Motion.easingEmphasizedAccelerate : Motion.easingEmphasizedDecelerate
        onFinished: if (row.dismissing) row.notification?.dismiss()
    }
    ListView.onRemove: card.removing = true
}
