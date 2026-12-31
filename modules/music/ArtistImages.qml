import QtQuick
import Quickshell
import Quickshell.Io
Scope {
    id:root
    property bool enabled:true
    property var artists:[]
    property var images:({})
    property string requested:""
    readonly property string desired:JSON.stringify(Array.from(new Set(artists)).filter(name=>!!name))
    onDesiredChanged:delay.restart()
    onEnabledChanged:if(enabled)delay.restart();else worker.running=false
    function refresh(){if(!enabled || worker.running || desired===requested)return;requested=desired;worker.command=["python3",Qt.resolvedUrl("artist_images.py").toString().replace("file://",""),desired];worker.running=true;}
    Timer {id:delay;interval:1000;onTriggered:root.refresh()}
    Process {
        id:worker
        stdout:SplitParser {onRead:line=>{try{const result=JSON.parse(line);const next=Object.assign({},root.images);next[result.artist]=result;root.images=next;}catch(e){console.warn("Artist portrait: invalid result");}}}
        onExited:if(root.enabled && root.desired!==root.requested)delay.restart()
    }
}
