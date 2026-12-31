pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../.."

WorkspaceStrip {
    id: root
    required property ShellScreen screen
    readonly property var monitor: Hyprland.monitorFor(screen)
    workspaces: Array.from(Hyprland.workspaces.values).sort((a,b)=>a.id-b.id).map(item=>{
        const special=item.name.startsWith("special:") || item.id<0;
        const active=special ? root.monitor?.lastIpcObject?.specialWorkspace?.id===item.id
            : root.monitor ? root.monitor.activeWorkspace===item : item.focused;
        return {id:item.id,name:item.name,label:item.id>0 ? String(item.id):item.name,
            scratchpad:special,current:!!active};
    })
    onActivated: id => {
        const workspace=Array.from(Hyprland.workspaces.values).find(item=>item.id===id);
        if(workspace)workspace.activate();
    }
    Connections {
        target:Hyprland
        function onRawEvent(event) {
            if(event.name==="activespecial" || event.name==="activespecialv2")Hyprland.refreshMonitors();
        }
    }
}
