pragma ComponentBehavior: Bound
import QtQuick
import "../.."
import "../../components" as UI

Flickable {
    id:root
    objectName:"playbackQueue"
    property var favouriteUrls:[]
    signal favouriteRequested(string url)
    property var queue:[]
    property int currentIndex:-1
    property color foreground:UI.Theme.onSurface
    property color activeFill:UI.Theme.primaryContainer
    property color activeText:UI.Theme.onPrimaryContainer
    property color paneColor:UI.Theme.surfaceContainerLow
    property var entries:[]
    property int nextToken:0
    property var dragRow:null
    property bool dragActive:false
    property int dragFrom:-1
    property int dragTo:-1
    property real pointerTop:0
    property real startTop:0
    property real startScroll:0
    property real lastDelta:0
    readonly property real rowHeight:Units.dp(72)
    readonly property real rowGap:Units.dp(2)
    readonly property real pitch:rowHeight+rowGap
    readonly property real inset:Units.dp(8)
    signal contextRequested(int index, var item, real x, real y)
    signal playRequested(int index)
    signal removeRequested(int index)
    signal moveRequested(int from,int to)
    clip:true
    contentWidth:width
    contentHeight:queueModel.count*pitch-rowGap+2*inset
    boundsBehavior:Flickable.StopAtBounds
    interactive:!dragActive
    onQueueChanged:syncQueue()
    onCurrentIndexChanged:Qt.callLater(revealCurrent)
    onHeightChanged:Qt.callLater(revealCurrent)
    onDraggingChanged:if(dragging)cancelAutoScroll()
    onFlickingChanged:if(flicking)cancelAutoScroll()
    onVisibleChanged: { if(!visible && dragActive)endDrag(true);if(visible)Qt.callLater(revealCurrent);else cancelAutoScroll(); }
    onEnabledChanged:if(!enabled && dragActive)endDrag(true)
    Component.onCompleted: { syncQueue();Qt.callLater(revealCurrent); }
    function cancelAutoScroll() { autoScroll.stop(); }
    function revealCurrent() {
        if(!visible || dragActive || dragging || flicking || currentIndex<0 || currentIndex>=queueModel.count || height<=0)return;
        const top=inset+currentIndex*pitch,bottom=top+rowHeight;
        const maximum=Math.max(0,contentHeight-height);
        let target=contentY;
        if(top<contentY+inset)target=top-inset;
        else if(bottom>contentY+height-inset)target=bottom-height+inset;
        target=Math.max(0,Math.min(maximum,target));
        autoScroll.stop();
        if(Motion.reducedMotion)contentY=target;
        else if(Math.abs(target-contentY)>0.5){cancelFlick();autoScroll.to=target;autoScroll.start();}
    }
    SpringAnimation {
        id:autoScroll;target:root;property:"contentY"
        spring:Motion.qtSpring(Motion.springFastSpatialStiffness)
        damping:Motion.springFastSpatialDamping
    }
    function syncQueue() {
        if(dragActive)endDrag(true);
        const available=entries.slice();
        const desired=queue.map(track=> {
            let found=available.findIndex(entry=>entry.track===track);
            if(found<0 && track.url)found=available.findIndex(entry=>entry.track.url===track.url);
            return found>=0 ? {token:available.splice(found,1)[0].token,track:track} : {token:String(++nextToken),track:track};
        });
        for(let i=queueModel.count-1;i>=0;i--)if(!desired.some(entry=>entry.token===queueModel.get(i).token))queueModel.remove(i);
        for(let i=0;i<desired.length;i++) {
            let existing=-1;
            for(let j=i;j<queueModel.count;j++)if(queueModel.get(j).token===desired[i].token){existing=j;break;}
            if(existing<0)queueModel.insert(i,{token:desired[i].token,song:desired[i].track});
            else { if(existing!==i)queueModel.move(existing,i,1);queueModel.setProperty(i,"song",desired[i].track); }
        }
        entries=desired;
        Qt.callLater(revealCurrent);
        if(dragActive && !desired.some(entry=>entry.token===dragRow?.token))endDrag(true);
    }
    function slot(index) {
        if(!dragActive)return index;
        if(index===dragFrom)return dragTo;
        if(dragFrom<dragTo && index>dragFrom && index<=dragTo)return index-1;
        if(dragTo<dragFrom && index>=dragTo && index<dragFrom)return index+1;
        return index;
    }
    function beginDrag(row) {
        cancelAutoScroll();cancelFlick();dragRow=row;dragFrom=row.index;dragTo=dragFrom;
        startTop=row.y;pointerTop=startTop;startScroll=contentY;lastDelta=0;dragActive=true;
    }
    function updateDrag(delta) {
        if(!dragActive)return;
        lastDelta=delta;pointerTop=startTop+delta+contentY-startScroll;
        dragTo=Math.max(0,Math.min(queueModel.count-1,Math.round((pointerTop-inset)/pitch)));
    }
    function endDrag(canceled) {
        if(!dragActive)return;
        const from=dragFrom,to=dragTo;
        if(!canceled && from!==to) {
            // Move the stable visual model first; the application then commits the queue.
            queueModel.move(from,to,1);
            const order=entries.slice();order.splice(to,0,order.splice(from,1)[0]);entries=order;
        }
        dragActive=false;
        if(!canceled && from!==to)moveRequested(from,to);
        dragRow=null;dragFrom=-1;dragTo=-1;
    }
    ListModel { id:queueModel;dynamicRoles:true }
    QtObject {
        id:expressiveList
        readonly property string style:"segmented"
        readonly property string selectionMode:"single-action"
        readonly property var items:Array.from(rows.children).filter(item=>item.isListItem===true).sort((a,b)=>root.slot(a.index)-root.slot(b.index))
        function activate(item) {}
    }
    Item {
        id:rows;width:root.width;height:root.contentHeight
        property var listOwner:expressiveList
        Rectangle {
            visible:root.dragActive
            x:root.inset;y:root.inset+root.dragTo*root.pitch
            width:Math.max(0,root.width-2*root.inset);height:root.rowHeight
            radius:Units.md.sys.shape.corner.medium
            color:root.activeFill;opacity:StateLayer.disabledContainer
            Behavior on y { enabled:!Motion.reducedMotion;SpringAnimation { spring:Motion.qtSpring(Motion.springFastSpatialStiffness);damping:Motion.springFastSpatialDamping } }
        }
        Repeater {
            model:queueModel
            delegate:QueueListItem {
                id:row
                required property var song
                required property string token
                favourite:root.favouriteUrls.includes(song.url)
                onFavouriteRequested:url=>root.favouriteRequested(url)
                modelData:song
                x:root.inset;y:root.inset+root.slot(index)*root.pitch
                width:Math.max(0,root.width-2*root.inset);height:root.rowHeight
                queueLength:queueModel.count
                current:index===root.currentIndex
                foreground:root.foreground;activeFill:root.activeFill;activeText:root.activeText
                backgroundColor:current || lifted?activeFill:root.paneColor
                managedReorder:true
                lifted:root.dragRow===row && root.dragActive
                dragOffset:lifted?root.pointerTop-y:0
                z:lifted || Math.abs(dragOffset)>0.1?10:0
                onReorderStarted:root.beginDrag(row)
                onReorderMoved:delta=>root.updateDrag(delta)
                onReorderEnded:canceled=>root.endDrag(canceled)
                onPlayRequested:index=>root.playRequested(index)
                onContextRequested:(index,item,x,y)=>root.contextRequested(index,item,x,y)
                onMoveRequested:(from,to)=>root.moveRequested(from,to)
                onRemoveRequested:index=>root.removeRequested(index)
                Behavior on y {
                    enabled:!Motion.reducedMotion && !row.lifted
                    SpringAnimation { spring:Motion.qtSpring(Motion.springDefaultSpatialStiffness);damping:Motion.springDefaultSpatialDamping }
                }
            }
        }
    }
    FrameAnimation {
        running:root.dragActive
        onTriggered: {
            const center=root.pointerTop+root.rowHeight/2-root.contentY;
            const band=Units.dp(48);
            const direction=center<band?-Math.min(1,(band-center)/band):center>root.height-band?Math.min(1,(center-root.height+band)/band):0;
            const next=Math.max(0,Math.min(Math.max(0,root.contentHeight-root.height),root.contentY+direction*Units.dp(360)*Math.min(frameTime,0.05)));
            if(next!==root.contentY){root.contentY=next;root.updateDrag(root.lastDelta);}
        }
    }
}
