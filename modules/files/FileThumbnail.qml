import QtQuick
import QtQuick.Effects
import "../.."
import "../../components" as UI
Rectangle {
    id:root
    objectName:"fileThumbnail-"+fileUrl
    required property var manager
    property url fileUrl:""
    property string stamp:""
    property bool directory:false
    property bool active:true
    property int iconSize:Units.dp(24)
    readonly property string requestKey:fileUrl.toString()+"|"+stamp
    readonly property bool ready:preview.status===Image.Ready
    function request(){if(active && !directory && manager && fileUrl.toString().length)manager.request(fileUrl,requestKey);}
    onRequestKeyChanged:request()
    onActiveChanged:request()
    Component.onCompleted:request()
    radius:Units.md.sys.shape.corner.medium
    color:ready ? "transparent" : UI.Theme.primaryContainer
    UI.MaterialIcon {
        anchors.centerIn:parent
        visible:!root.ready
        icon:root.directory ? "folder" : "draft"
        color:UI.Theme.onPrimaryContainer
        iconSize:root.iconSize
    }
    Image {
        id:preview
        anchors.fill:parent
        source:root.manager?.results[root.requestKey] ?? ""
        sourceSize:Qt.size(256,256)
        asynchronous:true
        cache:false
        fillMode:Image.PreserveAspectFit
        visible:status===Image.Ready
        layer.enabled:visible
        layer.effect:MultiEffect {maskEnabled:true;maskSource:mask;maskThresholdMin:0;maskThresholdMax:1}
    }
    Rectangle {id:mask;anchors.fill:parent;radius:root.radius;color:"white";visible:false;layer.enabled:true}
}
