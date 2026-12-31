pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import QtQuick.Effects
import ".."

Item {
    id: root
    property var model: []
    // multiBrowse, uncontained, uncontainedMultiAspect, hero, centerAlignedHero, fullScreen
    property string layout: "multiBrowse"
    property real itemHeight: Units.dp(200)
    property real maximumItemWidth: Units.dp(240)
    property real spacing: Units.dp(layout === "fullScreen" ? 16 : 8)
    property real horizontalPadding: Units.dp(layout === "fullScreen" ? 0 : 16)
    property real verticalPadding: Units.dp(layout === "fullScreen" ? 0 : 8)
    property real cornerRadius: Units.dp(layout === "fullScreen" ? 0 : 28)
    property Component delegate: null // required modelData and index properties
    property string accessibleName: "Carousel"
    readonly property int count: model ? (model.count !== undefined ? model.count : model.length || 0) : 0
    readonly property bool uncontained: layout === "uncontained" || layout === "uncontainedMultiAspect"
    readonly property real availableWidth: Math.max(1, width - horizontalPadding * 2)
    readonly property real smallWidth: Math.max(Units.dp(40), Math.min(Units.dp(56), availableWidth * 0.14))
    readonly property int largeCount: layout !== "multiBrowse" ? 1 : Math.max(1, Math.ceil((availableWidth - smallWidth * 1.5 - spacing) / (Math.max(1, maximumItemWidth) + spacing) - 0.5))
    readonly property real largeWidth: layout === "fullScreen" ? width : layout === "hero" ? Math.max(1, availableWidth - smallWidth - spacing) : layout === "centerAlignedHero" ? Math.max(1, availableWidth - 2 * (smallWidth + spacing)) : Math.max(1,(availableWidth - smallWidth * 1.5 - spacing * (largeCount + 1)) / (largeCount + 0.5))
    readonly property real scrollUnit: Math.max(1, layout === "fullScreen" ? width + spacing : largeWidth + spacing)
    readonly property real position: uncontained ? nearestIndex(flick.contentX) : flick.contentX / scrollUnit
    readonly property int currentIndex: Math.max(0, Math.min(count - 1, Math.round(position)))
    readonly property bool atBeginning: flick.contentX <= 0.5
    readonly property bool atEnd: flick.contentX >= flick.contentWidth-flick.width-0.5
    readonly property bool moving: flick.moving || snap.running
    property int revision: 0
    signal activated(int index, var item)
    implicitWidth: Units.dp(360)
    implicitHeight: itemHeight + verticalPadding * 2
    activeFocusOnTab: true
    clip: true
    Accessible.role: Accessible.Pane
    Accessible.name: accessibleName
    Accessible.description: count ? "Item " + (currentIndex + 1) + " of " + count : "Empty carousel"
    function itemAt(index) { const changed = revision; return model && index >= 0 && index < count ? (model.get ? model.get(index) : model[index]) : null; }
    function widthAt(index) {
        const item = itemAt(index);
        return layout === "uncontainedMultiAspect" ? Math.max(1, (height - verticalPadding * 2) * Math.max(0.1, Number(item?.aspectRatio || 1))) : Math.max(1,maximumItemWidth);
    }
    function startAt(index) { let x = horizontalPadding; for (let i = 0; i < index; ++i) x += widthAt(i) + spacing; return x; }
    function nearestIndex(offset) {
        let result = 0, distance = Infinity;
        for (let i = 0; i < count; ++i) { const delta = Math.abs(startAt(i) - horizontalPadding - offset); if (delta < distance) { distance = delta; result = i; } }
        return result;
    }
    readonly property var keylines: {
        const lines = [];
        const s = smallWidth, l = largeWidth, m = (l+s)/2, gap = spacing, w = availableWidth;
        if (layout === "centerAlignedHero") return [{r:-2,x:-s/2-gap,w:s},{r:-1,x:s/2,w:s},{r:0,x:w/2,w:l},{r:1,x:w-s/2,w:s},{r:2,x:w+s/2+gap,w:s}];
        lines.push({r:-1,x:-s/2-gap,w:s});
        for (let i = 0; i < largeCount; ++i) lines.push({r:i,x:i*(l+gap)+l/2,w:l});
        if (layout === "multiBrowse") {
            lines.push({r:largeCount,x:largeCount*(l+gap)+m/2,w:m});
            lines.push({r:largeCount+1,x:w-s/2,w:s});
            lines.push({r:largeCount+2,x:w+gap+s/2,w:s});
        } else { lines.push({r:1,x:w-s/2,w:s}); lines.push({r:2,x:w+gap+s/2,w:s}); }
        return lines;
    }
    function interpolate(r) {
        const lines = keylines;
        const a = lines[0], b = lines[lines.length-1];
        if (r < a.r) return {x:a.x+(r-a.r)*(smallWidth+spacing),w:smallWidth};
        if (r >= b.r) return {x:b.x+(r-b.r)*(smallWidth+spacing),w:smallWidth};
        for (let i = 0; i < lines.length-1; ++i) {
            const left=lines[i], right=lines[i+1];
            if (r >= left.r && r < right.r) { const t=(r-left.r)/(right.r-left.r); return {x:left.x+(right.x-left.x)*t,w:left.w+(right.w-left.w)*t}; }
        }
        return a;
    }
    function geometry(index) {
        if (uncontained) return {x:startAt(index)-flick.contentX,w:widthAt(index)};
        if (layout === "fullScreen") return {x:(index-position)*(width+spacing),w:width};
        const relative = index-position;
        const start=interpolate(relative);
        if (layout === "centerAlignedHero") return {x:horizontalPadding+start.x-start.w/2,w:start.w};
        // Mirror the keylines into the trailing edge as the final items become focal.
        const end=interpolate(-relative);
        const tail=Math.max(0, Math.min(1, (position-Math.max(0,count-largeCount-2))/Math.max(1,Math.min(count-1,largeCount+1))));
        const w=start.w+(end.w-start.w)*tail;
        const center=start.x+(availableWidth-end.x-start.x)*tail;
        return {x:horizontalPadding+center-w/2,w:w};
    }
    function goTo(index, animated = true) {
        if (!count) { snap.stop(); flick.contentX=0; return; }
        const target=Math.max(0,Math.min(count-1,index));
        const offset=uncontained ? Math.max(0,Math.min(flick.contentWidth-flick.width,startAt(target)-horizontalPadding)) : target*scrollUnit;
        snap.stop();
        if (animated) { snap.to=offset; snap.start(); } else flick.contentX=offset;
    }
    function next() { goTo(currentIndex+1); }
    function previous() { goTo(currentIndex-1); }
    onLayoutChanged: Qt.callLater(() => goTo(0,false))
    onCountChanged: Qt.callLater(() => goTo(Math.min(currentIndex,count-1),false))
    onWidthChanged: { snap.stop(); flick.returnToBounds(); }
    Keys.onRightPressed: if (mirrored) previous(); else next()
    Keys.onLeftPressed: if (mirrored) next(); else previous()
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Home) { goTo(0); event.accepted=true; }
        else if (event.key === Qt.Key_End) { goTo(count-1); event.accepted=true; }
    }
    property bool mirrored: Qt.application.layoutDirection === Qt.RightToLeft
    Keys.onReturnPressed: if (count) activated(currentIndex,itemAt(currentIndex))
    NumberAnimation { id: snap; target: flick; property: "contentX"; duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate }
    Connections { target: root.model && root.model.get ? root.model : null; ignoreUnknownSignals: true; function onDataChanged() { root.revision++; } }
    Flickable {
        id: flick
        objectName: "carouselFlickable"
        anchors.fill: parent
        contentWidth: root.count ? root.uncontained ? Math.max(width,root.startAt(root.count-1)+root.widthAt(root.count-1)) : width+(root.count-1)*root.scrollUnit : width
        contentHeight: height
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        interactive: root.enabled && root.count > 1
        onDragStarted: { snap.stop(); root.forceActiveFocus(); }
        onMovementEnded: if (!root.uncontained) root.goTo(Math.round(root.position))
        WheelHandler {
            onWheel: event => {
                const delta = event.angleDelta.x || ((event.modifiers & Qt.ShiftModifier) ? event.angleDelta.y : 0);
                if (!delta) { event.accepted=false; return; }
                if (delta < 0) root.next(); else root.previous();
                event.accepted=true;
            }
        }
        Item {
            id: viewport
            readonly property real inset: root.uncontained || root.layout === "fullScreen" ? 0 : root.horizontalPadding
            x: flick.contentX + inset
            width: Math.max(0,root.width-inset*2); height: root.height
            clip: true
        Repeater {
            model: root.count
            delegate: Item {
                id: tile
                required property int index
                readonly property var modelData: root.itemAt(index)
                readonly property var geometry: root.geometry(index)
                x: (root.mirrored ? root.width - geometry.x - geometry.w : geometry.x) - viewport.inset
                y: root.verticalPadding
                width: Math.max(0,geometry.w)
                height: Math.max(0,root.height-root.verticalPadding*2)
                visible: geometry.x+width > -root.maximumItemWidth && geometry.x < root.width+root.maximumItemWidth
                opacity: root.enabled && modelData?.enabled !== false ? 1 : StateLayer.disabledContent
                layer.enabled: true
                layer.effect: MultiEffect { maskEnabled: true; maskSource: mask }
                Rectangle { id: mask; anchors.fill: parent; radius: root.cornerRadius; visible: false; layer.enabled: true; color: "white" }
                Rectangle {
                    anchors.fill: parent
                    color: tile.modelData?.containerColor || Theme.surfaceContainer
                    Image {
                        anchors.centerIn: parent
                        // Preserve the media scale as the mask narrows.
                        width: root.uncontained ? tile.width : Math.max(tile.width,root.largeWidth); height: parent.height
                        source: tile.visible ? tile.modelData?.source || "" : ""
                        fillMode: Image.PreserveAspectCrop; asynchronous: true
                    }
                    MaterialIcon {
                        anchors.centerIn: parent
                        visible: !root.delegate && !tile.modelData?.source
                        icon: tile.modelData?.icon || "landscape"
                        iconSize: Math.min(Units.dp(64),tile.height*0.36)
                        anchors.verticalCenterOffset: tile.height < Units.dp(144) ? -tile.height*0.14 : 0
                        color: tile.modelData?.contentColor || Theme.onSurfaceVariant
                    }
                    Column {
                        visible: !root.delegate && tile.width >= Units.dp(96)
                        x: Units.dp(16); width: Math.max(0,parent.width-Units.dp(32)); anchors.bottom: parent.bottom; anchors.bottomMargin: Units.dp(16)
                        spacing: Spacing.space50
                        TypeText { width: parent.width; text: tile.modelData?.title || ""; typescale: Typography.title.medium; color: tile.modelData?.contentColor || Theme.onSurface; elide: Text.ElideRight }
                        TypeText { width: parent.width; visible: !!tile.modelData?.subtitle && tile.height >= Units.dp(144); text: tile.modelData?.subtitle || ""; typescale: Typography.body.small; color: tile.modelData?.contentColor || Theme.onSurfaceVariant; elide: Text.ElideRight }
                    }
                }
                Item {
                    id: customHost
                    anchors.fill: parent
                    property var child: null
                    function rebuild() {
                        if (child) child.destroy();
                        child = root.delegate ? root.delegate.createObject(customHost,{modelData:Qt.binding(() => tile.modelData),index:tile.index,width:Qt.binding(() => customHost.width),height:Qt.binding(() => customHost.height)}) : null;
                    }
                    Component.onCompleted: rebuild()
                    Connections { target: root; function onDelegateChanged() { customHost.rebuild(); } }
                }
                Controls.AbstractButton {
                    id: interaction
                    anchors.fill: parent
                    enabled: root.enabled && tile.modelData?.enabled !== false
                    Accessible.name: tile.modelData?.title || "Item " + (tile.index+1)
                    onClicked: { root.forceActiveFocus(); root.goTo(tile.index); root.activated(tile.index,tile.modelData); }
                    background: Rectangle {
                        color: Theme.onSurface; opacity: interaction.down ? StateLayer.pressed : interaction.hovered ? StateLayer.hovered : 0
                    }
                    hoverEnabled: true
                }
                Rectangle { anchors.fill: parent; color: "transparent"; radius: root.cornerRadius; border.width: root.activeFocus && root.currentIndex === tile.index ? Units.dp(3) : 0; border.color: Theme.secondary }
            }
        }
        }
    }
}
