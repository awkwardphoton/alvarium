pragma Singleton
import QtQuick
import Quickshell

Scope {
    id: root
    property var panels: []
    signal closeRequested()
    function show(panel, dim = true) {
        if (!panels.some(entry => entry.panel === panel))
            panels = panels.concat([{panel: panel, screenName: panel.screen?.name ?? "", dim: dim}]);
    }
    function hide(panel) { panels = panels.filter(entry => entry.panel !== panel); }
}
