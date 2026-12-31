import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../.."
import "../bar"
import "../lock" as Lock
import "../login" as Login
import "../../components" as UI

Rectangle {
    id:root
    property bool lockScreen:false
    property url wallpaper:""
    property date date:new Date()
    implicitHeight:width*10/16
    radius:Units.md.sys.shape.corner.extraLarge
    color:UI.Theme.surfaceContainerHigh
    layer.enabled:true
    layer.effect:MultiEffect {maskEnabled:true;maskSource:mask}
    Rectangle {id:mask;anchors.fill:parent;radius:root.radius;visible:false;layer.enabled:true;color:"white"}
    Image {anchors.fill:parent;source:root.wallpaper;sourceSize.width:800;fillMode:Image.PreserveAspectCrop;asynchronous:true}
    Rectangle {anchors.fill:parent;color:Colors.shadow;opacity:root.lockScreen ? 0.12 : 0.05}
    UI.TypeText {
        visible:!root.lockScreen
        anchors.left:parent.left;anchors.top:parent.top;anchors.margins:Units.dp(12)
        text:Qt.formatDateTime(root.date,"hh:mm   ddd d MMM")
        typescale:Typography.label.small;color:Colors.darkOnSurface
    }
    Column {
        id:lockFace
        visible:root.lockScreen;anchors.centerIn:parent;spacing:-Units.dp(8)
        Lock.LockClock {id:lockClock;anchors.horizontalCenter:parent.horizontalCenter;date:root.date;clockFont:Typography.display.small.font;onLight:lockTone.light}
        UI.TypeText {anchors.horizontalCenter:parent.horizontalCenter;text:Qt.formatDateTime(root.date,"ddd, d MMM");typescale:Typography.label.small;color:lockClock.ink}
    }
    Login.WallpaperTone {
        id:lockTone;objectName:"lockscreenClockTone"
        source:root.lockScreen ? root.wallpaper : ""
        sceneWidth:root.width;sceneHeight:root.height
        region:root.width>0 && root.height>0 ? Qt.rect(lockFace.x/root.width,lockFace.y/root.height,lockFace.width/root.width,lockFace.height/root.height) : Qt.rect(0.3,0.25,0.4,0.5)
    }
    Rectangle {visible:!root.lockScreen;anchors.left:parent.left;anchors.right:parent.right;anchors.bottom:parent.bottom;height:Units.dp(32);color:Colors.shelfSurface;opacity:ShelfStyle.opacity}
    Row {
        visible:!root.lockScreen;anchors.horizontalCenter:parent.horizontalCenter;anchors.bottom:parent.bottom;anchors.bottomMargin:Units.dp(6);spacing:Units.dp(12)
        Repeater {
            model:["terminal","folder","settings"]
            delegate:Rectangle {
                required property string modelData
                width:Units.dp(20);height:width;radius:width/2;color:WindowIconOverrides.defaultBackgroundColor
                UI.MaterialIcon {anchors.centerIn:parent;icon:parent.modelData;iconSize:Units.dp(14);color:WindowIconOverrides.svgIconColor}
            }
        }
    }
}
