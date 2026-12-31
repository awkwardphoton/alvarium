pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI
import "../bar" as Bar

FocusScope {
    id:root
    objectName:"nebulaNowPlaying"
    property var track:null
    property var favouriteUrls:[]
    signal favouriteRequested(string url)
    property var queue:[]
    property int currentIndex:-1
    property Item artworkOrigin:null
    property real reveal:1
    property rect startRect:Qt.rect(0,0,0,0)
    readonly property var scheme:Colors.scheme
    readonly property color canvasColor:scheme.surface_container_low || UI.Theme.surfaceContainerLow
    readonly property color foreground:scheme.on_surface || UI.Theme.onSurface
    readonly property color activeFill:scheme.primary_container || UI.Theme.primaryContainer
    readonly property color activeText:scheme.on_primary_container || UI.Theme.onPrimaryContainer
    signal closeRequested()
    signal contextRequested(int index, var item, real x, real y)
    signal playRequested(int index)
    signal removeRequested(int index)
    signal moveRequested(int from,int to)
    signal clearRequested()
    signal addRequested()
    function timeLabel(seconds) { return Math.floor(seconds/60)+":"+String(Math.floor(seconds%60)).padStart(2,"0"); }
    function open() {
        visible=true;forceActiveFocus();
        if(artworkOrigin) {
            const p=artworkOrigin.mapToItem(root,0,0);
            startRect=Qt.rect(p.x,p.y,artworkOrigin.width,artworkOrigin.height);
        }
        reveal=Motion.reducedMotion?1:0;expand.restart();
    }
    function close() { expand.stop();visible=false;closeRequested();if(artworkOrigin)artworkOrigin.forceActiveFocus(); }
    Keys.onEscapePressed:close()
    Keys.onBackPressed:close()
    Keys.onPressed:event=> { if(event.key===Qt.Key_Left && (event.modifiers & Qt.AltModifier)) { close();event.accepted=true; } }
    Rectangle { anchors.fill:parent;color:root.canvasColor }
    ColumnLayout {
        anchors.fill:parent;spacing:0
        UI.AppBar { Layout.fillWidth:true;title:"Now playing";leadingIcon:"arrow_back";leadingAccessibleName:"Back to library";onLeadingClicked:root.close() }
        UI.SupportingPaneScaffold {
            id:panes;Layout.fillWidth:true;Layout.fillHeight:true
            supportingWidth:Units.dp(360)
            minimumMainWidth:Units.dp(280)
            mainContent:UI.LayoutPane {
                id:hero;anchors.fill:parent;color:root.canvasColor;radius:Units.md.sys.shape.corner.extraLarge
                padding:Spacing.space200
                Item {
                    id:artTarget
                    anchors.horizontalCenter:parent.horizontalCenter
                    width:Math.max(0,Math.min(parent.width,parent.height-info.height-Spacing.space200))
                    height:width
                }
                ColumnLayout {
                    id:info;anchors.top:artTarget.bottom;anchors.topMargin:Spacing.space200;anchors.left:parent.left;anchors.right:parent.right;spacing:Spacing.space50
                    UI.TypeText { Layout.fillWidth:true; text:root.track?.title || "Nothing playing";typescale:Typography.headline.small;color:root.foreground;elide:Text.ElideRight }
                    UI.TypeText { Layout.fillWidth:true;text:[root.track?.artist,root.track?.album].filter(Boolean).join(" • ");typescale:Typography.body.medium;color:root.foreground;elide:Text.ElideRight }
                }
            }
            supportingContent:UI.LayoutPane {
                anchors.fill:parent;color:root.scheme.surface_container || UI.Theme.surfaceContainer
                ColumnLayout {
                    anchors.fill:parent;spacing:Spacing.space100
                    UI.TypeText { text:"Active playback queue";typescale:Typography.title.medium;color:root.foreground }
                    Item {
                        Layout.fillWidth:true;Layout.fillHeight:true;Layout.minimumHeight:0
                        QueueList {
                            id:queueView;anchors.fill:parent
                            favouriteUrls:root.favouriteUrls
                            onFavouriteRequested:url=>root.favouriteRequested(url)
                            queue:root.queue;currentIndex:root.currentIndex
                            foreground:root.foreground;activeFill:root.activeFill;activeText:root.activeText
                            paneColor:root.scheme.surface_container_low || UI.Theme.surfaceContainerLow
                            onPlayRequested:index=>root.playRequested(index)
                onContextRequested:(index,item,x,y)=>root.contextRequested(index,item,x,y)
                            onMoveRequested:(from,to)=>root.moveRequested(from,to)
                            onRemoveRequested:index=>root.removeRequested(index)
                        }
                        UI.ScrollBar { anchors.right:parent.right;anchors.top:parent.top;anchors.bottom:parent.bottom;flickable:queueView;onInteractionStarted:queueView.cancelAutoScroll() }
                        UI.TypeText { anchors.centerIn:parent;visible:root.queue.length===0;text:"Your queue is empty";typescale:Typography.body.medium;color:root.foreground }
                    }
                    Flow {
                        Layout.fillWidth:true;spacing:Spacing.space100
                        UI.Button { text:"Clear queue";enabled:root.queue.length>0;onClicked:root.clearRequested() }
                        UI.Button { text:"Add tracks";onClicked:root.addRequested() }
                    }
                }
            }
        }
    }
    // Geometry interpolation keeps the artwork anchored to the clicked thumbnail.
    MusicArtwork {
        id:flyingArt
        objectName:"heroArtwork"
        readonly property point targetPoint: {
            // mapToItem alone does not subscribe to ancestor geometry changes.
            const geometry=[artTarget.x,artTarget.y,artTarget.width,artTarget.height,artTarget.parent.x,artTarget.parent.y,hero.x,hero.y,hero.width,hero.height,panes.x,panes.y,panes.width,panes.height];
            return artTarget.mapToItem(root,0,0);
        }
        x:root.startRect.x*(1-root.reveal)+targetPoint.x*root.reveal
        y:root.startRect.y*(1-root.reveal)+targetPoint.y*root.reveal
        width:root.startRect.width*(1-root.reveal)+artTarget.width*root.reveal
        height:root.startRect.height*(1-root.reveal)+artTarget.height*root.reveal
        radius:Units.nestedRadius(hero.radius,hero.padding)
        source:root.track?.art || ""
    }
    NumberAnimation { id:expand;target:root;property:"reveal";to:1;duration:Motion.duration(Motion.durationMedium4);easing.type:Easing.BezierSpline;easing.bezierCurve:Motion.easingEmphasizedDecelerate }
}
