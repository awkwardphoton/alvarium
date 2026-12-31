import QtQuick

MouseArea {
    id:root
    objectName:"fileDrag-"+(bookmarkPath || uri)
    required property var session
    property var payloadUrls:uri ? [uri] : []
    property string uri:""
    property string bookmarkPath:""
    property string label:""
    readonly property bool lifted:session.active && session.sourceObject===root
    signal preparingDrag()
    signal clickedEntry(var event)
    signal doubleClickedEntry(var event)
    hoverEnabled:true
    acceptedButtons:Qt.LeftButton | Qt.RightButton
    preventStealing:true
    drag.target:pressedButtons & Qt.LeftButton ? threshold : null
    drag.onActiveChanged:if(drag.active){preparingDrag();session.begin(root)}
    Item {id:threshold;width:1;height:1;visible:false}
    onPressed:event=>{threshold.x=event.x;threshold.y=event.y;}
    onClicked:event=>clickedEntry(event)
    onDoubleClicked:event=>doubleClickedEntry(event)
}
