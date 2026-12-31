pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Networking
import Quickshell.Wayland
import "../.."
import "../../components" as UI

PanelWindow {
    id: root
    readonly property var tileCatalogue:[
                        {key:"wifi", label:"Wi-Fi", icon:"wifi"},
                        {key:"bluetooth", label:"Bluetooth", icon:"bluetooth"},
                        {key:"cast", label:"Cast", icon:"cast"},
                        {key:"record", label:"Screen capture", icon:"screen_record"},
                        {key:"night", label:"Night Light", icon:"nightlight"},
                        {key:"awake", label:"Keep awake", icon:"coffee"},
                        {key:"share", label:"Quick Share", icon:"sync_alt"},
                        {key:"mic", label:"Microphone", icon:"mic"},
                        {key:"sound", label:"Sound", icon:"volume_up"},
                        {key:"dnd", label:"Do not disturb", icon:"do_not_disturb_on"},
                        {key:"theme", label:"Dark theme", icon:"contrast"},
                        {key:"keyboard", label:"Keyboard", icon:"keyboard"},
                        {key:"palette", label:"Custom theme", icon:"palette"},
                        {key:"screenshot", label:"Screenshot", icon:"screenshot"}
                    ]
    property bool persistTileOrder: true
    property bool editing: false
    property bool draggingTile: false
    function syncTiles() {
        if(draggingTile) return;
        const known=tileCatalogue.map(tile=>tile.key);
        const saved=(Array.isArray(QuickSettingsStyle.tileOrder) ? QuickSettingsStyle.tileOrder : []).filter((key,index,array)=>known.includes(key) && array.indexOf(key)===index);
        const order=saved.slice();
        for(const key of known.filter(key=>!saved.includes(key))) {
            // Newly introduced tiles belong near their default neighbours,
            // rather than silently appearing below the visible rows.
            const next=known.slice(known.indexOf(key)+1).find(candidate=>order.includes(candidate));
            order.splice(next ? order.indexOf(next) : order.length,0,key);
        }
        tileModel.clear();
        for(const key of order) tileModel.append(tileCatalogue.find(tile=>tile.key===key));
    }
    function saveTileOrder() {
        if(!persistTileOrder) return;
        const order=[];
        for(let i=0;i<tileModel.count;i++) order.push(tileModel.get(i).key);
        ShellSettings.set("quickSettings","tileOrder",order);
    }
    ListModel { id:tileModel }
    Component.onCompleted:syncTiles()
    Connections { target:QuickSettingsStyle; function onTileOrderChanged() { if(!root.editing) root.syncTiles(); } }
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var microphone: Pipewire.defaultAudioSource
    PwObjectTracker { objects: root.microphone ? [root.microphone] : [] }
    KDEConnectPanel { id:devicesPanel; ipcSuffix:"-quick-settings"; screen:root.screen; triggerItem:root.triggerItem }
    function launchApp(script) {
        root.close();
        Quickshell.execDetached([decodeURIComponent(Qt.resolvedUrl("../../scripts/"+script).toString().replace(/^file:\/\//,""))]);
    }
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink?.ready ? sink.audio : null
    PwObjectTracker { objects: root.sink ? [root.sink] : [] }
    ScreenRecordingDialog { id: recordingDialog; triggerItem: root.triggerItem }
    CastDialog { id: castDialog; triggerItem: root.triggerItem }
    property var triggerItem: null
    property bool recordingOptions: false
    property var pendingRecording: null
    function sendTestNotifications() {
        for (let index = 1; index <= 6; ++index) {
            Quickshell.execDetached([
                "notify-send", "--app-name", index <= 3 ? "Alvarium Test Mail" : "Alvarium Test Chat",
                "--expire-time", "0", "--icon", "dialog-information",
                "Test notification " + index,
                "Test " + index + " of 6. Use Clear all to check the dismissal cascade."
            ]);
        }
    }
    Connections {
        target: ScreenshotState
        function onSelectingChanged() {
            if (ScreenshotState.selecting) {
                armGrab.stop();
            } else if (root.visible && !exitMotion.running) armGrab.restart();
        }
    }
    Timer {
        id: beginRecording
        interval: Motion.durationShort4 + 50
        onTriggered: {
            const options = root.pendingRecording;
            root.pendingRecording = null;
            if (options) ScreenRecording.start(options.mode, options.output, options.audio, options.delay, options.microphone);
        }
    }
    Connections {
        target: PanelEffects
        function onCloseRequested() { root.close(); }
    }
    visible: false
    function open() {
        PanelEffects.show(root);
        exitMotion.stop();
        if (visible) { enterMotion.restart(); return; }
        editing = false;
        recordingOptions = false;
        visible = true;
    }
    function close() {
        if (!visible || exitMotion.running) return;
        PanelEffects.hide(root);
        enterMotion.stop();
        exitMotion.restart();
    }
    function toggle() { if (visible && !exitMotion.running) close(); else open(); }
    onVisibleChanged: {
        if (visible) {
            PanelEffects.show(root);
            armGrab.restart();
            surface.opacity = 0;
            surface.scale = 0.94;
            enterMotion.restart();
        } else {
            PanelEffects.hide(root);
            armGrab.stop();
            enterMotion.stop();
            exitMotion.stop();
        }
    }
    ParallelAnimation {
        id: enterMotion
        NumberAnimation { target: surface; property: "scale"; to: 1; duration: Motion.duration(Motion.durationMedium4); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate }
        NumberAnimation { target: surface; property: "opacity"; to: 1; duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
    }
    ParallelAnimation {
        id: exitMotion
        NumberAnimation { target: surface; property: "scale"; to: 0.94; duration: Motion.duration(Motion.durationShort4); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedAccelerate }
        NumberAnimation { target: surface; property: "opacity"; to: 0; duration: Motion.duration(Motion.durationShort4); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandardAccelerate }
        onFinished: root.visible = false
    }
    color: "transparent"
    implicitWidth: screen?.width ?? 1920
    implicitHeight: screen?.height ?? 1080
    // A layer surface can be whitelisted directly by the outside-click grab.
    screen: root.triggerItem?.QsWindow.window?.screen ?? Quickshell.screens[0] ?? null
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "alvarium-quick-settings"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.visible && !exitMotion.running && !ScreenshotState.selecting
        ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    PanelDismissArea {
        anchors.fill: parent
        panel: surface
        active: root.visible && !exitMotion.running && !ScreenshotState.selecting
        onDismissRequested: root.close()
    }
    // Register the popup only after its native surface has been mapped.
    Timer {
        id: armGrab
        interval: 120
        onTriggered: if (root.visible && !exitMotion.running && !ScreenshotState.selecting) {
            surface.forceActiveFocus();
        }
    }


    Rectangle {
        id: surface
        transformOrigin: Item.TopRight
        enabled: !exitMotion.running
        x: root.width - Units.dp(24) - width
        y: Units.dp(36)
        width: Units.dp(376)
        height: Units.dp(598)
        radius: Units.md.sys.shape.corner.extraLarge
        color: Colors.surfaceContainer
        SurfaceElevation {
            anchors.fill: parent
            z: -1
            radius: surface.radius
            level: ElevationStyle.quickSettingsLevel
        }
        focus: true
        Keys.onEscapePressed: root.close()

        ColumnLayout {
            id: content
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Units.dp(16)
            spacing: Spacing.space125

            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: Units.dp(32)
                spacing: Units.dp(4)
                SliderIconButton { symbol:root.editing ? "done" : "edit"; Accessible.name:root.editing ? "Finish editing quick settings" : "Edit quick settings"; checked:root.editing; onClicked:{root.editing=!root.editing; if(!root.editing) root.saveTileOrder();} }
                SliderIconButton { symbol:"settings"; Accessible.name:"Settings"; onClicked:root.launchApp("settings") }
                Item { Layout.fillWidth:true }
                SliderIconButton { symbol:"power_settings_new"; Accessible.name:"Power menu"; onClicked:{ root.close(); PowerActions.menuRequested(root.screen?.name ?? ""); } }
                SliderIconButton { symbol:"expand_more"; Accessible.name:"Close quick settings"; onClicked:root.close() }
            }

            RecordingOptions {
                visible: root.recordingOptions
                Layout.fillWidth: true
                onStartRequested: (mode, output, audio, delay, microphone) => {
                    root.pendingRecording = {mode, output, audio, delay, microphone};
                    root.close();
                    beginRecording.restart();
                }
            }

            ColumnLayout {
                visible: !root.recordingOptions
                Layout.fillWidth: true
                Layout.bottomMargin: Units.dp(10)
                spacing: Spacing.space100
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Spacing.space125
                    QuickBrightnessControl { Layout.fillWidth: true }
                    SliderIconButton {
                        symbol: "nightlight"
                        checkable: true
                        checked: NightLight.enabled
                        enabled: NightLight.available
                        Accessible.name: "Night Light"
                        onToggled: ShellSettings.set("display", "enabled", checked)
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Spacing.space125
                    UI.Sliders {
                        Layout.fillWidth: true
                        size: UI.Sliders.Medium
                        insetIcon: root.audio?.muted ? "volume_off" : "volume_up"
                        from: 0
                        to: 1
                        value: root.audio?.volume ?? 0
                        enabled: root.audio !== null
                        Accessible.name: "Volume"
                        onMoved: if (root.audio) {
                            root.audio.volume = value;
                            if (value > 0) root.audio.muted = false;
                        }
                    }
                    SliderIconButton {
                        symbol: "settings"
                        Accessible.name: "Open settings"
                        onClicked: {
                            root.close();
                            Quickshell.execDetached([decodeURIComponent(Qt.resolvedUrl("../../scripts/settings").toString().replace(/^file:\/\//, ""))]);
                        }
                    }
                }
            }

            GridView {
                id:tileGrid
                objectName:"quickSettingsTileGrid"
                visible: !root.recordingOptions
                Layout.fillWidth:true
                Layout.preferredHeight:Units.dp(376)
                cellWidth:width/2
                Layout.rightMargin:-Units.dp(8)
                cellHeight:Units.dp(64)
                interactive:!root.draggingTile
                clip:true
                move:Transition { NumberAnimation { properties:"x,y"; duration:Motion.duration(Motion.durationMedium1); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingEmphasizedDecelerate } }
                moveDisplaced:Transition { NumberAnimation { properties:"x,y"; duration:Motion.duration(Motion.durationMedium1); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingEmphasizedDecelerate } }

                    model:tileModel
                    delegate:Item {
                        id:slot
                        required property int index
                        required property string key
                        required property string label
                        required property string icon
                        width:tileGrid.cellWidth-Units.dp(8)
                        height:Units.dp(56)
                        UI.QuickSettingsTile {
                        id:tile
                        objectName:"quickSettingsTile-"+slot.key
                        readonly property string key:slot.key
                        width:slot.width; height:slot.height

                        Layout.fillWidth:true
                        Layout.preferredWidth:0
                        Layout.preferredHeight:Units.dp(56)
                        size:UI.Button.Medium
                        text:slot.label
                        symbol:key==="dnd" ? (NotificationCenter.doNotDisturb ? "do_not_disturb_on" : "do_not_disturb_off") : key==="wifi" && !Networking.wifiEnabled ? "wifi_off" : key==="mic" && root.microphone?.audio?.muted ? "mic_off" : key==="sound" && root.audio?.muted ? "volume_off" : slot.icon
                        iconSource:key==="record" ? Qt.resolvedUrl("../../assets/icons/system/record.svg") : ""
                        checkable:!root.editing && ["wifi","bluetooth","night","awake","mic","sound","dnd","theme","palette"].includes(key)
                        checked:key==="wifi" ? Networking.wifiEnabled
                            : key==="bluetooth" ? (root.adapter?.enabled ?? false)
                            : key==="night" ? NightLight.enabled
                            : key==="awake" ? IdleControl.keepAwake
                            : key==="mic" ? !!root.microphone?.audio && !root.microphone.audio.muted
                            : key==="sound" ? !!root.audio && !root.audio.muted
                            : key==="dnd" ? NotificationCenter.doNotDisturb
                            : key==="theme" ? ColorSettings.mode==="dark"
                            : key==="palette" ? ColorSettings.customTheme : false
                        prominent:checked || (key==="cast" && Casting.active) || (key==="record" && ScreenRecording.active)
                        variant:"tonal"
                        iconMirrored:key==="theme" && checked
                        supportingText:key==="mic" ? (root.microphone?.audio ? (checked ? "Available" : "Muted") : "Unavailable") : ""
                        enabled:root.editing || (key==="wifi" ? Networking.wifiHardwareEnabled
                            : key==="bluetooth" ? root.adapter!==null
                            : key==="night" ? NightLight.available
                            : key==="mic" ? !!root.microphone?.audio
                            : key==="sound" ? root.audio!==null
                            : key==="record" ? !ScreenRecording.busy && ScreenRecording.state.phase!=="stopping" : true)
                        Accessible.name:text
                        onClicked: {
                            if(root.editing) return;
                            if(key==="wifi") Networking.wifiEnabled=!Networking.wifiEnabled;
                            else if(key==="bluetooth" && root.adapter) root.adapter.enabled=!root.adapter.enabled;
                            else if(key==="night") ShellSettings.set("display","enabled",!NightLight.enabled);
                            else if(key==="awake") IdleControl.toggleKeepAwake();
                            else if(key==="mic" && root.microphone?.audio) root.microphone.audio.muted=!root.microphone.audio.muted;
                            else if(key==="sound" && root.audio) root.audio.muted=!root.audio.muted;
                            else if(key==="dnd") ShellSettings.set("notifications","doNotDisturb",!NotificationCenter.doNotDisturb);
                            else if(key==="theme") ShellSettings.set("colors","mode",ColorSettings.mode==="dark" ? "light" : "dark");
                            else if(key==="palette") { ShellSettings.set("colors","workspaceColors",false); ShellSettings.set("colors","customTheme",!ColorSettings.customTheme); }
                            else if(key==="cast") { root.close(); castDialog.open(); }
                            else if(key==="record") { root.close(); if(ScreenRecording.active) ScreenRecording.stop(); else recordingDialog.open(); }
                            else if(key==="share") { root.close(); devicesPanel.open(); }
                            else if(key==="keyboard") root.launchApp("settings");
                            else if(key==="screenshot") { root.close(); Quickshell.execDetached([decodeURIComponent(Qt.resolvedUrl("../../scripts/screenshot").toString().replace(/^file:\/\//,""))]); }
                        }
                        DragHandler {
                            id:reorder
                            enabled:root.editing
                            target:null
                            acceptedButtons:Qt.LeftButton
                            property point origin:Qt.point(0,0)
                            onActiveChanged: {
                                if(active) {
                                    settle.stop();
                                    root.draggingTile=true;
                                    origin=tile.mapToItem(dragLayer,0,0);
                                    tile.parent=dragLayer;
                                    tile.x=origin.x; tile.y=origin.y;
                                } else {
                                    const landing=tile.mapToItem(slot,0,0);
                                    tile.parent=slot; tile.x=landing.x; tile.y=landing.y;
                                    settle.restart();
                                    root.draggingTile=false;
                                    root.saveTileOrder();
                                }
                            }
                            onActiveTranslationChanged: {
                                if(!active) return;
                                tile.x=origin.x+activeTranslation.x;
                                tile.y=origin.y+activeTranslation.y;
                                const point=tile.mapToItem(tileGrid,tile.width/2,tile.height/2);
                                const destination=tileGrid.indexAt(point.x+tileGrid.contentX,point.y+tileGrid.contentY);
                                if(destination>=0 && destination!==slot.index) tileModel.move(slot.index,destination,1);
                            }
                        }
                        ParallelAnimation {
                            id:settle
                            NumberAnimation { target:tile; properties:"x,y"; to:0; duration:Motion.duration(Motion.durationMedium1); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingEmphasizedDecelerate }
                        }
                        scale:reorder.active ? 1.04 : 1
                        Behavior on scale { NumberAnimation { duration:Motion.duration(Motion.durationShort3); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingEmphasizedDecelerate } }
                        Rectangle {
                            anchors.fill:parent; radius:parent.height/2
                            color:"transparent"; border.width:Units.dp(1); border.color:Colors.outline
                            visible:root.editing
                        }
                        }
                    }
            }
        }
        Item { id:dragLayer; anchors.fill:parent; z:100 }
    }
}
