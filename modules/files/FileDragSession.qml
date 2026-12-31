import QtQuick
import QtQuick.Controls
import "../.."
import "../../components" as UI
import "../bar" as Bar

// The session belongs to the window, not a folder delegate. Passive pointer
// tracking keeps the drag alive when hovering a tab replaces the source model.
Item {
    id:root
    property var uris:[]
    property string uri:""
    property string bookmarkPath:""
    property string label:""
    property var sourceObject:null
    property point origin:Qt.point(0,0)
    property real previewWidth:Units.dp(160)
    property bool active:false
    property bool settling:false
    property bool nativeDrag:false
    property int modifiers:Qt.NoModifier
    readonly property bool lifted:active
    readonly property bool pointerActive:pointer.active
    function begin(source) {
        cleanup.stop();settling=false;
        sourceObject=source;uris=source.payloadUrls.slice();uri=source.uri;bookmarkPath=source.bookmarkPath;label=uris.length>1 ? uris.length+" items" : source.label;
        origin=source.mapToItem(root,0,0);previewWidth=Math.min(source.width,Units.dp(240));
        ghost.x=pointer.point.position.x-ghost.width/2;ghost.y=pointer.point.position.y-ghost.height/2;
        modifiers=pointer.point.modifiers;active=true;
    }
    function release() {
        if(!active || nativeDrag)return;
        const target=ghost.Drag.target;
        const action=ghost.Drag.drop();finish(action,target);
    }
    function cancelDrag() {ghost.Drag.cancel();finish(Qt.IgnoreAction,null);}
    function finish(action,target) {
        active=false;nativeDrag=false;settling=true;
        const destination=action!==Qt.IgnoreAction && target ? target.mapToItem(root,(target.width-ghost.width)/2,(target.height-ghost.height)/2) : origin;
        ghost.x=destination.x;ghost.y=destination.y;cleanup.restart();
    }
    PointHandler {
        id:pointer
        acceptedButtons:Qt.LeftButton
        target:null
        onPointChanged: {
            if(!root.active || root.nativeDrag || !active || !(point.pressedButtons & Qt.LeftButton))return;
            root.modifiers=point.modifiers;
            ghost.x=point.position.x-ghost.width/2;ghost.y=point.position.y-ghost.height/2;
            if(!root.bookmarkPath && (point.position.x<0 || point.position.y<0 || point.position.x>root.width || point.position.y>root.height)) {
                root.nativeDrag=true;ghost.Drag.startDrag(Qt.CopyAction | Qt.MoveAction);
            }
        }
        onActiveChanged:if(!active && root.active)Qt.callLater(root.release)
        onCanceled:if(root.active)root.cancelDrag()
    }
    Timer {id:cleanup;interval:Motion.duration(Motion.durationLong4);onTriggered:{root.settling=false;root.sourceObject=null;}}
    Rectangle {
        id: ghost
        objectName:"fileDragPreview-"+(root.bookmarkPath || root.uri)
        parent:root
        width:root.previewWidth;height:Units.dp(48)
        radius:Units.dp(12);color:UI.Theme.surfaceContainerHigh
        visible:root.lifted || root.settling
        z:1000
        opacity:root.lifted ? 1 : 0
        scale:root.lifted ? 1.04 : 1
        Bar.SurfaceElevation {anchors.fill:parent;radius:ghost.radius;level:root.lifted ? 3 : 0;z:-1}
        Row {
            anchors.centerIn:parent;spacing:Units.dp(12)
            UI.MaterialIcon {icon:root.bookmarkPath ? "folder" : "draft";iconSize:Units.dp(24);color:UI.Theme.onSurface}
            Label {text:root.label;width:Math.min(implicitWidth,ghost.width-Units.dp(60));elide:Text.ElideRight;font:Typography.label.large.font;color:UI.Theme.onSurface}
        }
        Behavior on scale {enabled:!Motion.reducedMotion;SpringAnimation {spring:Motion.qtSpring(Motion.springFastSpatialStiffness);damping:Motion.springFastSpatialDamping}}
        Behavior on x {enabled:root.settling && !Motion.reducedMotion;SpringAnimation {spring:Motion.qtSpring(Motion.springDefaultSpatialStiffness);damping:Motion.springDefaultSpatialDamping}}
        Behavior on y {enabled:root.settling && !Motion.reducedMotion;SpringAnimation {spring:Motion.qtSpring(Motion.springDefaultSpatialStiffness);damping:Motion.springDefaultSpatialDamping}}
        Behavior on opacity {NumberAnimation {duration:Motion.duration(Motion.durationShort3);easing.type:Easing.BezierSpline;easing.bezierCurve:Motion.easingFastEffects}}
        Drag.active: root.active
        Drag.dragType: Drag.Internal
        Drag.source:root
        Drag.keys:root.bookmarkPath ? ["application/x-alvarium-place"] : ["text/uri-list"]
        Drag.hotSpot:Qt.point(width/2,height/2)
        Drag.supportedActions:root.bookmarkPath ? Qt.LinkAction : Qt.CopyAction | Qt.MoveAction
        Drag.proposedAction:root.bookmarkPath ? Qt.LinkAction : root.modifiers & Qt.ControlModifier ? Qt.CopyAction : Qt.MoveAction
        Drag.mimeData:root.bookmarkPath ? {"application/x-alvarium-place":root.bookmarkPath} : {"text/uri-list":root.uris.join("\r\n")+"\r\n"}
        Drag.onDragFinished: action => root.finish(action,null)
    }
}
