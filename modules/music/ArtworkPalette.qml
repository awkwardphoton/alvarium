import QtQuick
import Quickshell.Io
import "../.."
import "../../ColorRoles.js" as Roles

QtObject {
    id:root
    property string artwork:""
    property var palette:({})
    readonly property var scheme:palette.schemes?.[ColorSettings.mode] || ({})
    property string requested:""
    readonly property string key:artwork+":"+ColorSettings.variant+":"+ColorSettings.contrast
    onKeyChanged: { if(!artwork)palette=({});debounce.restart(); }
    property Timer debounce:Timer {
        interval:Motion.durationShort3
        onTriggered: {
            if(generator.running || !root.artwork) return;
            root.requested=root.key;
            generator.command=[decodeURIComponent(Qt.resolvedUrl("../../scripts/dynamic-colors").toString().replace(/^file:\/\//,"")),"--artwork",root.artwork,"--variant",ColorSettings.variant,"--contrast",String(ColorSettings.contrast)];
            generator.running=true;
        }
    }
    property Process generator:Process {
        id:generator
        stdout:StdioCollector { onStreamFinished: { if(root.requested===root.key) { try { root.palette=Roles.validatePalette(JSON.parse(text)); } catch(_) { root.palette=({}); } } } }
        onExited:code=> { if(root.requested!==root.key) debounce.restart();else if(code!==0) root.palette=({}); }
    }
}
