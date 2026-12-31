pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import "../bar"
import "../colors"
import "../.."
import "../../assets/shapes"
import "../../components" as UI
import "../login" as Login
import "../sound" as Sound

Scope {
    id: root
    property string page: "appearance"
    onPageChanged: Qt.callLater(() => { if (scroll.contentItem) scroll.contentItem.contentY = 0; })
    property string message: ""
    property var systemInfo: ({})
    readonly property var pages: [
        {id:"user",title:"User",subtitle:"Services, weather and preferences",icon:"person",group:0},
        {id:"accounts",title:"Accounts",subtitle:"Grown-ups and children",icon:"group",group:0},
        {id:"network",title:"Network and Internet",subtitle:"Mobile, Wi-Fi, Hotspot",icon:"wifi",group:1},
        {id:"devices",title:"Connected Devices",subtitle:"Bluetooth, pairing",icon:"devices",group:1},
        {id:"apps",title:"Apps",subtitle:"Assistant, recent apps, default apps",icon:"apps",group:2},
        {id:"notifications",title:"Notifications",subtitle:"Notification history, conversations",icon:"notifications",group:2},
        {id:"sound",title:"Sound and Vibration",subtitle:"Volume and haptics",icon:"volume_up",group:2},
        {id:"sounds",title:"System sounds",subtitle:"Sound Studio: design Alvarium's sounds",icon:"graphic_eq",group:2},
        {id:"modes",title:"Modes",subtitle:"Do Not Disturb, Bedtime",icon:"do_not_disturb_on",group:2},
        {id:"display",title:"Display and touch",subtitle:"Resolution, scale, screen timeout, Night Light",icon:"display_settings",group:2},
        {id:"appearance",title:"Wallpaper and Style",subtitle:"Colors, themed icons, app grid",icon:"palette",group:2},
        {id:"storage",title:"Storage",subtitle:systemInfo.storage ? systemInfo.storage.usedPercent+"% used, "+systemInfo.storage.remainingGB+"GB remaining" : "x% used, YGB remaining",icon:"storage",group:3},
        {id:"battery",title:"Battery and Charging",subtitle:"Connected but not charging",icon:"battery_charging_full",group:3},
        {id:"system",title:"System",subtitle:"Languages, gestures, time",icon:"settings",group:3},
        // A page with a parent opens from that page rather than the sidebar; search still finds it.
        {id:"update",title:"System update",subtitle:"System packages and Alvarium releases",icon:"system_update",group:3,parent:"system"},
        {id:"about",title:"About Device",subtitle:"placeholder",icon:"info",group:3},
        {id:"showcase",title:"Component showcase",subtitle:"QML and CSS components",icon:"widgets",group:4}
    ]
    readonly property alias settingsWindow:window
    function pageTitle() {return pages.find(item=>item.id===page)?.title || (page==="palette" ? "Tonal palette" : "Settings");}
    readonly property var shapes: ShapeGeometry.names
    readonly property var variants: ["tonalspot", "vibrant", "expressive", "neutral", "fidelity", "content", "monochrome", "rainbow", "fruitsalad"]
    readonly property var variantNames: ["Tonal spot", "Vibrant", "Expressive", "Neutral", "Fidelity", "Content", "Monochrome", "Rainbow", "Fruit salad"]
    readonly property var speaker: Pipewire.defaultAudioSink
    readonly property var microphone: Pipewire.defaultAudioSource
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var wifiDevice: Networking.devices.values.find(device => device.type === DeviceType.Wifi && device.connected) ?? null
    readonly property string ssid: wifiDevice?.networks.values.find(network => network.connected)?.name ?? "Not connected"
    property string wallpaperDirectory:Quickshell.env("HOME")+"/Pictures/Wallpapers"
    readonly property alias wallpaperPicker:imagePicker
    readonly property var suggestedWallpapers: {
        const count=wallpaperFiles.count,result=[];
        for(let index=0;index<count;index++)result.push({source:wallpaperFiles.get(index,"fileUrl").toString(),path:wallpaperFiles.get(index,"filePath"),title:wallpaperFiles.get(index,"fileBaseName")});
        return result;
    }
    FolderListModel {
        id:wallpaperFiles
        folder:"file://"+root.wallpaperDirectory.split("/").map(encodeURIComponent).join("/")
        showDirs:false;showDotAndDotDot:false;sortField:FolderListModel.Name
        nameFilters:["*.jpg","*.jpeg","*.png","*.webp","*.gif","*.bmp","*.tif","*.tiff"]
        caseSensitive:false
    }
    property string pickerPurpose: "wallpaper"
    function open() { ShellSettings.initialise(); window.visible = true; window.requestActivate(); }
    function script(name) { return decodeURIComponent(Qt.resolvedUrl("../../scripts/" + name).toString().replace(/^file:\/\//, "")); }
    function wallpaper(path) {
        if (wallpaperJob.running) return;
        message = "Preparing wallpaper and colors…";
        wallpaperJob.command = [script("random-wallpaper")].concat(path ? ["--file", path] : []);
        wallpaperJob.running = true;
    }
    function pick(purpose) {
        pickerPurpose = purpose;
        imagePicker.currentFolder = "file://" + (purpose === "wallpaper" ? wallpaperDirectory : Quickshell.env("HOME")+"/Pictures").split("/").map(encodeURIComponent).join("/");
        imagePicker.open();
    }
    IpcHandler {
        target:"settings"
        function open(): void {root.open();}
        function openPage(pageId:string): void {
            if(root.pages.some(item=>item.id===pageId)){root.page=pageId;windowScaffold.showDetail();root.open();}
        }
    }
    PwObjectTracker { objects: [root.speaker, root.microphone].filter(node => node !== null) }
    Process {
        id: information
        command: ["python3", root.script("settings-info")]
        running: true
        stdout: StdioCollector { onStreamFinished: { try { root.systemInfo = JSON.parse(text); } catch (_) {} } }
    }
    Process {
        id: wallpaperJob
        stderr: StdioCollector { onStreamFinished: if (text.trim()) root.message = text.trim() }
        onExited: exitCode => root.message = exitCode === 0 ? "Wallpaper updated" : "Could not change wallpaper. Check that awww is running."
    }
    FileDialog {
        id: imagePicker
        parentWindow:window
        options:FileDialog.DontUseNativeDialog
        title: root.pickerPurpose === "wallpaper" ? "Choose a wallpaper" : "Choose your user image"
        nameFilters: ["Images (*.png *.jpg *.jpeg *.webp *.bmp *.gif *.tif *.tiff)"]
        fileMode: FileDialog.OpenFile
        onAccepted: {
            const path = decodeURIComponent(selectedFile.toString().replace(/^file:\/\//, ""));
            if (root.pickerPurpose === "wallpaper") root.wallpaper(path);
            else ShellSettings.set("lockscreen", "userImage", path);
        }
    }
    FolderDialog {
        id: screensaverFolderPicker
        parentWindow: window
        options: FolderDialog.DontUseNativeDialog
        title: "Choose a screensaver photo folder"
        onAccepted: ShellSettings.set("lockscreen", "screensaverFolder", decodeURIComponent(selectedFolder.toString().replace(/^file:\/\//, "")))
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    ApplicationWindow {
        id: window
        Shortcut { sequence: "Ctrl+F"; onActivated: search.open() }
        visible: false
        width: Units.dp(1120)
        height: Units.dp(790)
        minimumWidth: Units.dp(360)
        minimumHeight: Units.dp(560)
        title: "Alvarium Settings"
        color: UI.Theme.surface
        onClosing: event => { event.accepted = false; window.visible = false; }
        palette.window: UI.Theme.surface
        palette.windowText: UI.Theme.onSurface
        palette.text: UI.Theme.onSurface
        palette.buttonText: UI.Theme.onSurface
        palette.base: UI.Theme.surfaceContainerHigh
        palette.button: UI.Theme.secondaryContainer
        palette.highlight: UI.Theme.primary
        palette.highlightedText: UI.Theme.onPrimary
        font: Typography.body.medium.font
        UI.ListDetailScaffold {
            id: windowScaffold
            anchors.fill: parent
            contentMargin: 0
            paneSpacing: 0
            listPaneWidth: Units.dp(280)
            listTitle: "Settings"
            detailTitle: root.pageTitle()
            detailKey: root.page
            listContent: Rectangle {
                anchors.fill: parent
                color: UI.Theme.surfaceContainerLow
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Units.dp(20)
                    spacing: Units.dp(12)
                    UI.TypeText {
                        visible: windowScaffold.expanded
                        text: "Settings"
                        color: UI.Theme.onSurface
                        typescale: Typography.headline.small
                        Layout.bottomMargin: Units.dp(8)
                    }
                    UI.Search {
                        id: search
                        Layout.fillWidth: true
                        placeholderText: "Search settings"
                        suggestions: root.pages.filter(page => (page.title + " " + page.subtitle).toLowerCase().includes(text.toLowerCase())).map(page => ({text: page.title, supportingText: page.subtitle, icon: page.icon, id: page.id}))
                        filterSuggestions: false
                        onResultActivated: result => {
                            root.page = result.id; windowScaffold.showDetail(); root.message = "";
                            if (result.id === "display") NightLight.refresh();
                        }
                        onSearchRequested: close()
                    }
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        ScrollView {
                            id: settingsNavigationScroll
                            anchors.fill: parent
                            contentWidth: availableWidth
                            clip: true
                            ScrollBar.vertical.policy: ScrollBar.AlwaysOff
                            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                            Column {
                                width:settingsNavigationScroll.availableWidth
                                Repeater {
                                    model:[0,1,2,3,4]
                                    delegate:Column {
                                        id:navigationGroup
                                        required property int modelData
                                        width:parent.width
                                        visible:root.pages.some(item=>item.group===modelData && !item.parent && (item.title+" "+item.subtitle).toLowerCase().includes(search.text.toLowerCase()))
                                        Item {width:parent.width;height:navigationGroup.modelData>0 ? Units.dp(16) : 0}
                                        UI.Lists {
                                            roundedEnds:true
                                            width:parent.width
                                            Repeater {
                                                model:root.pages.filter(item=>item.group===navigationGroup.modelData && !item.parent)
                                                delegate:UI.ListItem {
                                                    required property var modelData
                                                    objectName:"settingsNavigation-"+modelData.id
                                                    text:modelData.title
                                                    supportingText:modelData.subtitle
                                                    leadingIcon:modelData.icon
                                                    checked:root.page===modelData.id || root.pages.find(item=>item.id===root.page)?.parent===modelData.id
                                                    visible:(modelData.title+" "+modelData.subtitle).toLowerCase().includes(search.text.toLowerCase())
                                                    onClicked:{
                                                        root.page=modelData.id;windowScaffold.showDetail();root.message="";
                                                        if(root.page==="display")NightLight.refresh();
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        UI.ScrollBar {
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            anchors.rightMargin: Units.dp(1)
                            flickable: settingsNavigationScroll.contentItem
                            visibility: "interact"
                            style: "standard"
                            accessibleName: "Settings navigation scroll bar"
                        }
                    }
                    UI.TypeText {
                        visible: search.text.length > 0 && !root.pages.some(page => (page.title + " " + page.subtitle).toLowerCase().includes(search.text.toLowerCase()))
                        text: "No matching settings"
                        color: UI.Theme.onSurfaceVariant
                        typescale: Typography.body.small
                    }
                    UI.TypeText {
                        Layout.fillWidth: true
                        text: "Alvarium"
                        color: UI.Theme.onSurfaceVariant
                        typescale: Typography.label.large
                    }
                }
            }
            detailContent: ColumnLayout {
                anchors.fill: parent
                anchors.margins: UI.LayoutTokens.margin(windowScaffold.width)
                spacing: Units.dp(18)
                UI.TypeText {
                    visible: windowScaffold.expanded
                    text: root.pageTitle()
                    color: UI.Theme.onSurface
                    typescale: Typography.headline.small
                }
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    ScrollView {
                        id: scroll
                        anchors.fill: parent
                        contentWidth: availableWidth
                        clip: true
                        ScrollBar.vertical.policy: ScrollBar.AlwaysOff
                        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                        ColumnLayout {
                            width: scroll.availableWidth
                            spacing: Units.dp(18)
    
                            ColumnLayout {
                                visible: root.page === "appearance"
                                Layout.fillWidth: true
                                spacing: Units.dp(18)
                                RowLayout {
                                    objectName:"wallpaperPreviewRow"
                                    Layout.fillWidth:true;spacing:Units.dp(16)
                                    ColumnLayout {
                                        Layout.fillWidth:true;Layout.preferredWidth:1;Layout.minimumWidth:0;Layout.alignment:Qt.AlignTop;spacing:Units.dp(8)
                                        WallpaperPreview {objectName:"desktopWallpaperPreview";Layout.fillWidth:true;wallpaper:Colors.wallpaper ? "file://"+Colors.wallpaper.split("/").map(encodeURIComponent).join("/") : "";date:clock.date}
                                        UI.TypeText {text:"Desktop";typescale:Typography.title.medium;color:UI.Theme.onSurface}
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth:true;Layout.preferredWidth:1;Layout.minimumWidth:0;Layout.alignment:Qt.AlignTop;spacing:Units.dp(8)
                                        WallpaperPreview {objectName:"lockscreenWallpaperPreview";Layout.fillWidth:true;lockScreen:true;wallpaper:Colors.wallpaper ? "file://"+Colors.wallpaper.split("/").map(encodeURIComponent).join("/") : "";date:clock.date}
                                        UI.TypeText {text:"Lockscreen";typescale:Typography.title.medium;color:UI.Theme.onSurface}
                                    }
                                }
                                RowLayout {
                                    Layout.fillWidth:true
                                    UI.TypeText {Layout.fillWidth:true;Layout.minimumWidth:0;text:"Suggested wallpapers";typescale:Typography.title.large;color:UI.Theme.onSurface;wrapMode:Text.Wrap}
                                    UI.Button {objectName:"moreWallpapers";text:"More wallpapers";enabled:!wallpaperJob.running;onClicked:root.pick("wallpaper")}
                                }
                                UI.Carousel {
                                    objectName:"suggestedWallpapers"
                                    Layout.fillWidth:true
                                    visible:count>0
                                    model:root.suggestedWallpapers
                                    layout:"multiBrowse"
                                    itemHeight:Units.dp(180);maximumItemWidth:Units.dp(240)
                                    horizontalPadding:0;verticalPadding:0
                                    accessibleName:"Suggested wallpapers"
                                    enabled:!wallpaperJob.running
                                    delegate:Rectangle {
                                        required property var modelData
                                        required property int index
                                        color:"transparent"
                                        border.width:Colors.wallpaper===modelData.path ? Units.dp(3) : 0
                                        border.color:UI.Theme.primary;radius:Units.dp(28)
                                    }
                                    onActivated:(index,item)=>root.wallpaper(item.path)
                                }
                                UI.TypeText {
                                    Layout.fillWidth:true;visible:wallpaperFiles.status!==FolderListModel.Loading && !root.suggestedWallpapers.length
                                    text:"No images in "+root.wallpaperDirectory+". Choose More wallpapers to select an image."
                                    typescale:Typography.body.medium;color:UI.Theme.onSurfaceVariant;wrapMode:Text.Wrap
                                }
                                UI.SettingsSection {
                                    Layout.fillWidth: true
                                    UI.SettingsRow {
                                        title:"Lockscreen clock size"
                                        description:Math.round(LockScreenStyle.clockScale*100)+"%"
                                        UI.Slider {
                                            objectName:"lockscreenClockSize"
                                            implicitWidth:Units.dp(190)
                                            from:0.75;to:2;stepSize:0.05
                                            value:LockScreenStyle.clockScale
                                            Accessible.name:"Lockscreen clock size"
                                            onMoved:ShellSettings.set("lockscreen","clockScale",Math.round(value*100)/100)
                                        }
                                    }
                                    UI.SettingsRow {
                                        title:"Lockscreen clock font"
                                        description:lockClockFont.available ? "Shown in the lockscreen preview."
                                            : lockClockFont.entry.label+" font is not installed; showing Flex."
                                        Login.ClockFont {id:lockClockFont;style:LockScreenStyle.clockFont}
                                        UI.ComboBox {
                                            objectName:"lockscreenClockFont"
                                            Accessible.name:"Lockscreen clock font"
                                            model:lockClockFont.order.map(style=>lockClockFont.styles[style].label)
                                            currentIndex:lockClockFont.order.indexOf(LockScreenStyle.clockFont)
                                            onActivated:ShellSettings.set("lockscreen","clockFont",lockClockFont.order[currentIndex])
                                        }
                                    }
                                    UI.SettingsRow {
                                        title: "Color source"
                                        description: "Follow the wallpaper or choose a key color."
                                        UI.ComboBox {
                                            Accessible.name: "Color source"
                                            model: ["Wallpaper", "Key color"]
                                            currentIndex: ColorSettings.source === "manual" ? 1 : 0
                                            onActivated: ShellSettings.set("colors", "source", currentIndex === 1 ? "manual" : "wallpaper")
                                        }
                                    }
                                    UI.SettingsRow {
                                        visible: ColorSettings.source === "manual"
                                        title: "Key color"
                                        UI.TextField {
                                            Accessible.name: "Key color"
                                            implicitWidth: Units.dp(190)
                                            text: ColorSettings.seedColor
                                            validator: RegularExpressionValidator { regularExpression: /#[0-9a-fA-F]{6}/ }
                                            onEditingFinished: if (acceptableInput) ShellSettings.set("colors", "seedColor", text)
                                        }
                                    }
                                    UI.SettingsRow {
                                        title: "Palette style"
                                        description: "Change how colors are drawn from the image."
                                        UI.ComboBox {
                                            Accessible.name: "Palette style"
                                            model: root.variantNames
                                            currentIndex: root.variants.indexOf(ColorSettings.variant)
                                            onActivated: ShellSettings.set("colors", "variant", root.variants[currentIndex])
                                        }
                                    }
                                    UI.SettingsRow {
                                        title: "Color contrast"
                                        description: ColorSettings.contrast === 0 ? "Default" : ColorSettings.contrast > 0 ? "Higher contrast" : "Softer contrast"
                                        UI.Slider {
                                            implicitWidth: Units.dp(190)
                                            from: -1; to: 1; stepSize: 0.1
                                            value: ColorSettings.contrast
                                            Accessible.name: "Color contrast"
                                            onMoved: ShellSettings.set("colors", "contrast", Math.round(value * 10) / 10)
                                        }
                                    }
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: Spacing.space125
                                        Repeater {
                                            model: ["primary", "secondary", "tertiary", "surface", "surface_container_high"]
                                            delegate: Rectangle {
                                                required property string modelData
                                                width: Units.dp(32); height: width; radius: width / 2
                                                color: Colors.darkScheme[modelData] || UI.Theme.surfaceContainerHighest
                                            }
                                        }
                                        Item { Layout.fillWidth: true }
                                        UI.Button { text: "Color reference"; onClicked: { root.page = "palette"; root.message = ""; } }
                                    }
                                }
                                UI.SettingsSection {
                                    Layout.fillWidth: true
                                    UI.SettingsRow {
                                        title: "Shelf opacity"
                                        description: Math.round(ShelfStyle.opacity * 100) + "%"
                                        UI.Slider {
                                            implicitWidth: Units.dp(190)
                                            from: 0.1; to: 1; stepSize: 0.01; value: ShelfStyle.opacity
                                            Accessible.name: "Shelf opacity"
                                            onMoved: ShellSettings.set("shelf", "opacity", Math.round(value * 100) / 100)
                                        }
                                    }
                                    UI.SettingsRow {
                                        title: "Icon spacing"
                                        description: ShelfStyle.iconSpacing + "dp"
                                        UI.Slider {
                                            implicitWidth: Units.dp(190)
                                            from: 0; to: 64; stepSize: 1; value: ShelfStyle.iconSpacing
                                            Accessible.name: "Shelf icon spacing"
                                            onMoved: ShellSettings.set("shelf", "iconSpacing", Math.round(value))
                                        }
                                    }
                                    UI.SettingsRow {
                                        title: "Icon size within background"
                                        description: Math.round(WindowIconOverrides.iconFillRatio * 100) + "%"
                                        UI.Slider {
                                            implicitWidth: Units.dp(190)
                                            from: 0.3; to: 1; stepSize: 0.01; value: WindowIconOverrides.iconFillRatio
                                            Accessible.name: "Icon fill"
                                            onMoved: ShellSettings.set("icons", "iconFillRatio", Math.round(value * 100) / 100)
                                        }
                                    }
                                    UI.SettingsRow {
                                        title: "Active app shape"
                                        UI.ComboBox {
                                            Accessible.name: "Active app shape"
                                            model: root.shapes
                                            currentIndex: root.shapes.indexOf(WindowIconOverrides.activeShape)
                                            onActivated: ShellSettings.set("icons", "activeShape", root.shapes[currentIndex])
                                        }
                                    }
                                }
                            }
    
                            ColumnLayout {
                                visible: root.page === "user"
                                Layout.fillWidth: true
                                spacing: Units.dp(18)
                                SettingsSection {
                                    Layout.fillWidth: true
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Image {
                                            source: LockScreenStyle.userImage ? "file://" + LockScreenStyle.userImage : ""
                                            Layout.preferredWidth: Units.dp(100)
                                            Layout.preferredHeight: Units.dp(100)
                                            fillMode: Image.PreserveAspectFit
                                            smooth: true
                                            mipmap: true
                                        }
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            UI.TypeText { text: LockScreenStyle.userName || Quickshell.env("USER"); color: UI.Theme.onSurface; typescale: Typography.title.large }
                                            SettingsButton { text: "Choose user image"; onClicked: root.pick("profile") }
                                        }
                                    }
                                    SettingsRow {
                                        title: "Display name"
                                        SettingsField {
                                            implicitWidth: Units.dp(210)
                                            text: LockScreenStyle.userName
                                            onEditingFinished: ShellSettings.set("lockscreen", "userName", text)
                                        }
                                    }
                                    SettingsRow {
                                        title: "Image shape"
                                        description: "Non-circular shapes rotate slowly."
                                        SettingsCombo {
                                            model: root.shapes
                                            currentIndex: root.shapes.indexOf(LockScreenStyle.userImageShape)
                                            onActivated: ShellSettings.set("lockscreen", "userImageShape", root.shapes[currentIndex])
                                        }
                                    }
                                    SettingsRow {
                                        title: "Rotation duration"
                                        description: Math.round(LockScreenStyle.userImageRotationDuration / 1000) + " seconds per turn"
                                        Slider {
                                            implicitWidth: Units.dp(190)
                                            from: 30; to: 300; stepSize: 5
                                            value: LockScreenStyle.userImageRotationDuration / 1000
                                            onMoved: ShellSettings.set("lockscreen", "userImageRotationDuration", Math.round(value) * 1000)
                                        }
                                    }
                                    SettingsButton { text: "Preview lock screen"; onClicked: Quickshell.execDetached([root.script("lock-screen"), "--preview"]) }
                                }
                                SettingsSection {
                                    Layout.fillWidth: true
                                    UI.TypeText { text: "Screensaver"; color: UI.Theme.onSurface; typescale: Typography.title.medium }
                                    UI.TypeText {
                                        Layout.fillWidth: true
                                        text: ScreensaverPhotos.syncing ? "Syncing album…"
                                            : ScreensaverPhotos.status || (ScreensaverPhotos.available ? ScreensaverPhotos.photos.length + " photos ready."
                                            : "Add a shared album link or a folder to show photos. Otherwise the screensaver shows a clock.")
                                        typescale: Typography.body.medium; color: UI.Theme.onSurfaceVariant; wrapMode: Text.Wrap
                                    }
                                    SettingsRow {
                                        title: "Lock after"
                                        description: "The screensaver starts " + Math.round(LockScreenStyle.screensaverDelay / 1000) + " seconds after the screen locks."
                                        SettingsCombo {
                                            objectName: "autoLockDelay"
                                            Accessible.name: "Lock after"
                                            readonly property var delays: [60, 120, 300, 600, 900, 1800, 0]
                                            model: ["1 minute", "2 minutes", "5 minutes", "10 minutes", "15 minutes", "30 minutes", "Never"]
                                            currentIndex: Math.max(0, delays.indexOf(LockScreenStyle.autoLockDelay))
                                            onActivated: ShellSettings.set("lockscreen", "autoLockDelay", delays[currentIndex])
                                        }
                                    }
                                    SettingsRow {
                                        title: "Google Photos album"
                                        description: "A share link from Google Photos, with link sharing on."
                                        SettingsField {
                                            objectName: "screensaverAlbum"
                                            implicitWidth: Units.dp(260)
                                            label: "photos.app.goo.gl/…"
                                            text: LockScreenStyle.screensaverAlbum
                                            onEditingFinished: if (text.trim() !== LockScreenStyle.screensaverAlbum) ShellSettings.set("lockscreen", "screensaverAlbum", text.trim())
                                        }
                                    }
                                    SettingsRow {
                                        title: "Photo folder"
                                        description: LockScreenStyle.screensaverFolder || "Photos in this folder and its subfolders are shown too."
                                        RowLayout {
                                            SettingsButton { visible: LockScreenStyle.screensaverFolder !== ""; text: "Clear"; onClicked: ShellSettings.set("lockscreen", "screensaverFolder", "") }
                                            SettingsButton { text: "Choose folder"; onClicked: screensaverFolderPicker.open() }
                                        }
                                    }
                                    SettingsRow {
                                        title: "Time per photo"
                                        description: Math.round(LockScreenStyle.screensaverPhotoDuration / 1000) + " seconds"
                                        Slider {
                                            implicitWidth: Units.dp(190)
                                            from: 5; to: 300; stepSize: 5
                                            value: LockScreenStyle.screensaverPhotoDuration / 1000
                                            onMoved: ShellSettings.set("lockscreen", "screensaverPhotoDuration", Math.round(value) * 1000)
                                        }
                                    }
                                    SettingsButton {
                                        visible: LockScreenStyle.screensaverAlbum !== ""
                                        enabled: !ScreensaverPhotos.syncing
                                        text: "Sync album now"
                                        onClicked: ScreensaverPhotos.sync()
                                    }
                                }
                                SettingsSection {
                                    Layout.fillWidth: true
                                    UI.TypeText { text: "Weather"; color: UI.Theme.onSurface; typescale: Typography.title.medium }
                                    SettingsRow {
                                        title: "Location"
                                        description: Weather.available
                                            ? "Showing " + (Weather.current.location || "your location") + " · " + Weather.temperature + " " + Weather.description
                                            : Weather.error || "Leave empty to use your approximate location from your IP address."
                                        SettingsField {
                                            implicitWidth: Units.dp(210)
                                            text: Weather.location
                                            placeholderText: "Automatic"
                                            Accessible.name: "Weather location"
                                            onEditingFinished: if (text.trim() !== Weather.location) ShellSettings.set("weather", "location", text.trim())
                                        }
                                    }
                                    SettingsRow {
                                        title: "Temperature units"
                                        SettingsCombo {
                                            model: ["Celsius", "Fahrenheit"]
                                            currentIndex: Weather.units === "imperial" ? 1 : 0
                                            onActivated: ShellSettings.set("weather", "units", currentIndex === 1 ? "imperial" : "metric")
                                        }
                                    }
                                }
                                GoogleCalendarSection {
                                    objectName: "googleCalendarSection"
                                    Layout.fillWidth: true
                                }
                            }
    
                            SettingsSection {
                                visible: root.page === "sound"
                                Layout.fillWidth: true
                                QuickAudioControl { Layout.fillWidth: true; title: "Output volume"; node: root.speaker }
                                QuickAudioControl { Layout.fillWidth: true; title: "Microphone"; symbol: "mic"; node: root.microphone }
                                SettingsButton { text: "Manage audio devices"; enabled: root.systemInfo.pavucontrol ?? false; onClicked: Quickshell.execDetached(["pavucontrol"]) }
                            }
                            // Alvarium's own sounds, designed in System sounds.
                            SettingsSection {
                                visible: root.page === "sound"
                                Layout.fillWidth: true
                                UI.SettingsRow {
                                    title: "Touch sounds"
                                    description: "Buttons click and switches flip"
                                    UI.Switch { objectName: "controlSounds"; checked: SystemSounds.controls; onToggled: ShellSettings.set("sounds", "controls", checked) }
                                }
                                UI.SettingsRow {
                                    title: "Notification sounds"
                                    description: "A chime for each notification, quieter for low priority; none in Do Not Disturb"
                                    UI.Switch { objectName: "notificationSounds"; checked: SystemSounds.notifications; onToggled: ShellSettings.set("sounds", "notifications", checked) }
                                }
                                UI.SettingsRow {
                                    title: "Sound volume"
                                    description: Math.round(SystemSounds.volume * 100) + "% of the output volume"
                                    UI.Slider {
                                        objectName: "soundVolume"
                                        implicitWidth: Units.dp(190)
                                        from: 0.1; to: 1; stepSize: 0.05
                                        value: SystemSounds.volume
                                        Accessible.name: "Sound volume"
                                        onMoved: ShellSettings.set("sounds", "volume", Math.round(value * 100) / 100)
                                        onPressedChanged: if (!pressed) SystemSounds.play("button-pressed")
                                    }
                                }
                                SettingsButton { text: "Design the sounds"; onClicked: root.page = "sounds" }
                            }
                            // Sound Studio fills the page and scrolls itself. It loads when
                            // opened and stays while it has unsaved changes.
                            Loader {
                                id: soundStudio
                                objectName: "soundStudio"
                                visible: root.page === "sounds"
                                property bool unsaved: false
                                active: visible || unsaved
                                Layout.fillWidth: true
                                Layout.preferredHeight: scroll.availableHeight
                                sourceComponent: Component { Sound.SoundStudioView { onDirtyChanged: soundStudio.unsaved = dirty } }
                            }
                            DisplayMonitors {
                                objectName: "displayMonitors"
                                visible: root.page === "display"
                                active: window.visible && root.page === "display"
                            }
                            SettingsSection {
                                visible: root.page === "display"
                                Layout.fillWidth: true
                                QuickBrightnessControl { Layout.fillWidth: true; visible: window.visible && root.page === "display" }
                                SettingsRow {
                                    title: "Turn off screen after"
                                    description: IdleControl.keepAwake ? "Paused while keep awake is on."
                                        : "Time without input before the display sleeps. Playing video keeps it on."
                                    SettingsCombo {
                                        objectName: "screenOffDelay"
                                        Accessible.name: "Turn off screen after"
                                        readonly property var delays: [60, 120, 300, 600, 900, 1800, 3600, 0]
                                        model: ["1 minute", "2 minutes", "5 minutes", "10 minutes", "15 minutes", "30 minutes", "1 hour", "Never"]
                                        currentIndex: Math.max(0, delays.indexOf(IdleControl.screenOffDelay))
                                        onActivated: ShellSettings.set("idle", "screenOffDelay", delays[currentIndex])
                                    }
                                }
                                SettingsRow {
                                    title: "Lock after"
                                    description: "Time without input before the screen locks."
                                    SettingsCombo {
                                        objectName: "displayAutoLockDelay"
                                        Accessible.name: "Lock after"
                                        readonly property var delays: [60, 120, 300, 600, 900, 1800, 0]
                                        model: ["1 minute", "2 minutes", "5 minutes", "10 minutes", "15 minutes", "30 minutes", "Never"]
                                        currentIndex: Math.max(0, delays.indexOf(LockScreenStyle.autoLockDelay))
                                        onActivated: ShellSettings.set("lockscreen", "autoLockDelay", delays[currentIndex])
                                    }
                                }
                                SettingsRow {
                                    title: "Keep awake"
                                    description: "Stop the screen sleeping or locking until you turn this off. Shortcut: Super+Shift+A."
                                    UI.Switch {
                                        objectName: "keepAwake"
                                        checked: IdleControl.keepAwake
                                        Accessible.name: "Keep awake"
                                        onToggled: IdleControl.setKeepAwake(checked)
                                    }
                                }
                                UI.SettingsRow {
                                    title: "Motion style"
                                    description: "Standard retains the shell’s existing springs. Expressive adds more spatial bounce."
                                    UI.ComboBox {
                                        model: ["Standard", "Expressive"]
                                        currentIndex: Motion.scheme === "expressive" ? 1 : 0
                                        onActivated: index => ShellSettings.set("motion", "scheme", index === 1 ? "expressive" : "standard")
                                    }
                                }
                                UI.SettingsRow {
                                    title: "Reduce motion"
                                    description: "Use immediate transitions and pause decorative loading and aura motion."
                                    UI.Switch { checked: Motion.reducedMotion; onToggled: ShellSettings.set("motion", "reducedMotion", checked) }
                                }
                                UI.SettingsRow {
                                    title: "Text size"
                                    description: Math.round(Units.fontScale * 100) + "% · scales text independently of interface dimensions"
                                    UI.Sliders {
                                        Layout.preferredWidth: Units.dp(190)
                                        from: 0.8; to: 1.5; value: Units.fontScale
                                        onMoved: ShellSettings.set("typography", "fontScale", value)
                                    }
                                }
                                SettingsRow {
                                    title: "Night Light"
                                    description: NightLight.error || "Reduce blue light with warmer screen colors."
                                    UI.Switch {
                                        checked: NightLight.enabled
                                        enabled: NightLight.available
                                        Accessible.name: "Night Light"
                                        onToggled: ShellSettings.set("display", "enabled", checked)
                                    }
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    RowLayout {
                                        Layout.fillWidth: true
                                        UI.TypeText {
                                            Layout.fillWidth: true
                                            text: "Strength"
                                            typescale: Typography.label.large
                                            color: UI.Theme.onSurface
                                        }
                                        UI.TypeText {
                                            text: Math.round(NightLight.strength) + "% · " + NightLight.temperature + " K"
                                            typescale: Typography.label.small
                                            color: UI.Theme.onSurfaceVariant
                                        }
                                    }
                                    UI.Sliders {
                                        Layout.fillWidth: true
                                        size: UI.Sliders.Medium
                                        from: 0
                                        to: 100
                                        stepSize: 1
                                        value: NightLight.strength
                                        enabled: NightLight.available && NightLight.enabled
                                        insetIcon: "nightlight"
                                        showLabel: true
                                        Accessible.name: "Night Light strength"
                                        onMoved: ShellSettings.set("display", "strength", value)
                                    }
                                    RowLayout {
                                        Layout.fillWidth: true
                                        UI.TypeText { text: "Less warm"; typescale: Typography.label.small; color: UI.Theme.onSurfaceVariant }
                                        Item { Layout.fillWidth: true }
                                        UI.TypeText { text: "More warm"; typescale: Typography.label.small; color: UI.Theme.onSurfaceVariant }
                                    }
                                }
                            }
                            SettingsSection {
                                visible: root.page === "network"
                                Layout.fillWidth: true
                                SettingsRow {
                                    title: "Wi-Fi"
                                    description: Networking.wifiEnabled ? root.ssid : "Off"
                                    UI.Switch {
                                        checked: Networking.wifiEnabled
                                        enabled: Networking.wifiHardwareEnabled
                                        Accessible.name: "Wi-Fi"
                                        onToggled: Networking.wifiEnabled = checked
                                    }
                                }
                            }
                            SettingsSection {
                                visible:root.page==="devices"
                                Layout.fillWidth:true
                                SettingsRow {
                                    title: "Bluetooth"
                                    description: root.adapter ? root.adapter.enabled ? "On" : "Off" : "No Bluetooth adapter"
                                    UI.Switch {
                                        checked: root.adapter?.enabled ?? false
                                        enabled: root.adapter !== null
                                        Accessible.name: "Bluetooth"
                                        onToggled: root.adapter.enabled = checked
                                    }
                                }
                                Repeater {
                                    model: Bluetooth.devices.values.filter(device => device.connected)
                                    delegate: SettingsRow {
                                        required property var modelData
                                        title: modelData.name || modelData.deviceName
                                        description: modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "% battery" : "Connected"
                                        UI.MaterialIcon { icon: "bluetooth_connected"; iconSize: Units.dp(24); color: UI.Theme.primary }
                                    }
                                }
                                SettingsButton { text: "Manage Bluetooth devices"; enabled: root.systemInfo.blueman ?? false; onClicked: Quickshell.execDetached(["blueman-manager"]) }
                            }
                            SettingsSection {
                                visible:root.page==="storage"
                                Layout.fillWidth:true
                                SettingsRow {title:"Device storage";description:root.pages.find(item=>item.id==="storage").subtitle}
                            }
                            SettingsSection {
                                visible:["apps","notifications","modes","battery"].includes(root.page)
                                Layout.fillWidth:true
                                SettingsRow {title:root.pageTitle();description:root.pages.find(item=>item.id===root.page)?.subtitle || ""}
                                UI.TypeText {Layout.fillWidth:true;text:"Settings for this section will be added here.";typescale:Typography.body.medium;color:UI.Theme.onSurfaceVariant;wrapMode:Text.Wrap}
                            }
                            // System: like a phone's, where System update lives too.
                            SettingsSection {
                                objectName: "systemPage"
                                visible: root.page === "system"
                                Layout.fillWidth: true
                                onVisibleChanged: if (visible) updatePage.checkIfUnchecked()
                                SettingsRow {
                                    objectName: "systemUpdateRow"
                                    title: "System update"
                                    description: updatePage.summary
                                    UI.Button {
                                        objectName: "openSystemUpdate"
                                        variant: "tonal"
                                        symbol: "system_update"
                                        text: "Open"
                                        onClicked: { root.page = "update"; windowScaffold.showDetail(); }
                                    }
                                }
                                UI.TypeText {Layout.fillWidth:true;text:"Languages, gestures and time will be added here.";typescale:Typography.body.medium;color:UI.Theme.onSurfaceVariant;wrapMode:Text.Wrap}
                            }
                            ColumnLayout {
                                visible:root.page==="showcase"
                                Layout.fillWidth:true
                                spacing:Spacing.space200
                                UI.SettingsSection {
                                    Layout.fillWidth:true
                                    UI.SettingsRow {
                                        title:"QML component showcase"
                                        description:"Explore the components used throughout the Alvarium shell and apps."
                                        UI.Button {
                                            objectName:"openQmlShowcase"
                                            text:"Open showcase"
                                            onClicked:Quickshell.execDetached([root.script("component-showcase")])
                                        }
                                    }
                                }
                                UI.SettingsSection {
                                    Layout.fillWidth:true
                                    UI.SettingsRow {
                                        title:"CSS component showcase"
                                        description:"Explore Alvarium Web in your browser, including the settings and dashboard templates."
                                        UI.Button {
                                            objectName:"openWebShowcase"
                                            text:"Open web showcase"
                                            onClicked:Quickshell.execDetached([root.script("web-showcase")])
                                        }
                                    }
                                }
                            }
                            PalettePreview {
                                visible: root.page === "palette"
                                Layout.fillWidth: true
                            }
    
                            AccountsPage {
                                objectName: "accountsPage"
                                visible: root.page === "accounts"
                                Layout.fillWidth: true
                            }
                            UpdatePage {
                                id: updatePage
                                objectName: "updatePage"
                                visible: root.page === "update"
                                Layout.fillWidth: true
                            }
                            SettingsSection {
                                visible: root.page === "about"
                                Layout.fillWidth: true
                                SettingsRow { title: "Device"; description: root.systemInfo.hostname || "Loading…" }
                                SettingsRow { title: "Operating system"; description: root.systemInfo.os || "Linux" }
                                SettingsRow { title: "Kernel"; description: root.systemInfo.kernel || "" }
                                SettingsRow { title: "Architecture"; description: root.systemInfo.architecture || "" }
                                SettingsRow { title: "Desktop"; description: "Alvarium · Quickshell · Hyprland" }
                                SettingsButton { text: "Reset shell preferences"; onClicked: resetDialog.open() }
                            }
                        }
                    }
                    UI.ScrollBar {
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.rightMargin: Units.dp(1)
                        flickable: scroll.contentItem
                        visibility: "interact"
                        style: "standard"
                        accessibleName: "Settings page scroll bar"
                    }
                }
                UI.TypeText {
                    Layout.fillWidth: true
                    text: root.message || ShellSettings.status || (root.page === "sounds" ? "Sounds change when you save and build" : "Changes apply immediately")
                    color: UI.Theme.onSurfaceVariant
                    typescale: Typography.body.small
                    wrapMode: Text.WordWrap
                }
            }
        }
        Dialog {
            id: resetDialog
            anchors.centerIn: parent
            title: "Reset shell preferences?"
            modal: true
            standardButtons: Dialog.Ok | Dialog.Cancel
            onAccepted: ShellSettings.reset()
            UI.TypeText {
                text: "Restore the defaults from your shell configuration."
                color: UI.Theme.onSurface
                typescale: Typography.body.medium
            }
            background: Rectangle { color: UI.Theme.surfaceContainerHigh; radius: Units.md.sys.shape.corner.extraLarge }
        }
    }
}
