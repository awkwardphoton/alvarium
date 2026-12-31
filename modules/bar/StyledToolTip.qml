import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import "../.."

Item {
    id: root
    visible: false
    property string text: ""
    property string artwork: ""
    property Component customContent: null
    property real customContentWidth: Units.dp(240)
    property real cornerRadius: Units.md.sys.shape.corner.extraSmall
    property color backgroundColor: ToolTipStyle.backgroundColor
    readonly property bool hasArtwork: cover.hasArtwork
    property bool topBar: false
    property bool hasVisualBoundary: true
    property real offsetX: topBar ? ToolTipStyle.topBarOffsetX : ToolTipStyle.shelfOffsetX
    property real offsetY: hasVisualBoundary ? ToolTipStyle.boundedGap : ToolTipStyle.unboundedGap
    property bool ready: false
    property real elevation: customContent!==null ? ElevationStyle.floatingSurfaceLevel : 0
    readonly property int shadowPadding: elevation>0 ? ElevationStyle.panelPadding : Units.dp(4)
    readonly property int slideDistance: Units.dp(8)
    property bool lingering: false
    readonly property bool requested: ((visible && ready) || lingering) && (text.length > 0 || customContent !== null)
    property bool popupShown: false
    readonly property bool useQuickshellPopup:root.parent?.QsWindow.window !== null && root.parent?.QsWindow.window !== undefined
    readonly property var popupHost:useQuickshellPopup ? popup : applicationPopup
    readonly property bool popupVisible:useQuickshellPopup ? popup.visible : applicationPopup.visible
    onRequestedChanged: {
        if (requested) {
            dismissMotion.stop();
            if (!popupShown) { slide.y = -slideDistance; surface.opacity = 0; }
            popupShown = true;
            revealMotion.restart();
        } else if (popupShown) {
            revealMotion.stop();
            dismissMotion.restart();
        }
    }
    onVisibleChanged: {
        if (visible) {
            hideDelay.stop();
            ToolTipStyle.hoveredTooltip = root;
            lingering = false;
        } else {
            if (ToolTipStyle.hoveredTooltip === root) ToolTipStyle.hoveredTooltip = null;
            lingering = popupShown && ToolTipStyle.hoveredTooltip === null;
            if (lingering) hideDelay.restart();
        }
        ready = false;
    }
    Component.onDestruction: if (ToolTipStyle.hoveredTooltip === root) ToolTipStyle.hoveredTooltip = null
    Connections {
        target: ToolTipStyle
        function onHoveredTooltipChanged() {
            if (ToolTipStyle.hoveredTooltip && ToolTipStyle.hoveredTooltip !== root) {
                hideDelay.stop();
                lingering = false;
                ready = false;
            }
        }
    }
    Timer {
        id: hideDelay
        interval: ToolTipStyle.dismissDelay
        onTriggered: root.lingering = false
    }

    Timer {
        interval: ToolTipStyle.delay
        running: root.visible
        onTriggered: root.ready = true
    }

    Controls.ToolTip {
        id:applicationPopup
        delay:0;timeout:-1
        text:root.text
        parent:root.parent
        popupType:Controls.Popup.Window
        visible:root.popupShown && !root.useQuickshellPopup
        focus:false;modal:false
        closePolicy:Controls.Popup.NoAutoClose
        padding:0
        width:popup.implicitWidth;height:popup.implicitHeight
        x:(root.parent ? root.parent.width/2 : 0)-width/2+root.offsetX
        y:root.topBar ? (root.parent ? root.parent.height : 0)+root.offsetY-root.shadowPadding-root.slideDistance
            : -height-root.offsetY+root.shadowPadding+root.slideDistance
        background:Item {}
        contentItem:Item {}
    }
    PopupWindow {
        id: popup
        visible: root.popupShown && root.useQuickshellPopup
        grabFocus: false
        color: "transparent"
        implicitWidth: (root.customContent ? root.customContentWidth : root.hasArtwork ? Units.dp(160) + ToolTipStyle.padding * 2 : label.implicitWidth + ToolTipStyle.padding * 2) + root.shadowPadding * 2
        implicitHeight: (root.customContent ? contentLoader.implicitHeight : root.hasArtwork ? Units.dp(160) + label.implicitHeight + ToolTipStyle.padding * 3 : ToolTipStyle.height) + (root.shadowPadding + root.slideDistance) * 2
        anchor.item: root.parent
        anchor.rect.x: (root.parent ? root.parent.width / 2 : 0) - implicitWidth / 2 + root.offsetX
        anchor.rect.y: root.topBar
            ? (root.parent ? root.parent.height : 0) + root.offsetY - root.shadowPadding - root.slideDistance
            : -implicitHeight - root.offsetY + root.shadowPadding + root.slideDistance
        anchor.rect.width: 1
        anchor.rect.height: 1
        anchor.edges: Edges.Top | Edges.Left
        anchor.gravity: Edges.Bottom | Edges.Right
        anchor.adjustment: PopupAdjustment.SlideX | PopupAdjustment.SlideY
        onWidthChanged: anchor.updateAnchor()
        onHeightChanged: anchor.updateAnchor()
        Connections {
            target: root
            function onOffsetXChanged() { popup.anchor.updateAnchor(); }
            function onOffsetYChanged() { popup.anchor.updateAnchor(); }
        }

        Rectangle {
            id: surface
            objectName:"styledTooltipSurface"
            // Quickshell popups require a Quickshell-owned window. Ordinary
            // ApplicationWindows need Qt's native Popup.Window backend.
            parent:root.useQuickshellPopup ? popup.contentItem : applicationPopup.contentItem
            x: root.shadowPadding
            y: root.shadowPadding + root.slideDistance
            width: parent.width - root.shadowPadding * 2
            height: parent.height - (root.shadowPadding + root.slideDistance) * 2
            opacity: 0
            transform: Translate { id: slide; y: -root.slideDistance }
            SurfaceElevation {anchors.fill:parent;z:-1;radius:surface.radius;level:root.elevation;visible:root.elevation>0}
            color: root.backgroundColor
            radius: root.cornerRadius
            Loader {
                id: contentLoader
                width: parent.width
                sourceComponent: root.customContent
            }

            CrossfadeArtwork {
                id: cover
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.topMargin: ToolTipStyle.padding
                width: Units.dp(160)
                height: width
                source: root.artwork
                sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2))
                fillMode: Image.PreserveAspectFit
                visible: !root.customContent && root.hasArtwork
                opacity: root.hasArtwork ? 1 : 0
                Behavior on opacity {
                    enabled: !Motion.reducedMotion
                    NumberAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
                }
            }
            Text {
                id: label
                visible: !root.customContent
                anchors.horizontalCenter: parent.horizontalCenter
                y: root.hasArtwork ? Units.dp(160) + ToolTipStyle.padding * 2 : (parent.height - height) / 2
                width: root.hasArtwork ? Units.dp(160) : implicitWidth
                text: root.text
                font: Typography.md.sys.typescale["body-small"].font
                color: ToolTipStyle.textColor
                horizontalAlignment: Text.AlignHCenter
                wrapMode: root.hasArtwork ? Text.Wrap : Text.NoWrap
                maximumLineCount: 3
                elide: Text.ElideRight
            }
        }
        ParallelAnimation {
            id: revealMotion
            NumberAnimation { target: slide; property: "y"; to: 0; duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate }
            NumberAnimation { target: surface; property: "opacity"; to: 1; duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate }
        }
        ParallelAnimation {
            id: dismissMotion
            NumberAnimation { target: slide; property: "y"; to: -root.slideDistance; duration: Motion.duration(Motion.durationShort2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedAccelerate }
            NumberAnimation { target: surface; property: "opacity"; to: 0; duration: Motion.duration(Motion.durationShort2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedAccelerate }
            onFinished: if (!root.requested) root.popupShown = false
        }
    }
}
