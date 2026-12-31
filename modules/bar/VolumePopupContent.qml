import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../.."
import "../../components" as UI

FocusScope {
    id:root
    property var audio:null
    readonly property alias volumeSlider:slider
    readonly property alias muteButton:mute
    readonly property int contentPadding:Units.dp(8)
    readonly property int contentSpacing:Units.dp(8)
    readonly property int sliderLength:Units.dp(260)
    implicitWidth:slider.implicitWidth+contentPadding*2
    implicitHeight:content.implicitHeight+contentPadding*2
    function syncVolume() {if(!slider.pressed)slider.value=Math.min(100,(audio?.volume ?? 0)*100);}
    onAudioChanged:Qt.callLater(syncVolume)
    Component.onCompleted:syncVolume()
    Connections {
        target:root.audio
        function onVolumeChanged(){root.syncVolume();}
    }
    signal interaction()
    signal settingsRequested()
    signal dismissRequested()
    Keys.onEscapePressed:dismissRequested()
    Keys.onUpPressed:if(slider.enabled){slider.increase();slider.moved();}
    Keys.onDownPressed:if(slider.enabled){slider.decrease();slider.moved();}
    Rectangle {
        anchors.fill:parent
        radius:width/2
        color:UI.Theme.surfaceContainerHigh
        SurfaceElevation {anchors.fill:parent;z:-1;radius:parent.radius;level:ElevationStyle.floatingSurfaceLevel}
    }
    ColumnLayout {
        id:content
        anchors.fill:parent;anchors.margins:root.contentPadding;spacing:root.contentSpacing
        UI.IconButton {
            id:mute
            objectName:"volumePopupMute"
            Layout.alignment:Qt.AlignHCenter
            size:UI.IconButton.Small
            variant:"tonal"
            symbol:root.audio?.muted ? "volume_off" : "volume_up"
            accessibleName:root.audio?.muted ? "Unmute" : "Mute"
            checkable:true;checked:root.audio?.muted ?? false
            enabled:root.audio!==null
            onToggled:{if(root.audio)root.audio.muted=checked;root.interaction();}
        }
        UI.Sliders {
            id:slider
            objectName:"volumePopupSlider"
            Layout.alignment:Qt.AlignHCenter
            Layout.preferredWidth:implicitWidth
            Layout.preferredHeight:root.sliderLength
            size:UI.Sliders.Medium
            orientation:Qt.Vertical
            insetIcon:"music_note"
            stopper:"end"
            animateExternalChanges:true
            wheelEnabled:true
            from:0;to:100;stepSize:1
            enabled:root.audio!==null
            Accessible.name:"Volume"
            onPressedChanged:if(!pressed)root.syncVolume()
            onMoved:{
                if(!root.audio)return;
                root.audio.volume=value/100;
                if(value>0)root.audio.muted=false;
                root.interaction();
            }
        }
        UI.TypeText {
            objectName:"volumePopupPercentage"
            Layout.alignment:Qt.AlignHCenter
            text:Math.round((root.audio?.volume ?? 0)*100)+"%"
            typescale:Typography.label.medium
            color:UI.Theme.onSurfaceVariant
        }
        UI.IconButton {
            objectName:"volumePopupSettings"
            Layout.alignment:Qt.AlignHCenter
            size:UI.IconButton.Small
            variant:"standard"
            symbol:"tune"
            accessibleName:"Sound settings"
            onClicked:root.settingsRequested()
        }
    }
}
