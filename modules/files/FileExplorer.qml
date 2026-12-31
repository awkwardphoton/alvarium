import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtCore as Core
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import "../.."
import "../../components" as UI

Scope {
    id: root
    readonly property string home: Quickshell.env("HOME")
    property string location: Quickshell.env("ALVARIUM_FILES_FOLDER") || "file://" + home
    Component.onCompleted: {ShellSettings.initialise(); folderTabs=[tabSnapshot()];}
    property string ipcTarget:"files"
    property bool auxiliaryWindow:false
    property var folderTabs:[]
    property int activeTab:0
    onActiveTabChanged: folderTabStrip.currentIndex=activeTab
    property var pendingTabView:null
    function tabSnapshot() {
        return {location:location,history:history.slice(),grid:grid,hidden:hiddenFiles,query:query,
            sortField:files.sortField,reversed:files.sortReversed,scroll:view.contentY,selected:view.currentIndex,selection:selectedUrls.slice()};
    }
    function folderTitle(url) {
        return url === "file://"+home ? "Home" : decodeURIComponent(url).split("/").filter(Boolean).pop() || "Computer";
    }
    function saveTab() {
        if (!folderTabs.length) return;
        const values=folderTabs.slice();values[activeTab]=tabSnapshot();folderTabs=values;
    }
    function loadTab(index) {
        activeTab=index;
        const tab=folderTabs[index];
        address.visible=false;search.close();contextMenu.close();
        history=tab.history.slice();grid=tab.grid;hiddenFiles=tab.hidden;
        files.sortField=tab.sortField;files.sortReversed=tab.reversed;
        location=tab.location;search.text=tab.query;message="";contextTarget=null;
        selectedUrls=tab.selection || [];
        pendingTabView={scroll:tab.scroll,selected:tab.selected};restoreTab.restart();
    }
    function selectTab(index, duringDrag) {
        if (index<0 || index>=folderTabs.length || index===activeTab) return;
        if (actions.busy || (activeFileDrag && !duringDrag)) {message="Finish the current file operation before switching tabs.";return;}
        saveTab();loadTab(index);
    }
    function newTab(url) {
        if (actions.busy || activeFileDrag) return;
        saveTab();
        const tab=tabSnapshot();tab.location=(url || location).toString();tab.history=[];tab.query="";tab.scroll=0;tab.selected=-1;tab.selection=[];
        folderTabs=folderTabs.concat([tab]);loadTab(folderTabs.length-1);
    }
    function closeTab() {
        if (actions.busy || activeFileDrag) return;
        if (folderTabs.length===1) {window.close();return;}
        const values=folderTabs.slice();values.splice(activeTab,1);folderTabs=values;
        loadTab(Math.min(activeTab,values.length-1));
    }
    function openNewWindow(url) {
        const component=Qt.createComponent("FileExplorer.qml");
        if (component.status!==Component.Ready) {message=component.errorString();return null;}
        const instance=component.createObject(root,{location:(url || location).toString(),auxiliaryWindow:true,
            ipcTarget:"files-window-"+Date.now()+"-"+Math.floor(Math.random()*1000000)});
        if (!instance) message=component.errorString();
        return instance;
    }
    Timer {
        id:restoreTab;interval:Motion.durationShort1
        onTriggered: {
            if (!root.pendingTabView) return;
            if (files.status===FolderListModel.Loading || (root.searching && recursiveSearch.busy)) {restart();return;}
            const state=root.pendingTabView;root.pendingTabView=null;
            view.currentIndex=state.selected<root.entryCount ? state.selected : -1;
            view.contentY=Math.max(view.originY,Math.min(view.originY+Math.max(0,view.contentHeight-view.height),state.scroll));
            view.forceActiveFocus();
        }
    }
    Thumbnails {id:thumbnails}
    onLocationChanged:{thumbnails.reset();selectedUrls=[];}
    readonly property alias fileWindow: window
    readonly property alias fileModel: files
    readonly property alias fileContextMenu: contextMenu
    Timer {id:dropRefresh;interval:Motion.duration(Motion.durationLong4);onTriggered:root.refresh()}
    Timer {id:unpinDelay;property string path:"";interval:Motion.duration(Motion.durationLong4);onTriggered:root.removePlace(path)}
    readonly property var activeFileDrag:fileDragSession.active ? fileDragSession : null
    readonly property bool draggingPlace:fileDragSession.active && !!fileDragSession.bookmarkPath
    property int hoveredDragTab:-1
    Timer {
        id:tabDragHover;interval:Motion.durationMedium4
        onTriggered: {
            const index=root.hoveredDragTab;root.hoveredDragTab=-1;
            if(index>=0 && !root.draggingPlace)root.selectTab(index,true);
        }
    }
    function removePlace(path) {
        savePlaces(places.filter(place => place.path !== path));
        message = "Place unpinned. The folder has not been changed.";
    }
    function receiveFiles(drop, folder) {
        if ((!drop.hasUrls && !drop.source?.uri) || actions.busy) { drop.accepted = false; return; }
        const urls = drop.source?.uris?.length ? drop.source.uris.slice() : drop.source?.uri ? [drop.source.uri] : Array.from(drop.urls, url => url.toString());
        const moving = drop.proposedAction === Qt.MoveAction;
        runAction("drop", {folder:folder, urls:urls, cut:moving});
        drop.accept(moving ? Qt.MoveAction : Qt.CopyAction);
    }
    property var selectedUrls:[]
    function entryAt(index) {
        if(index<0 || index>=entryCount)return null;
        if(searching)return recursiveSearch.entries[index];
        return {fileUrl:files.get(index,"fileUrl").toString(),fileName:files.get(index,"fileName"),fileIsDir:files.isFolder(index)};
    }
    function selectEntry(index,modifiers,rightClick) {
        const entry=entryAt(index);if(!entry)return;
        const url=entry.fileUrl.toString();
        if(rightClick && selectedUrls.includes(url)) {}
        else if(!rightClick && (modifiers & Qt.ControlModifier))selectedUrls=selectedUrls.includes(url) ? selectedUrls.filter(value=>value!==url) : selectedUrls.concat([url]);
        else selectedUrls=[url];
        view.currentIndex=index;view.forceActiveFocus();
    }
    function selectedEntries() {
        const wanted=new Set(selectedUrls),result=[];
        for(let index=0;index<entryCount;index++) {const entry=entryAt(index);if(wanted.has(entry.fileUrl.toString()))result.push(entry);}
        return result;
    }
    function selectAll() {const urls=[];for(let index=0;index<entryCount;index++)urls.push(entryAt(index).fileUrl.toString());selectedUrls=urls;}
    function trashSelection() {const urls=selectedEntries().map(entry=>entry.fileUrl.toString());if(urls.length)runAction("trash-many",{urls:urls});}
    property string message: ""
    property var contextTarget: null
    property var clipboardUrls: []
    property bool clipboardCut: false
    property var details: ({})
    readonly property var defaultPlaces: [
        {name:"Home",icon:"home",path:home}, {name:"Downloads",icon:"download",path:home+"/Downloads"},
        {name:"Documents",icon:"description",path:home+"/Documents"}, {name:"Pictures",icon:"image",path:home+"/Pictures"},
        {name:"Music",icon:"music_note",path:home+"/Music"}, {name:"Videos",icon:"movie",path:home+"/Videos"}
    ]
    readonly property var places: { try { const value = JSON.parse(preferences.placesJson); return Array.isArray(value) ? value : defaultPlaces; } catch (error) { return defaultPlaces; } }
    Core.Settings {
        id: preferences
        location: "file://" + (Quickshell.env("ALVARIUM_FILES_PREFERENCES") || root.home + "/.config/alvarium/files-preferences.ini")
        category: "Files"
        property string placesJson: ""
    }
    function savePlaces(values) { preferences.placesJson = JSON.stringify(values); }
    function movePlace(index, offset) {
        const values = places.slice(), next = index + offset;
        if (next < 0 || next >= values.length) return;
        const value = values.splice(index,1)[0]; values.splice(next,0,value); savePlaces(values);
    }
    function editPlace(index) {
        placeDialog.editingIndex = index;
        const value = index >= 0 ? places[index] : {name:"",path:decodeURIComponent(location.replace(/^file:\/\//,"")),icon:"folder"};
        placeName.text = value.name; placePath.text = value.path; placeIcon.text = value.icon;
        placeDialog.open();
    }
    function runAction(operation, request) {
        if (!actions.run(operation, request)) message = "Wait for the current file operation to finish.";
    }
    function refresh() {
        files.folder = "";
        Qt.callLater(() => files.folder = Qt.binding(() => root.location));
        if (searching) recursiveSearch.refresh();
    }
    function editLocation() {
        address.visible = true; address.text = decodeURIComponent(location.replace(/^file:\/\//,""));
        address.forceActiveFocus(); address.selectAll();
    }
    function selectedEntry() {
        const current=entryAt(view.currentIndex);
        if(current && (!selectedUrls.length || selectedUrls.includes(current.fileUrl.toString())))return current;
        return selectedEntries()[0] || null;
    }
    function showContext(origin, x, y, entry) {
        contextTarget = entry; details = ({});
        if (entry) inspection.run("inspect", {url:entry.fileUrl});
        const point = origin.mapToItem(window.contentItem,x,y);
        contextMenu.popup(window.contentItem,point.x,point.y);
    }
    function copyEntry(cut) {
        const entries = selectedEntries(); if (!entries.length) return;
        clipboardUrls = entries.map(entry=>entry.fileUrl.toString()); clipboardCut = cut;
        runAction("clipboard",{urls:clipboardUrls});
    }
    function paste(folder) { runAction("paste",{folder:folder || location,urls:clipboardUrls,cut:clipboardCut}); }
    function nameEntry(operation) {
        const entry = contextTarget || selectedEntry();
        nameDialog.operation = operation; nameDialog.sourceUrl = entry?.fileUrl || "";
        newName.text = operation === "rename" ? entry?.fileName || "" : "";
        nameDialog.open(); newName.forceActiveFocus(); newName.selectAll();
    }
    FileActions {
        id: inspection
        onFinished: (operation, request, result) => { if (request.url !== root.contextTarget?.fileUrl) return; if (result.ok) root.details = result; else root.message = result.error; }
    }
    FileActions {
        id: actions
        onFinished: (operation, request, result) => {
            if (!result.ok) { root.message = result.error; return; }
            root.message = result.message || "";
            if(result.moved || operation==="trash-many" || operation==="trash")root.selectedUrls=[];
            else if(operation==="rename" && result.url)root.selectedUrls=[result.url];
            if (operation === "pin-folders") {
                const values = root.places.slice();
                for (const place of result.places) if (!values.some(value => value.path === place.path)) values.push(place);
                root.savePlaces(values); root.message = "Folder pinned to sidebar.";
            } else if (operation === "resolve") {
                if (request.purpose === "place") {
                    const values = root.places.slice();
                    const item = {name:request.name, path:result.path, icon:request.icon || "folder"};
                    if (request.index >= 0) values[request.index] = item; else values.push(item);
                    root.savePlaces(values); placeDialog.close();
                } else { root.navigate(result.url); address.visible = false; view.forceActiveFocus(); }
            } else if (operation === "drop" || operation === "paste" || operation === "rename" || operation === "duplicate" || operation === "trash" || operation === "trash-many" || operation.startsWith("new-")) {
                if (result.moved) { root.clipboardCut = false; root.clipboardUrls = []; }
                nameDialog.close(); if(operation === "drop") dropRefresh.restart(); else root.refresh();
            }
        }
    }
    property var history: []
    property bool grid: false
    property bool hiddenFiles: false
    onHiddenFilesChanged:selectedUrls=[]
    property string query: ""
    onQueryChanged:selectedUrls=[]
    readonly property bool searching: query.trim().length > 0
    readonly property int entryCount: searching ? recursiveSearch.model.count : files.count
    RecursiveSearch {
        id: recursiveSearch
        folder: root.location; query: root.query; hidden: root.hiddenFiles
        sortBy: files.sortField === FolderListModel.Time ? "modified" : files.sortField === FolderListModel.Size ? "size" : files.sortField === FolderListModel.Type ? "type" : "name"
        reverse: files.sortReversed
    }
    readonly property bool sortDescending: [FolderListModel.Time, FolderListModel.Size].includes(files.sortField) ? !files.sortReversed : files.sortReversed
    function sortColumn(field) {
        if (files.sortField === field) files.sortReversed = !files.sortReversed;
        else { files.sortField = field; files.sortReversed = false; }
    }
    function typeLabel(name, directory) {
        if (directory) return "Folder";
        const dot = name.lastIndexOf(".");
        return dot > 0 && dot < name.length - 1 ? name.slice(dot + 1).toUpperCase() + " file" : "File";
    }
    function navigate(url) {
        if (url.toString() === location) return;
        pendingTabView=null;
        history = history.concat([location]);
        location = url.toString();
        search.clear();
    }
    function back() {
        if (!history.length) return;
        const next = history.slice();
        location = next.pop();
        history = next;
        search.clear();
    }
    function openEntry(url, directory) {
        if (directory) navigate(url);
        else Qt.openUrlExternally(url);
    }
    function sizeLabel(bytes) {
        if (bytes < 1024) return bytes + " B";
        if (bytes < 1048576) return (bytes / 1024).toFixed(1) + " KB";
        if (bytes < 1073741824) return (bytes / 1048576).toFixed(1) + " MB";
        return (bytes / 1073741824).toFixed(1) + " GB";
    }
    IpcHandler {
        target: root.ipcTarget
        function open(folder: string): void {
            if (folder) root.navigate(folder);
            window.show(); window.raise(); window.requestActivate();
        }
        function newWindow(folder: string): void {root.openNewWindow(folder);}
        function newTab(folder: string): void {root.newTab(folder);}
        function editPath(): void { root.editLocation(); }
        function contextAt(x: int, y: int): void { root.showContext(view,x,y,root.selectedEntry()); }
        function capture(path: string): void { mainLayout.grabToImage(result => result.saveToFile(path)); }
        function searchFor(query: string): void { search.text = query; search.open(); }
        function sortBy(column: string): void {
            const fields = {name:FolderListModel.Name, type:FolderListModel.Type, size:FolderListModel.Size, modified:FolderListModel.Time};
            if (column in fields) root.sortColumn(fields[column]);
        }
        function status(): string {
            const names = [];
            const model = root.searching ? recursiveSearch.model : files;
            for (let i = 0; i < Math.min(10, root.entryCount); ++i) names.push(root.searching ? model.get(i).fileName : files.get(i,"fileName"));
            return JSON.stringify({folder:root.location, query:root.query, sortField:files.sortField, descending:root.sortDescending, busy:root.searching ? recursiveSearch.busy : files.status === FolderListModel.Loading, entries:names});
        }
    }
    FolderListModel {
        id: files
        folder: root.location
        showDotAndDotDot: false
        showHidden: root.hiddenFiles
        sortField: FolderListModel.Name
        sortReversed: false
        showDirsFirst: true
        nameFilters: ["*"]
        caseSensitive: false
    }
    ApplicationWindow {
        id: window
        visible: true
        onClosing: if(root.auxiliaryWindow) Qt.callLater(() => root.destroy())
        title: root.auxiliaryWindow ? root.folderTitle(root.location)+" — Alvarium Files" : "Alvarium Files"
        width: 1180; height: 760
        minimumWidth: 760; minimumHeight: 480
        color: UI.Theme.surfaceContainerLow
        font: Typography.body.medium.font
        palette.text: UI.Theme.onSurface
        palette.windowText: UI.Theme.onSurface
        palette.base: UI.Theme.surfaceContainerHigh
        palette.button: UI.Theme.surfaceContainerHigh
        palette.buttonText: UI.Theme.onSurface
        palette.highlight: UI.Theme.secondaryContainer
        palette.highlightedText: UI.Theme.onSecondaryContainer
        Shortcut {sequence:"Ctrl+T";onActivated:root.newTab(root.location)}
        Shortcut {sequence:"Ctrl+W";onActivated:root.closeTab()}
        Shortcut {sequence:"Ctrl+N";onActivated:root.openNewWindow(root.location)}
        Shortcut {sequence:"Ctrl+Tab";onActivated:root.selectTab((root.activeTab+1)%root.folderTabs.length)}
        Shortcut {sequence:"Ctrl+Shift+Tab";onActivated:root.selectTab((root.activeTab+root.folderTabs.length-1)%root.folderTabs.length)}
        Shortcut {sequence:"Escape";enabled:!root.activeFileDrag && view.activeFocus && (root.selectedUrls.length>0 || selectionBox.selecting);onActivated:{selectionBox.selecting=false;root.selectedUrls=[];}}
        Shortcut {sequence:"Escape";enabled:!!root.activeFileDrag;onActivated:root.activeFileDrag.cancelDrag()}
        Shortcut { sequence: "Alt+Left"; onActivated: root.back() }
        Shortcut { sequence: "Alt+Up"; onActivated: root.navigate(files.parentFolder) }
        Shortcut { sequence: "Ctrl+H"; onActivated: root.hiddenFiles = !root.hiddenFiles }
        Shortcut { sequence: "Ctrl+F"; onActivated: search.open() }
        Shortcut { sequence: "Ctrl+L"; onActivated: root.editLocation() }
        Shortcut { sequence: "F5"; onActivated: root.refresh() }
        Shortcut { sequence: "Ctrl+Shift+N"; enabled: !actions.busy; onActivated: { root.contextTarget = null; root.nameEntry("new-folder"); } }
        Shortcut { sequence: "F2"; enabled: view.activeFocus && root.selectedUrls.length===1 && !actions.busy; onActivated: { root.contextTarget = root.selectedEntry(); if (root.contextTarget) root.nameEntry("rename"); } }
        Shortcut { sequence: "Delete"; enabled: view.activeFocus && !actions.busy; onActivated: root.trashSelection() }
        Shortcut {sequence:"Ctrl+A";enabled:view.activeFocus;onActivated:root.selectAll()}
        Shortcut { sequence: "Ctrl+C"; enabled: view.activeFocus; onActivated: root.copyEntry(false) }
        Shortcut { sequence: "Ctrl+X"; enabled: view.activeFocus; onActivated: root.copyEntry(true) }
        Shortcut { sequence: "Ctrl+V"; enabled: view.activeFocus && !actions.busy; onActivated: root.paste(root.location) }
        FileDragSession {id:fileDragSession;anchors.fill:parent;z:1000}
        DropArea {
            x:mainLayout.x+sidebar.x; y:mainLayout.y+sidebar.y
            width:sidebar.width; height:sidebar.height; z:50
            keys:["text/uri-list"]
            onDropped: drop => {
                if ((!drop.hasUrls && !drop.source?.uri) || actions.busy) {drop.accepted=false;return;}
                root.runAction("pin-folders",{urls:drop.source?.uris?.length ? drop.source.uris.slice() : drop.source?.uri ? [drop.source.uri] : Array.from(drop.urls,url=>url.toString())});
                drop.accept(Qt.CopyAction);
            }
            Rectangle {anchors.fill:parent;visible:parent.containsDrag;color:"transparent";radius:Units.dp(12);border.width:Units.dp(2);border.color:UI.Theme.primary}
        }
        UI.Menu {
            id: contextMenu
            UI.MenuItem {text:"Open in new tab";leadingIcon:"tab";visible:(!root.contextTarget || root.contextTarget.fileIsDir) && root.selectedUrls.length<=1;enabled:!actions.busy;onTriggered:root.newTab(root.contextTarget?.fileUrl || root.location)}
            UI.MenuItem {text:"Open in new window";leadingIcon:"open_in_new";visible:(!root.contextTarget || root.contextTarget.fileIsDir) && root.selectedUrls.length<=1;onTriggered:root.openNewWindow(root.contextTarget?.fileUrl || root.location)}
            UI.MenuItem { text: "Open"; leadingIcon: "open_in_new"; visible: !!root.contextTarget && root.selectedUrls.length<=1; onTriggered: root.openEntry(root.contextTarget.fileUrl,root.contextTarget.fileIsDir) }
            UI.Menu {
                id: openWithMenu
                title: "Open with"; visible: !!root.contextTarget && !root.contextTarget.fileIsDir && root.selectedUrls.length<=1
                Instantiator {
                    model: root.details.apps || []
                    delegate: UI.MenuItem {
                        required property var modelData
                        text: modelData.name
                        onTriggered: root.runAction("open-with",{url:root.contextTarget.fileUrl,appId:modelData.id})
                    }
                    onObjectAdded: (index, object) => openWithMenu.insertItem(index,object)
                    onObjectRemoved: (index, object) => openWithMenu.removeItem(object)
                }
                UI.MenuItem { text: inspection.busy ? "Finding applications…" : "No compatible applications"; visible: !(root.details.apps || []).length; enabled: false }
            }
            UI.MenuSeparator { visible: !!root.contextTarget }
            UI.MenuItem { text: "Cut"; leadingIcon: "content_cut"; trailingText: "Ctrl+X"; visible: !!root.contextTarget; enabled: !actions.busy; onTriggered: root.copyEntry(true) }
            UI.MenuItem { text: "Copy"; leadingIcon: "content_copy"; trailingText: "Ctrl+C"; visible: !!root.contextTarget; enabled: !actions.busy; onTriggered: root.copyEntry(false) }
            UI.MenuItem { text: root.contextTarget?.fileIsDir ? "Paste into folder" : "Paste"; leadingIcon: "content_paste"; trailingText: "Ctrl+V"; enabled: !actions.busy; onTriggered: root.paste(root.contextTarget?.fileIsDir ? root.contextTarget.fileUrl : root.location) }
            UI.MenuItem { text: root.selectedUrls.length>1 ? "Copy paths" : "Copy path"; leadingIcon: "link"; onTriggered: Quickshell.clipboardText = (root.selectedUrls.length ? root.selectedUrls : [root.location]).map(url=>decodeURIComponent(url.replace(/^file:\/\//,""))).join("\n") }
            UI.MenuSeparator {}
            UI.MenuItem { text: "New folder"; leadingIcon: "create_new_folder"; trailingText: "Ctrl+Shift+N"; enabled: !actions.busy; onTriggered: root.nameEntry("new-folder") }
            UI.MenuItem { text: "New file"; leadingIcon: "note_add"; enabled: !actions.busy; onTriggered: root.nameEntry("new-file") }
            UI.MenuItem { text: "Rename"; leadingIcon: "edit"; trailingText: "F2"; visible: !!root.contextTarget && root.selectedUrls.length<=1; enabled: !actions.busy; onTriggered: root.nameEntry("rename") }
            UI.MenuItem { text: "Duplicate"; leadingIcon: "file_copy"; visible: !!root.contextTarget && root.selectedUrls.length<=1; enabled: !actions.busy; onTriggered: root.runAction("duplicate",{url:root.contextTarget.fileUrl}) }
            UI.MenuItem {
                text: "Add to sidebar"; leadingIcon: "bookmark_add"; visible: !!root.contextTarget?.fileIsDir && root.selectedUrls.length<=1
                onTriggered: { root.editPlace(-1); placeName.text = root.contextTarget.fileName; placePath.text = decodeURIComponent(root.contextTarget.fileUrl.replace(/^file:\/\//,"")); }
            }
            UI.MenuItem { text: "Move to Trash"; leadingIcon: "delete"; trailingText: "Delete"; visible: !!root.contextTarget; enabled: !actions.busy; onTriggered: root.trashSelection() }
            UI.MenuSeparator {}
            UI.MenuItem { text: "Refresh"; leadingIcon: "refresh"; trailingText: "F5"; onTriggered: root.refresh() }
            UI.MenuItem { text: "Show hidden files"; leadingIcon: "visibility"; checkable: true; checked: root.hiddenFiles; onTriggered: root.hiddenFiles = checked }
            UI.MenuItem {
                text: "Properties"; leadingIcon: "info"; visible:root.selectedUrls.length<=1
                onTriggered: {
                    if (!root.contextTarget) { root.contextTarget = {fileUrl:root.location}; inspection.run("inspect",{url:root.location}); }
                    propertiesDialog.open();
                }
            }
        }
        UI.Menu {
            id: sidebarMenu
            property int placeIndex: -1
            UI.MenuItem {text:"Open in new tab";leadingIcon:"tab";onTriggered:root.newTab("file://"+root.places[sidebarMenu.placeIndex].path.split("/").map(encodeURIComponent).join("/"))}
            UI.MenuItem {text:"Open in new window";leadingIcon:"open_in_new";onTriggered:root.openNewWindow("file://"+root.places[sidebarMenu.placeIndex].path.split("/").map(encodeURIComponent).join("/"))}
            UI.MenuItem { text: "Edit place"; leadingIcon: "edit"; onTriggered: root.editPlace(sidebarMenu.placeIndex) }
            UI.MenuItem { text: "Move up"; leadingIcon: "arrow_upward"; enabled: sidebarMenu.placeIndex > 0; onTriggered: root.movePlace(sidebarMenu.placeIndex,-1) }
            UI.MenuItem { text: "Move down"; leadingIcon: "arrow_downward"; enabled: sidebarMenu.placeIndex < root.places.length - 1; onTriggered: root.movePlace(sidebarMenu.placeIndex,1) }
            UI.MenuItem { text: "Remove from sidebar"; leadingIcon: "bookmark_remove"; onTriggered: root.savePlaces(root.places.filter((place,index) => index !== sidebarMenu.placeIndex)) }
            UI.MenuSeparator {}
            UI.MenuItem { text: "Add place"; leadingIcon: "add"; onTriggered: root.editPlace(-1) }
            UI.MenuItem { text: "Restore default places"; leadingIcon: "restart_alt"; onTriggered: root.savePlaces(root.defaultPlaces) }
        }
        Dialog {
            id: nameDialog
            property string operation: ""
            property string sourceUrl: ""
            parent: Overlay.overlay; anchors.centerIn: parent
            width: Math.min(Units.dp(420),parent.width - Units.dp(24))
            title: operation === "rename" ? "Rename" : operation === "new-folder" ? "New folder" : "New file"
            modal: true; focus: true; padding: Spacing.space200
            closePolicy: actions.busy ? Popup.NoAutoClose : Popup.CloseOnEscape
            background: Rectangle { radius: Units.md.sys.shape.corner.medium; color: UI.Theme.surfaceContainerHigh }
            contentItem: ColumnLayout {
                UI.TextField { id: newName; Layout.fillWidth: true; Accessible.name: "Name"; enabled: !actions.busy; onAccepted: if (text.trim()) root.runAction(nameDialog.operation,{name:text,url:nameDialog.sourceUrl,folder:root.location}) }
                Label { visible: !!root.message; text: root.message; Layout.fillWidth: true; wrapMode: Text.Wrap; color: UI.Theme.onSurfaceVariant; font: Typography.body.small.font }
                RowLayout {
                    UI.Button { text: "Cancel"; enabled: !actions.busy; onClicked: nameDialog.close() }
                    UI.Button { text: "Save"; enabled: !actions.busy && !!newName.text.trim(); onClicked: root.runAction(nameDialog.operation,{name:newName.text,url:nameDialog.sourceUrl,folder:root.location}) }
                }
            }
        }
        Dialog {
            id: placeDialog
            property int editingIndex: -1
            parent: Overlay.overlay; anchors.centerIn: parent
            width: Math.min(Units.dp(480),parent.width - Units.dp(24))
            title: editingIndex < 0 ? "Add sidebar place" : "Edit sidebar place"
            modal: true; focus: true; padding: Spacing.space200
            background: Rectangle { radius: Units.md.sys.shape.corner.medium; color: UI.Theme.surfaceContainerHigh }
            contentItem: ColumnLayout {
                UI.TextField { id: placeName; Layout.fillWidth: true; placeholderText: "Name"; Accessible.name: "Place name" }
                UI.TextField { id: placePath; Layout.fillWidth: true; placeholderText: "Folder path"; Accessible.name: "Place folder" }
                UI.TextField { id: placeIcon; Layout.fillWidth: true; placeholderText: "Material icon name"; Accessible.name: "Place icon" }
                Label { visible: !!root.message; text: root.message; Layout.fillWidth: true; wrapMode: Text.Wrap; color: UI.Theme.onSurfaceVariant; font: Typography.body.small.font }
                RowLayout {
                    UI.Button { text: "Cancel"; enabled: !actions.busy; onClicked: placeDialog.close() }
                    UI.Button { text: "Save"; enabled: !actions.busy && !!placeName.text.trim() && !!placePath.text.trim(); onClicked: root.runAction("resolve",{purpose:"place",index:placeDialog.editingIndex,name:placeName.text.trim(),icon:placeIcon.text.trim(),value:placePath.text,base:root.location}) }
                }
            }
        }
        Dialog {
            id: propertiesDialog
            parent: Overlay.overlay; anchors.centerIn: parent
            width: Math.min(Units.dp(520),parent.width - Units.dp(24))
            title: "Properties"; modal: true; focus: true; padding: Spacing.space200
            background: Rectangle { radius: Units.md.sys.shape.corner.medium; color: UI.Theme.surfaceContainerHigh }
            contentItem: ColumnLayout {
                UI.LoadingIndicator { visible: inspection.busy; running: visible; Layout.alignment: Qt.AlignHCenter }
                Label { Layout.fillWidth: true; text: root.details.name || ""; color: UI.Theme.onSurface; font: Typography.title.medium.font; wrapMode: Text.Wrap }
                Label { Layout.fillWidth: true; text: root.details.path || ""; color: UI.Theme.onSurfaceVariant; font: Typography.body.medium.font; wrapMode: Text.Wrap }
                Label { Layout.fillWidth: true; text: root.details.type ? root.details.type + " · " + root.sizeLabel(root.details.size) + "\nModified: " + root.details.modified + "\nPermissions: " + root.details.permissions + "\nOwner: " + root.details.owner : ""; color: UI.Theme.onSurfaceVariant; font: Typography.body.medium.font; wrapMode: Text.Wrap }
                UI.Button { text: "Close"; onClicked: propertiesDialog.close() }
            }
        }
        RowLayout {
            id: mainLayout
            anchors.fill: parent
            anchors.margins: 12
            spacing: 12
            ColumnLayout {
                id: sidebar
                Layout.preferredWidth: Units.dp(210)
                Layout.minimumWidth: Units.dp(210)
                Layout.maximumWidth: Units.dp(210)
                Layout.fillHeight: true
                spacing: 4
                Label { text: "Files"; color: UI.Theme.onSurface; font: Typography.headline.small.font; padding: 16; Layout.bottomMargin: 14 }
                Item {
                    Layout.fillWidth: true; Layout.fillHeight: true
                    ScrollView {
                        id: placesScroll
                        anchors.fill: parent; clip: true
                        contentWidth: availableWidth
                        ScrollBar.vertical.policy: ScrollBar.AlwaysOff
                        ColumnLayout {
                            width: placesScroll.availableWidth
                            spacing: Spacing.space50
                Repeater {
                    model: root.places
                    delegate: Button {
                        id: place
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        implicitHeight: 48
                        opacity:placeDrag.lifted ? 0.4 : 1
                        Behavior on opacity {NumberAnimation {duration:Motion.duration(Motion.durationShort3);easing.type:Easing.BezierSpline;easing.bezierCurve:Motion.easingFastEffects}}
                        leftPadding: 18
                        onClicked: root.runAction("resolve",{value:modelData.path,base:root.location})
                        MouseArea {
                            anchors.fill: parent; acceptedButtons: Qt.RightButton
                            onClicked: event => { sidebarMenu.placeIndex = place.index; sidebarMenu.popup(place,event.x,event.y); }
                        }
                        FileDragArea {
                            id:placeDrag
                            anchors.fill:parent; session:fileDragSession; bookmarkPath:place.modelData.path; label:place.modelData.name
                            onClickedEntry: event => {
                                if (event.button === Qt.RightButton) { sidebarMenu.placeIndex=place.index; sidebarMenu.popup(place,event.x,event.y); }
                                else root.runAction("resolve",{value:place.modelData.path,base:root.location});
                            }
                        }
                        background: Rectangle { radius: Units.md.sys.shape.corner.extraLarge; color: root.location === "file://" + place.modelData.path ? UI.Theme.secondaryContainer : place.hovered ? UI.Theme.surfaceContainerHigh : "transparent" }
                        contentItem: RowLayout {
                            spacing: 16
                            UI.MaterialIcon { icon: place.modelData.icon; color: UI.Theme.onSurfaceVariant; iconSize: 22 }
                            Label { text: place.modelData.name; color: UI.Theme.onSurface; Layout.fillWidth: true }
                        }
                    }
                }
                        }
                    }
                    UI.ScrollBar { anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: parent.bottom; flickable: placesScroll.contentItem }
                }
                DropArea {
                    Layout.fillWidth:true; Layout.preferredHeight:Units.dp(48)
                    keys:["text/uri-list"]
                    onDropped: drop => {
                        if ((drop.hasUrls || drop.source?.uri) && !actions.busy) {
                            root.runAction("pin-folders", {urls:drop.source?.uris?.length ? drop.source.uris.slice() : drop.source?.uri ? [drop.source.uri] : Array.from(drop.urls, url => url.toString())});
                            drop.accept(Qt.CopyAction);
                        } else drop.accepted=false;
                    }
                    Rectangle {anchors.fill:parent;radius:Units.dp(12);color:parent.containsDrag ? UI.Theme.secondaryContainer : UI.Theme.surfaceContainerLow
                        Label {anchors.centerIn:parent;text:"Drop folders to pin";font:Typography.label.medium.font;color:UI.Theme.onSurfaceVariant}
                    }
                }
                UI.Button { text: "Add place"; Layout.fillWidth: true; onClicked: root.editPlace(-1) }
                Rectangle { Layout.fillWidth: true; Layout.margins: 16; height: 1; color: UI.Theme.outlineVariant }
                Button { text: "Computer"; Layout.fillWidth: true; flat: true; onClicked: root.navigate("file:///") }
                Label { text: "Alvarium Files"; color: UI.Theme.onSurfaceVariant; padding: 16; font: Typography.label.medium.font }
            }
            Rectangle {
                Layout.fillWidth: true; Layout.fillHeight: true
                Layout.minimumWidth: 0
                color: UI.Theme.surface
                radius: Units.md.sys.shape.corner.largeIncreased
                DropArea {
                    anchors.fill:parent
                    enabled:root.draggingPlace
                    keys:["application/x-alvarium-place"]
                    onDropped: drop => { unpinDelay.path=drop.source?.bookmarkPath || drop.getDataAsString("application/x-alvarium-place"); unpinDelay.restart(); drop.accept(Qt.LinkAction); }
                    Rectangle {anchors.fill:parent;color:UI.Theme.secondaryContainer;opacity:0.9;visible:parent.containsDrag;radius:Units.dp(28)
                        Label {anchors.centerIn:parent;text:"Release to unpin folder";color:UI.Theme.onSecondaryContainer}
                    }
                    z:100
                }
                ColumnLayout {
                    anchors.fill: parent
                    spacing: 0
                    RowLayout {
                        Layout.fillWidth:true;Layout.leftMargin:Units.dp(12);Layout.rightMargin:Units.dp(12)
                        UI.Tabs {
                            id:folderTabStrip
                            objectName:"folderTabs"
                            Layout.fillWidth:true;scrollable:true;variant:"secondary"
                            enabled:!actions.busy
                            dragKeys:["text/uri-list"]
                            onDragEntered: (index,drag) => {
                                if(root.draggingPlace || (!drag.hasUrls && !drag.source?.uri)) {drag.accepted=false;return;}
                                if(index!==root.activeTab) {root.hoveredDragTab=index;tabDragHover.restart();}
                            }
                            onDragExited: index => {if(root.hoveredDragTab===index) {root.hoveredDragTab=-1;tabDragHover.stop();}}
                            tabs:root.folderTabs.map((tab,index)=>({text:root.folderTitle(index===root.activeTab ? root.location : tab.location)}))
                            currentIndex:root.activeTab
                            onActivated: index => {root.selectTab(index);currentIndex=root.activeTab;}
                        }
                        UI.AppBarIconButton {objectName:"newFolderTab";symbol:"add";accessibleName:"New tab";enabled:!actions.busy;onClicked:root.newTab(root.location)}
                        UI.AppBarIconButton {objectName:"closeFolderTab";symbol:"close";accessibleName:"Close current tab";enabled:!actions.busy;onClicked:root.closeTab()}
                    }
                    RowLayout {
                        Layout.fillWidth: true; Layout.margins: 16
                        UI.AppBarIconButton { symbol: "arrow_back"; accessibleName: "Back"; enabled: root.history.length > 0; onClicked: root.back() }
                        UI.AppBarIconButton { symbol: "arrow_upward"; accessibleName: "Parent folder"; enabled: root.location !== "file:///"; onClicked: root.navigate(files.parentFolder) }
                        Label {
                            Layout.fillWidth: true
                            text: root.location === "file://" + root.home ? "Home" : decodeURIComponent(root.location).split("/").filter(Boolean).pop() || "Computer"
                            font: Typography.title.large.font
                            color: UI.Theme.onSurface; elide: Text.ElideMiddle
                        }
                        UI.Search {
                            id: search
                            Layout.preferredWidth: Units.dp(360)
                            Layout.minimumWidth: Units.dp(160)
                            compact: true
                            containedResultIcons: true
                            busy: root.searching && recursiveSearch.busy
                            placeholderText: "Search this folder"
                            filterSuggestions: false
                            statusText: root.searching ? recursiveSearch.busy ? "Searching subfolders…" : recursiveSearch.error || (recursiveSearch.truncated ? "Showing the first 500 matches. Refine your search." : recursiveSearch.skipped ? "Some folders could not be searched." : recursiveSearch.entries.length ? "" : "No matching files" ) : "Type to search this folder and its subfolders"
                            suggestions: root.searching
                                ? recursiveSearch.entries.map(entry => ({text:entry.fileName, supportingText:entry.relativePath, icon:entry.fileIsDir ? "folder" : "draft", url:entry.fileUrl, directory:entry.fileIsDir}))
                                : []
                            onTextChanged: root.query = text
                            onSearchRequested: close()
                            onResultActivated: result => root.openEntry(result.url, result.directory)
                        }
                        UI.AppBarIconButton { symbol: root.grid ? "view_list" : "grid_view"; accessibleName: root.grid ? "List view" : "Grid view"; onClicked: root.grid = !root.grid }
                        UI.AppBarIconButton { symbol: "more_vert"; accessibleName: "Options"; onClicked: options.open()
                            ButtonGroup { id: sortChoices }
                            UI.Menu { id: options
                                UI.MenuItem { text: "Show hidden files"; leadingIcon: "visibility"; checkable: true; checked: root.hiddenFiles; onTriggered: root.hiddenFiles = checked }
                                UI.MenuItem { ButtonGroup.group: sortChoices; text: "Sort by name"; leadingIcon: "sort_by_alpha"; checkable: true; checked: files.sortField === FolderListModel.Name; onTriggered: files.sortField = FolderListModel.Name }
                                UI.MenuItem { ButtonGroup.group: sortChoices; text: "Sort by type"; leadingIcon: "category"; checkable: true; checked: files.sortField === FolderListModel.Type; onTriggered: files.sortField = FolderListModel.Type }
                                UI.MenuItem { ButtonGroup.group: sortChoices; text: "Sort by size"; leadingIcon: "data_usage"; checkable: true; checked: files.sortField === FolderListModel.Size; onTriggered: files.sortField = FolderListModel.Size }
                                UI.MenuItem { ButtonGroup.group: sortChoices; text: "Sort by modified"; leadingIcon: "schedule"; checkable: true; checked: files.sortField === FolderListModel.Time; onTriggered: files.sortField = FolderListModel.Time }
                                UI.MenuItem { text: "Reverse order"; leadingIcon: "swap_vert"; checkable: true; checked: files.sortReversed; onTriggered: files.sortReversed = checked }
                            }
                        }
                    }
                    Rectangle { Layout.fillWidth: true; height: 1; color: UI.Theme.outlineVariant; opacity: 0.5 }
                    RowLayout {
                        visible: !root.grid
                        Layout.fillWidth: true; Layout.leftMargin: 32; Layout.rightMargin: 24
                        Layout.preferredHeight: 44
                        SortHeading { currentField: files.sortField; descending: root.sortDescending; onSortRequested: field => root.sortColumn(field); label: "Name"; field: FolderListModel.Name; Layout.fillWidth: true }
                        SortHeading { currentField: files.sortField; descending: root.sortDescending; onSortRequested: field => root.sortColumn(field); label: "Type"; field: FolderListModel.Type; Layout.preferredWidth: 100 }
                        SortHeading { currentField: files.sortField; descending: root.sortDescending; onSortRequested: field => root.sortColumn(field); label: "Size"; field: FolderListModel.Size; Layout.preferredWidth: 90 }
                        SortHeading { currentField: files.sortField; descending: root.sortDescending; onSortRequested: field => root.sortColumn(field); label: "Modified"; field: FolderListModel.Time; Layout.preferredWidth: 145 }
                    }
                    GridView {
                        id: view
                        objectName: "filesView"
                        focus: true
                        activeFocusOnTab: true
                        Layout.fillWidth: true; Layout.fillHeight: true
                        Layout.leftMargin: 16; Layout.rightMargin: 16
                        Layout.topMargin: root.grid ? Units.dp(16) : 0
                        clip: true
                        model: root.searching ? recursiveSearch.model : files
                        cellWidth: root.grid ? Math.max(140, width / Math.max(1, Math.floor(width / 150))) : width
                        cellHeight: root.grid ? 120 : 48
                        ScrollBar.vertical: ScrollBar {}
                        MouseArea {
                            id:selectionBox
                            objectName:"fileSelectionBox"
                            parent:view;anchors.fill:parent;z:1
                            acceptedButtons:Qt.LeftButton | Qt.RightButton
                            preventStealing:true
                            property bool selecting:false
                            property point start:Qt.point(0,0)
                            property point pointer:Qt.point(0,0)
                            property var baseSelection:[]
                            readonly property real selectionLeft:Math.min(start.x,pointer.x)
                            readonly property real selectionTop:Math.min(start.y,pointer.y+view.contentY)
                            readonly property real selectionRight:Math.max(start.x,pointer.x)
                            readonly property real selectionBottom:Math.max(start.y,pointer.y+view.contentY)
                            function updateSelection() {
                                if(!selecting)return;
                                const values=baseSelection.slice(),columns=Math.max(1,Math.floor(view.width/view.cellWidth));
                                const first=Math.max(0,Math.floor((selectionTop-view.originY)/view.cellHeight)*columns);
                                const last=Math.min(root.entryCount-1,(Math.floor((selectionBottom-view.originY)/view.cellHeight)+1)*columns-1);
                                for(let index=first;index<=last;index++) {
                                    const x=(index%columns)*view.cellWidth,y=Math.floor(index/columns)*view.cellHeight+view.originY;
                                    if(x<selectionRight && x+view.cellWidth>selectionLeft && y<selectionBottom && y+view.cellHeight>selectionTop) {
                                        const url=root.entryAt(index).fileUrl.toString();if(!values.includes(url))values.push(url);
                                    }
                                }
                                root.selectedUrls=values;
                            }
                            onPressed:event=>{
                                if(view.indexAt(event.x,event.y+view.contentY)>=0){event.accepted=false;return;}
                                if(event.button!==Qt.LeftButton)return;
                                baseSelection=event.modifiers & Qt.ControlModifier ? root.selectedUrls.slice() : [];
                                root.selectedUrls=baseSelection;view.currentIndex=-1;view.forceActiveFocus();
                                start=Qt.point(event.x,event.y+view.contentY);pointer=Qt.point(event.x,event.y);selecting=true;
                            }
                            onPositionChanged:event=>{if(selecting){pointer=Qt.point(event.x,event.y);updateSelection();}}
                            onReleased:selecting=false
                            onCanceled:selecting=false
                            onClicked:event=>{if(event.button===Qt.RightButton){root.selectedUrls=[];view.currentIndex=-1;root.showContext(view,event.x,event.y,null);}}
                            Timer {
                                interval:16;repeat:true;running:selectionBox.selecting
                                onTriggered:{
                                    const edge=Units.dp(24),delta=selectionBox.pointer.y<edge ? -Units.dp(12) : selectionBox.pointer.y>view.height-edge ? Units.dp(12) : 0;
                                    if(delta){view.contentY=Math.max(view.originY,Math.min(view.originY+Math.max(0,view.contentHeight-view.height),view.contentY+delta));selectionBox.updateSelection();}
                                }
                            }
                        }
                        Rectangle {
                            parent:view;z:30
                            visible:selectionBox.selecting
                            x:selectionBox.selectionLeft;y:selectionBox.selectionTop-view.contentY
                            width:selectionBox.selectionRight-selectionBox.selectionLeft;height:selectionBox.selectionBottom-selectionBox.selectionTop
                            color:Qt.rgba(UI.Theme.primary.r,UI.Theme.primary.g,UI.Theme.primary.b,0.12)
                            border.width:Units.dp(1);border.color:UI.Theme.primary;radius:Units.dp(4)
                        }
                        DropArea {
                            parent:view;z:-1
                            anchors.fill:parent
                            keys:["text/uri-list"]
                            onDropped: drop => root.receiveFiles(drop,root.location)
                            Rectangle {anchors.fill:parent;color:"transparent";border.width:parent.containsDrag ? Units.dp(2) : 0;border.color:UI.Theme.primary;radius:Units.dp(12)}
                        }
                        delegate: Rectangle {
                            id: entry
                            required property int index
                            required property string fileName
                            required property url fileUrl
                            required property bool fileIsDir
                            required property double fileSize
                            required property date fileModified
                            width: view.cellWidth; height: view.cellHeight
                            opacity:fileDragSession.active && fileDragSession.uris.includes(entry.fileUrl.toString()) ? 0.4 : 1
                            Behavior on opacity {NumberAnimation {duration:Motion.duration(Motion.durationShort3);easing.type:Easing.BezierSpline;easing.bezierCurve:Motion.easingFastEffects}}
                            radius: Units.md.sys.shape.corner.medium
                            color: root.selectedUrls.includes(fileUrl.toString()) ? UI.Theme.secondaryContainer : mouse.containsMouse ? UI.Theme.surfaceContainerLow : "transparent"
                            FileThumbnail {
                                manager:thumbnails
                                fileUrl:entry.fileUrl
                                stamp:entry.fileModified.getTime()+":"+entry.fileSize
                                directory:entry.fileIsDir
                                active:window.visible && view.visible && entry.y+entry.height>=view.contentY && entry.y<=view.contentY+view.height
                                width:Units.dp(root.grid ? 64 : 40);height:width
                                x:root.grid ? (parent.width-width)/2 : Units.dp(8)
                                y:root.grid ? Units.dp(8) : (parent.height-height)/2
                                iconSize:Units.dp(root.grid ? 44 : 24)
                            }
                            Label {
                                text: entry.fileName; color: UI.Theme.onSurface
                                x: root.grid ? 8 : 56; y: root.grid ? 72 : 0
                                width: root.grid ? parent.width - 16 : Math.max(0, parent.width - 56 - 359)
                                height: root.grid ? 40 : root.searching ? parent.height / 2 : parent.height
                                horizontalAlignment: root.grid ? Text.AlignHCenter : Text.AlignLeft
                                verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight
                            }
                            Label {
                                visible: root.searching && !root.grid
                                text: recursiveSearch.entries[entry.index]?.relativePath || ""
                                x: 56; y: parent.height / 2
                                width: Math.max(0, parent.width - 56 - 359); height: parent.height / 2
                                font: Typography.label.small.font; color: UI.Theme.onSurfaceVariant
                                elide: Text.ElideMiddle; verticalAlignment: Text.AlignVCenter
                            }
                            Row {
                                visible: !root.grid; anchors.right: parent.right; anchors.rightMargin: 8; height: parent.height; spacing: 0
                                Label { text: root.typeLabel(entry.fileName, entry.fileIsDir); elide: Text.ElideRight; width: 100; height: parent.height; verticalAlignment: Text.AlignVCenter; color: UI.Theme.onSurfaceVariant }
                                Label { text: entry.fileIsDir ? "—" : root.sizeLabel(entry.fileSize); width: 90; height: parent.height; verticalAlignment: Text.AlignVCenter; color: UI.Theme.onSurfaceVariant }
                                Label { text: Qt.formatDateTime(entry.fileModified, "dd MMM yyyy"); width: 145; height: parent.height; verticalAlignment: Text.AlignVCenter; color: UI.Theme.onSurfaceVariant }
                            }
                            DropArea {
                                anchors.fill:parent;enabled:entry.fileIsDir;keys:["text/uri-list"]
                                onDropped: drop => root.receiveFiles(drop,entry.fileUrl.toString())
                                Rectangle {anchors.fill:parent;color:"transparent";border.width:parent.containsDrag ? Units.dp(2) : 0;border.color:UI.Theme.primary;radius:Units.dp(12)}
                            }
                            FileDragArea {
                                id: mouse; anchors.fill: parent; session:fileDragSession; uri:entry.fileUrl.toString();label:entry.fileName
                                payloadUrls:root.selectedUrls.includes(uri) ? root.selectedUrls : [uri]
                                onPreparingDrag: {if(!root.selectedUrls.includes(uri))root.selectEntry(entry.index,Qt.NoModifier,false);view.forceActiveFocus();}
                                onClickedEntry: event => {
                                    root.selectEntry(entry.index,event.modifiers,event.button===Qt.RightButton);
                                    if (event.button === Qt.RightButton) root.showContext(entry,event.x,event.y,{fileName:entry.fileName,fileUrl:entry.fileUrl.toString(),fileIsDir:entry.fileIsDir});
                                }
                                onDoubleClickedEntry: event => { if (event.button === Qt.LeftButton) root.openEntry(entry.fileUrl,entry.fileIsDir); }
                            }
                        }
                        Keys.onReturnPressed: {
                            if (currentIndex < 0 || currentIndex >= root.entryCount) return;
                            if (root.searching) { const match = recursiveSearch.model.get(currentIndex); root.openEntry(match.fileUrl, match.fileIsDir); }
                            else root.openEntry(files.get(currentIndex, "fileUrl"), files.isFolder(currentIndex));
                        }
                        Label { anchors.centerIn: parent; visible: root.entryCount === 0 && !(root.searching ? recursiveSearch.busy : files.status === FolderListModel.Loading); text: root.searching ? recursiveSearch.error || "No matching files" : "This folder is empty"; color: UI.Theme.onSurfaceVariant }
                        UI.LoadingIndicator { anchors.centerIn: parent; running: actions.busy || (root.searching ? recursiveSearch.busy : files.status === FolderListModel.Loading); visible: running }
                    }
                    Rectangle { Layout.fillWidth: true; height: 1; color: UI.Theme.outlineVariant; opacity: 0.5 }
                    Label {
                        visible: !!root.message; text: root.message; wrapMode: Text.Wrap
                        Layout.fillWidth: true; Layout.leftMargin: Units.dp(20); Layout.rightMargin: Units.dp(20)
                        font: Typography.body.small.font; color: UI.Theme.onSurfaceVariant
                    }
                    RowLayout {
                        Layout.fillWidth: true; Layout.margins: 20
                        Button {
                            visible: !address.visible; Layout.fillWidth: true
                            text: decodeURIComponent(root.location.replace(/^file:\/\//, ""))
                            flat: true; Accessible.name: "Edit folder path"
                            onClicked: root.editLocation()
                            contentItem: Label { text: parent.text; elide: Text.ElideMiddle; color: UI.Theme.onSurfaceVariant; verticalAlignment: Text.AlignVCenter }
                        }
                        UI.TextField {
                            id: address; objectName: "locationEditor"
                            visible: false; Layout.fillWidth: true
                            Accessible.name: "Folder destination"
                            onAccepted: root.runAction("resolve",{value:text,base:root.location})
                            Keys.onEscapePressed: { visible = false; view.forceActiveFocus(); }
                        }
                        Label { text: root.selectedUrls.length ? root.selectedUrls.length+" selected" : root.searching ? recursiveSearch.busy ? "Searching…" : root.entryCount + (recursiveSearch.truncated ? "+ matches" : " matches") : files.count + (files.count === 1 ? " item" : " items"); color: UI.Theme.onSurfaceVariant }
                    }
                }
            }
        }
    }
}
