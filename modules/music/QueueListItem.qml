pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI
import "../bar" as Bar

UI.ListItem {
    id: row
    required property var modelData
    required property int index
    property int queueLength: 0
    property bool favourite:false
    signal favouriteRequested(string url)
    property bool current: false
    property color foreground: UI.Theme.onSurface
    property color activeFill: UI.Theme.primaryContainer
    property color activeText: UI.Theme.onPrimaryContainer
    property real swipeOffset: 0
    property bool dismissing: false
    readonly property bool settling: swipeSettling.running
    property bool reordering: false
    property bool managedReorder:false
    property bool lifted:reordering
    property real dragOffset:0
    signal reorderStarted()
    signal reorderMoved(real delta)
    signal reorderEnded(bool canceled)
    signal contextRequested(int index, var item, real x, real y)
    TapHandler {acceptedButtons:Qt.RightButton;onTapped:point=>row.contextRequested(row.index,row,point.position.x,point.position.y)}
    Keys.onPressed:event=>{if(event.key===Qt.Key_Menu || (event.key===Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier))){row.contextRequested(row.index,row,0,row.height);event.accepted=true;}}
    signal playRequested(int index)
    signal removeRequested(int index)
    signal moveRequested(int from, int to)

    objectName: "queueRow" + index
    text: modelData.title || "Unknown track"
    supportingText: modelData.artist || "Unknown artist"
    trailingText: Math.floor((modelData.duration || 0) / 60) + ":" + String(Math.floor((modelData.duration || 0) % 60)).padStart(2, "0")
    labelColor: current || lifted ? activeText : foreground
    detailColor: labelColor
    backgroundColor: current ? activeFill : UI.Theme.surfaceContainer
    leadingIcon: current ? "equalizer" : "music_note"
    swipeEnabled: false // This row uses the shade's animated dismissal, not ListItem's immediate swipe signal.
    pressedStateOpacity: 0.12
    dragged:lifted
    scale:lifted?1.02:1
    transform: Translate { x:row.swipeOffset;y:row.dragOffset }
    Behavior on scale { enabled:!Motion.reducedMotion;SpringAnimation { spring:Motion.qtSpring(Motion.springFastSpatialStiffness);damping:Motion.springFastSpatialDamping } }
    Behavior on dragOffset { enabled:!Motion.reducedMotion && !row.lifted;SpringAnimation { spring:Motion.qtSpring(Motion.springDefaultSpatialStiffness);damping:Motion.springDefaultSpatialDamping } }
    Bar.SurfaceElevation {
        anchors.fill:parent;z:-1;radius:Units.md.sys.shape.corner.large;level:3;opacity:row.lifted?1:0
        Behavior on opacity { enabled:!Motion.reducedMotion;NumberAnimation { duration:Motion.duration(Motion.durationShort3);easing.type:Easing.BezierSpline;easing.bezierCurve:Motion.easingFastEffects } }
    }
    Behavior on backgroundColor { enabled:!Motion.reducedMotion;ColorAnimation { duration:Motion.duration(Motion.durationShort3);easing.type:Easing.BezierSpline;easing.bezierCurve:Motion.easingFastEffects } }
    opacity: Math.max(0, 1 - Math.abs(swipeOffset) / Math.max(1, width))
    onClicked: if (!dismissing && !reordering) playRequested(index)
    Accessible.description: supportingText + ". Swipe left or right, or press Delete, to remove from queue."
    Keys.onDeletePressed: dismiss()

    function dismiss() {
        if (dismissing) return;
        swipeSettling.stop();
        dismissing = true;
        swipeSettling.to = swipeOffset < 0 ? -width : width;
        swipeSettling.start();
    }
    function finishSwipe() {
        swipeSettling.stop();
        dismissing = Math.abs(swipeOffset) > width * 0.25;
        swipeSettling.to = dismissing ? (swipeOffset < 0 ? -width : width) : 0;
        swipeSettling.start();
    }
    content: Component {
        ColumnLayout {
            // The custom content slot shares remaining width with duration and the trailing handle.
            implicitWidth: 0
            spacing: 0
            RowLayout {
                Layout.fillWidth:true
                UI.TypeText { Layout.fillWidth:true; Layout.minimumWidth:0;text:row.text;typescale:Typography.body.medium;color:row.labelColor;elide:Text.ElideRight }
                UI.TypeText { text:row.trailingText;typescale:Typography.label.small;color:row.detailColor }
            }
            UI.TypeText { Layout.fillWidth:true; text:row.supportingText;typescale:Typography.body.small;color:row.detailColor;elide:Text.ElideRight }
        }
    }
    trailing: Component {
        RowLayout {
            spacing:0
            UI.IconButton {objectName:"queueFavourite"+row.index;variant:"standard";symbol:"favorite";checkable:true;checked:row.favourite;accessibleName:checked ? "Remove from favourites" : "Add to favourites";onClicked:row.favouriteRequested(row.modelData.url)}
        UI.IconButton {
            id: handle
            objectName: "queueReorder" + row.index
            variant: "standard"
            symbol: "drag_indicator"
            iconColor: row.labelColor
            accessibleName: "Reorder " + row.text + "; use up or down arrow"
            enabled: !row.dismissing
            Keys.onUpPressed: row.moveRequested(row.index, Math.max(0, row.index - 1))
            Keys.onDownPressed: row.moveRequested(row.index, Math.min(row.queueLength - 1, row.index + 1))
            DragHandler {
                id: reorder
                target: null
                acceptedButtons: Qt.LeftButton
                xAxis.enabled: false
                property real distance: 0
                property bool canceled: false
                onActiveTranslationChanged: if (active) { distance=activeTranslation.y;if(row.managedReorder)row.reorderMoved(distance); }
                onCanceled: { canceled = true; distance = 0;if(row.managedReorder)row.reorderEnded(true); }
                onActiveChanged: {
                    row.reordering = active;
                    if (active) { distance = 0; canceled = false;if(row.managedReorder)row.reorderStarted(); }
                    else if (row.managedReorder) row.reorderEnded(canceled);
                    else if (!canceled) {
                        const destination = Math.max(0, Math.min(row.queueLength - 1, row.index + Math.round(distance / row.height)));
                        if (destination !== row.index) row.moveRequested(row.index, destination);
                    }
                }
            }
        }
        }
    }
    // Same threshold, translation/fade, cancel return, duration and curve as SwipeNotification.
    DragHandler {
        id: swipe
        target: null
        acceptedButtons: Qt.LeftButton
        yAxis.enabled: false
        enabled: !row.dismissing && !row.reordering
        onActiveTranslationChanged: if (active) row.swipeOffset = activeTranslation.x
        onActiveChanged: {
            if (active) { swipeSettling.stop(); row.dismissing = false; }
            else row.finishSwipe();
        }
        onCanceled: { row.dismissing = false; swipeSettling.to = 0; swipeSettling.restart(); }
    }
    NumberAnimation {
        id: swipeSettling
        target: row
        property: "swipeOffset"
        duration: Motion.duration(Motion.durationShort4)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.easingStandard
        onFinished: if (row.dismissing) row.removeRequested(row.index)
    }
}
