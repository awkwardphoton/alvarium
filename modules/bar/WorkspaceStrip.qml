pragma ComponentBehavior: Bound
import QtQuick
import "../.."
import "../../components" as UI

// Primitive snapshots keep retiring workspaces alive after Hyprland deletes them.
// Workspaces render as one connected M3 button group: round outer ends, small inner corners.
Item {
    id: root
    property var workspaces: [] // [{id, name, label, scratchpad, current}]
    property real spacing: group.spacing
    readonly property real innerCorner: group.squareRadius
    // Ids of the outermost workspaces still present; retiring ones hand their round end to a neighbour.
    property int firstId: 0
    property int lastId: 0
    readonly property int retainedCount: entries.count
    readonly property real totalPresence: {
        let total=0;
        for (const child of row.children) if(child.presence !== undefined)total+=child.amount;
        return total;
    }
    implicitWidth: Math.max(0,row.implicitWidth-spacing*Math.min(1,totalPresence))
    implicitHeight: Units.pinnedAppSize
    signal activated(int workspaceId)
    function indexOf(id) {
        for(let i=0;i<entries.count;i++)if(entries.get(i).workspaceId===id)return i;
        return -1;
    }
    function removeRetired(id) {
        const index=indexOf(id);
        if(index>=0 && !entries.get(index).present)entries.remove(index);
        updateEnds();
    }
    function updateEnds() {
        let first=0,last=0,found=false;
        for(let i=0;i<entries.count;i++) {
            const entry=entries.get(i);
            if(!entry.present)continue;
            if(!found){first=entry.workspaceId;found=true;}
            last=entry.workspaceId;
        }
        firstId=first;lastId=last;
    }
    function sync() {
        for(let i=0;i<entries.count;i++) {
            const previous=entries.get(i);
            const next=workspaces.find(item=>item.id===previous.workspaceId);
            if(!next) {entries.setProperty(i,"present",false);entries.setProperty(i,"current",false);}
            else entries.set(i,record(next));
        }
        for(const next of workspaces)if(indexOf(next.id)<0) {
            let index=0;
            while(index<entries.count && entries.get(index).workspaceId<next.id)index++;
            entries.insert(index,record(next));
        }
        updateEnds();
    }
    function record(item) {
        return {workspaceId:item.id,name:item.name,label:item.label,
            scratchpad:!!item.scratchpad,current:!!item.current,present:true};
    }
    onWorkspacesChanged: sync()
    Component.onCompleted: sync()
    ListModel {id:entries}
    // Metrics only: the strip keeps its own animated slots but shares the group's geometry.
    UI.ButtonGroup {id:group;visible:false;size:UI.ButtonGroup.Small;arrangement:UI.ButtonGroup.Connected}
    Row {
        id:row
        spacing:0
        Repeater {
            model:entries
            delegate:Item {
                id:slot
                required property int workspaceId
                required property string name
                required property string label
                required property bool scratchpad
                required property bool current
                required property bool present
                objectName:"workspaceSlot"+workspaceId
                property real presence:0
                property real fade:0
                property bool ready:false
                readonly property real amount:Math.max(0,Math.min(1,presence))
                width:amount*(indicator.implicitWidth+root.spacing)
                height:Units.pinnedAppSize
                opacity:Math.max(0,Math.min(1,fade))
                enabled:present
                function updatePresence() {
                    if(!ready)return;
                    presence=present ? 1:0;fade=present ? 1:0;
                    if(!present && (Motion.reducedMotion || Math.abs(presence)<0.001))Qt.callLater(()=>root.removeRetired(workspaceId));
                }
                Component.onCompleted:{ready=true;updatePresence();}
                onPresentChanged:updatePresence()
                onPresenceChanged: if(ready && !present && Math.abs(presence)<0.001)
                    Qt.callLater(()=>root.removeRetired(workspaceId))
                Behavior on presence {
                    enabled:!Motion.reducedMotion
                    SpringAnimation {
                        spring:Motion.qtSpring(Motion.springFastSpatialStiffness)
                        damping:Motion.springFastSpatialDamping
                        epsilon:0.001
                    }
                }
                Behavior on fade {
                    NumberAnimation {
                        duration:Motion.duration(Motion.durationShort3)
                        easing.type:Easing.BezierSpline
                        easing.bezierCurve:slot.present ? Motion.easingEmphasizedDecelerate : Motion.easingEmphasizedAccelerate
                    }
                }
                WorkspaceIndicator {
                    id:indicator
                    objectName:"workspaceIndicator"+slot.workspaceId
                    x:(slot.amount*implicitWidth-width)/2
                    width:implicitWidth;height:implicitHeight
                    current:slot.current
                    scratchpad:slot.scratchpad
                    label:slot.label
                    leftCorner:slot.workspaceId===root.firstId ? height/2 : root.innerCorner
                    rightCorner:slot.workspaceId===root.lastId ? height/2 : root.innerCorner
                    accessibleName:`Workspace ${slot.name}${current ? ", active" : ""}`
                    onActivated:root.activated(slot.workspaceId)
                }
            }
        }
    }
}
