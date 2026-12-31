import QtQuick
import "../bar"
import "../.."

Item {
    id: root
    property string screenName: ""
    property bool preview: false
    property var hosted: null
    function attachBar() {
        if (preview) return;
        const entry = TopBarRegistry.bars[screenName];
        if (!entry || entry === hosted) return;
        releaseBar();
        hosted = entry;
        entry.item.interactive = false;
        entry.item.forceTransparent = true;
        entry.item.parent = root;
    }
    function releaseBar() {
        if (hosted?.item && hosted.home) {
            hosted.item.parent = hosted.home;
            hosted.item.interactive = true;
            hosted.item.forceTransparent = false;
        }
        hosted = null;
    }
    Component.onCompleted: attachBar()
    Component.onDestruction: releaseBar()
    onScreenNameChanged: attachBar()
    Connections {
        target: TopBarRegistry
        function onBarsChanged() { root.attachBar(); }
    }
    Loader {
        anchors.fill: parent
        active: root.preview
        sourceComponent: TopBarContent { interactive: false; forceTransparent: true }
    }
}
