pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."
import "." as UI
import "../modules/bar" as Bar

ColumnLayout {
    id: root
    property string page: "buttons"
    function captureFabMenu(path) { fabMenuExamples.itemAt(0).capture(path); }
    function previewFabMenu() { fabMenuExamples.itemAt(0).open(); }
    function previewMenu(grouped) { if (grouped) groupedMenu.popup(); else standardMenu.popup(); }
    function captureMenu(path) { standardMenu.contentItem.grabToImage(result => result.saveToFile(path)); }
    function captureSearch(path) { containedSearch.captureView(path); }
    function previewSearch(fullScreen) { if (fullScreen) fullScreenSearch.open(); else containedSearch.open(); }
    function captureNavigationRail(path) { railExamples.grabToImage(result => result.saveToFile(path)); }
    readonly property var builtPages: ["checkbox","radio","datetime","dialogs","sheets","snackbar","tabs","toolbars","iconbuttons","fabs","splitbuttons","segmentedbuttons","navigationbar","navigationdrawer", "carousel", "search", "navigation", "appbars", "buttons", "cards", "chips", "lists", "menus", "textfields", "tooltips", "switch", "divider", "badges", "scrollbars"]
    UI.CatalogueExamples { page:root.page; Layout.fillWidth:true }
    spacing: Spacing.space300
    UI.CarouselShowcase { id: carouselExamples; visible: root.page === "carousel"; Layout.fillWidth: true }
    function demoCarousel() { carouselExamples.demo(); }
    function recordCarousel(folder) { carouselExamples.record(folder); }
    function stopCarouselRecording() { carouselExamples.stopRecording(); }
    function carouselRecordingStatus() { return JSON.stringify({recording:carouselExamples.recording,capturing:carouselExamples.capturing,frames:carouselExamples.frames}); }
    UI.SettingsSection {
        visible: root.page === "search"
        color: UI.Theme.surfaceContainerLow
        Layout.fillWidth: true
        TypeText { text: "Search"; typescale: Typography.headline.small; color: UI.Theme.onSurface }
        TypeText { text: "Search lets people enter a keyword or phrase to get relevant information"; typescale: Typography.body.medium; color: UI.Theme.onSurfaceVariant; wrapMode: Text.Wrap; Layout.fillWidth: true }
        TypeText { text: "Contained · docked"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        UI.Search {
            Layout.fillWidth: true; Layout.maximumWidth: Units.dp(720)
            id: containedSearch
            placeholderText: "Search components"; layout: "docked"
            suggestions: [{text:"Buttons",supportingText:"Actions and choices",icon:"smart_button"}, {text:"Sliders",supportingText:"Select a value",icon:"tune"}, {text:"Loading and progress",icon:"progress_activity"}, {text:"Search",icon:"search"}]
            actions: [{icon:"mic",name:"Voice search example"}]
            onActionTriggered: searchFeedback.text = "Voice action clicked (example only)"
            onResultActivated: result => searchFeedback.text = "Selected: " + result.text
            onSearchRequested: query => searchFeedback.text = "Search submitted: " + query
        }
        TypeText { text: "Compact · 48dp"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        UI.Search { Layout.fillWidth: true; Layout.maximumWidth: Units.dp(720); compact: true; placeholderText: "Compact search"; layout: "docked"; suggestions: ["Documents", "Downloads", "Pictures"] }
        TypeText { text: "Contained · full-screen"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        UI.Search { id: fullScreenSearch; Layout.fillWidth: true; Layout.maximumWidth: Units.dp(720); placeholderText: "Search music"; layout: "fullScreen"; suggestions: ["Albums", "Artists", "Playlists"]; onSearchRequested: query => searchFeedback.text = "Search submitted: " + query }
        TypeText { text: "Divided · docked"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        UI.Search { Layout.fillWidth: true; Layout.maximumWidth: Units.dp(720); placeholderText: "Search files"; layout: "docked"; style: "divided"; suggestions: ["Documents", "Downloads", "Pictures"] }
        UI.Search { Layout.fillWidth: true; Layout.maximumWidth: Units.dp(720); enabled: false; placeholderText: "Disabled search" }
        TypeText { id: searchFeedback; text: "Open a search, type to filter, and use ↑/↓ and Enter to select. Escape or clicking outside dismisses it."; typescale: Typography.body.small; color: UI.Theme.onSurfaceVariant; wrapMode: Text.Wrap; Layout.fillWidth: true }
    }
    ColumnLayout {
        id: railExamples
        visible: root.page === "navigation"
        Layout.fillWidth: true
        spacing: Spacing.space200
        property string selectedName: "Home"
        readonly property var destinations: [
            {text: "Home", icon: "home"},
            {text: "Music", icon: "library_music", badgeCount: 8},
            {text: "Saved", icon: "favorite", showBadge: true},
            {text: "Offline", icon: "cloud_off", enabled: false}
        ]
        TypeText { text: "Navigation rail"; typescale: Typography.headline.medium; color: UI.Theme.onSurface }
        TypeText { Layout.fillWidth: true; text: "Navigation rails provide access to primary destinations in an app."; wrapMode: Text.Wrap; typescale: Typography.body.medium; color: UI.Theme.onSurfaceVariant }
        UI.Card {
            Layout.fillWidth: true
            RowLayout {
                Layout.fillWidth: true
                spacing: Spacing.space300
                UI.NavigationRail {
                    Layout.preferredHeight: Units.dp(500)
                    destinations: railExamples.destinations
                    showMenu: true
                    header: UI.AppBarIconButton { symbol: "edit"; accessibleName: "Compose example"; onClicked: railExamples.selectedName = "Compose action" }
                    onActivated: (index, destination) => railExamples.selectedName = destination.text
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Units.dp(12)
                    TypeText { Layout.fillWidth: true; text: railExamples.selectedName; typescale: Typography.title.large; color: UI.Theme.onSurface; wrapMode: Text.Wrap }
                    TypeText { Layout.fillWidth: true; text: "Collapsed rail · 96dp. Use the menu to expand it. Includes labels, badges, an optional header, and disabled destinations."; wrapMode: Text.Wrap; typescale: Typography.body.medium; color: UI.Theme.onSurfaceVariant }
                }
            }
        }
        TypeText { text: "Expanded rail"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        UI.Card {
            Layout.fillWidth: true
            UI.NavigationRail {
                Layout.preferredHeight: Units.dp(420)
                Layout.preferredWidth: Math.min(Units.dp(280), railExamples.width - Units.dp(32))
                variant: "expanded"
                destinations: railExamples.destinations
                onActivated: (index, destination) => railExamples.selectedName = destination.text
            }
        }
        UI.Button { text: "Open modal navigation rail"; onClicked: modalRail.open() }
        UI.ModalNavigationRail {
            id: modalRail
            destinations: railExamples.destinations
            onActivated: (index, destination) => railExamples.selectedName = destination.text
        }
        TypeText { text: "Label options"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        UI.Card {
            Layout.fillWidth: true
            GridLayout {
                Layout.fillWidth: true
                columns: railExamples.width >= Units.dp(400) ? 3 : 1
                columnSpacing: Units.dp(8)
                rowSpacing: Units.dp(8)
                Repeater {
                    model: ["always", "selected", "none"]
                    delegate: ColumnLayout {
                        required property string modelData
                        Layout.fillWidth: true
                        TypeText { Layout.alignment: Qt.AlignHCenter; text: modelData; typescale: Typography.label.medium; color: UI.Theme.onSurfaceVariant }
                        UI.NavigationRail {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredHeight: Units.dp(320)
                            destinations: railExamples.destinations
                            labelVisibility: modelData
                            alignment: "center"
                        }
                    }
                }
            }
        }
    }
    ColumnLayout {
        visible: root.page === "appbars"
        Layout.fillWidth: true
        spacing: Spacing.space200
        property string lastAction: "Try the navigation and action buttons."
        id: appBarExamples
        Repeater {
            model: [
                {name: "Small", variant: "small", alignment: "leading", subtitle: ""},
                {name: "Small · centred", variant: "small", alignment: "center", subtitle: ""},
                {name: "Medium flexible", variant: "medium-flexible", alignment: "leading", subtitle: "Supporting subtitle"},
                {name: "Large flexible", variant: "large-flexible", alignment: "leading", subtitle: "Supporting subtitle"},
                {name: "Search", variant: "search", alignment: "leading", subtitle: ""}
            ]
            delegate: ColumnLayout {
                required property var modelData
                id: appBarSample
                Layout.fillWidth: true
                spacing: Spacing.space100
                TypeText { text: appBarSample.modelData.name; typescale: Typography.title.medium; color: UI.Theme.onSurface }
                UI.Card {
                    Layout.fillWidth: true
                    horizontalPadding: 0
                    verticalPadding: 0
                    UI.AppBar {
                        Layout.fillWidth: true
                        variant: appBarSample.modelData.variant
                        titleAlignment: appBarSample.modelData.alignment
                        title: "Page title"
                        subtitle: appBarSample.modelData.subtitle
                        leadingIcon: variant === "search" ? "menu" : "arrow_back"
                        leadingAccessibleName: variant === "search" ? "Open navigation" : "Back"
                        actions: [{icon: "search", name: "Search"}, {icon: "more_vert", name: "More options"}]
                        onLeadingClicked: appBarExamples.lastAction = "Navigation button clicked"
                        onActionTriggered: index => appBarExamples.lastAction = actions[index].name + " clicked"
                        onSearchRequested: appBarSearchDialog.open()
                    }
                }
            }
        }
        TypeText { text: "On-scroll surface"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        UI.AppBar {
            Layout.fillWidth: true
            title: "Scrolled content"
            scrolled: true
            actions: [{icon: "more_vert", name: "More options"}]
        }
        TypeText { text: appBarExamples.lastAction; typescale: Typography.body.medium; color: UI.Theme.onSurfaceVariant }
        Controls.Dialog {
            id: appBarSearchDialog
            title: "Search"
            modal: true
            standardButtons: Controls.Dialog.Close
            background: Rectangle { radius: Units.md.sys.shape.corner.large; color: UI.Theme.surfaceContainerHigh }
            UI.TextField { placeholderText: "Search the example"; Accessible.name: "Example search" }
        }
    }
    UI.SettingsSection {
        visible: root.page === "scrollbars"
        Layout.fillWidth: true
        RowLayout {
            spacing: Spacing.space200
            TypeText { text: "Visibility"; typescale: Typography.label.large; color: UI.Theme.onSurface }
            UI.ComboBox { id: scrollVisibility; model: ["interact", "fixed"] }
            TypeText { text: "Style"; typescale: Typography.label.large; color: UI.Theme.onSurface }
            UI.ComboBox { id: scrollStyle; model: ["standard", "expressive"] }
        }
        TypeText { text: "Vertical"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        TypeText { text: "Drag the thumb, click the track, or scroll the content."; typescale: Typography.body.medium; color: UI.Theme.onSurfaceVariant }
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: Units.dp(280)
            Flickable {
                id: verticalExample
                anchors.fill: parent
                anchors.rightMargin: scrollVisibility.currentText === "fixed" ? Units.dp(22) : 0
                clip: true
                contentWidth: width
                contentHeight: verticalContent.height
                Column {
                    id: verticalContent
                    width: parent.width
                    spacing: Spacing.space100
                    Repeater {
                        model: 12
                        delegate: UI.Card {
                            required property int index
                            width: verticalContent.width
                            label: "Item " + (index + 1)
                        }
                    }
                }
            }
            UI.ScrollBar {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.rightMargin: Units.dp(1)
                visibility: scrollVisibility.currentText
                style: scrollStyle.currentText
                flickable: verticalExample
                accessibleName: "Vertical example"
            }
        }
        TypeText { text: "Horizontal"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: Units.dp(100)
            Flickable {
                id: horizontalExample
                anchors.fill: parent
                anchors.bottomMargin: scrollVisibility.currentText === "fixed" ? Units.dp(22) : 0
                clip: true
                contentWidth: horizontalContent.width
                contentHeight: height
                Row {
                    id: horizontalContent
                    spacing: Spacing.space100
                    Repeater {
                        model: 12
                        delegate: UI.Card {
                            required property int index
                            width: Units.dp(200)
                            height: Units.dp(96)
                            label: "Item " + (index + 1)
                        }
                    }
                }
            }
            UI.ScrollBar {
                orientation: "horizontal"
                flickable: horizontalExample
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.bottomMargin: Units.dp(1)
                visibility: scrollVisibility.currentText
                style: scrollStyle.currentText
                accessibleName: "Horizontal example"
            }
        }
    }
    UI.SettingsSection {
        Layout.fillWidth: true
        visible: !root.builtPages.includes(root.page)
        TypeText { text: "Not built yet"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        TypeText {
            Layout.fillWidth: true
            text: "This category is reserved for a dedicated Alvarium component."
            typescale: Typography.body.medium
            color: UI.Theme.onSurfaceVariant
            wrapMode: Text.WordWrap
        }
    }
    UI.SettingsSection {
        visible: root.page === "badges"
        Layout.fillWidth: true
        TypeText { text: "Badges"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        TypeText {
            Layout.fillWidth: true
            text: "Small: 6 × 6dp · Large: 16dp high, up to 34dp wide · Error / on error"
            typescale: Typography.body.medium
            color: UI.Theme.onSurfaceVariant
            wrapMode: Text.WordWrap
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Units.dp(40)
            Repeater {
                model: [{name:"Small",variant:"small",value:""},
                    {name:"One digit",variant:"large",value:"1"},
                    {name:"Two digits",variant:"large",value:"24"},
                    {name:"Maximum count",variant:"large",value:"1200"},
                    {name:"Label",variant:"large",value:"NEW"}]
                delegate: ColumnLayout {
                    id: example
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: Units.dp(12)
                    Item {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: Units.dp(64)
                        Layout.preferredHeight: Units.dp(48)
                        MaterialIcon {
                            id: badgeIcon
                            anchors.centerIn: parent
                            width: Units.dp(24); height: width
                            icon: "notifications"
                            iconSize: Units.dp(24)
                            color: UI.Theme.onSurface
                        }
                        UI.Badge { target: badgeIcon; variant: example.modelData.variant; text: example.modelData.value }
                    }
                    TypeText {
                        Layout.fillWidth: true
                        text: example.modelData.name
                        typescale: Typography.label.medium
                        color: UI.Theme.onSurface
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
        TypeText { text: "Navigation items"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        RowLayout {
            spacing: Spacing.space400
            Repeater {
                model: ["mail", "chat", "folder"]
                delegate: ColumnLayout {
                    required property string modelData
                    spacing: Spacing.space100
                    Rectangle {
                        Layout.preferredWidth: Units.dp(64)
                        Layout.preferredHeight: Units.dp(32)
                        radius: height / 2
                        color: UI.Theme.secondaryContainer
                        MaterialIcon {
                            id: navIcon
                            anchors.centerIn: parent
                            width: Units.dp(24); height: width
                            icon: parent.parent.modelData
                            iconSize: Units.dp(24)
                            color: UI.Theme.onSecondaryContainer
                        }
                        UI.Badge { target: navIcon; variant: "large"; count: 8 }
                    }
                    TypeText {
                        Layout.alignment: Qt.AlignHCenter
                        text: modelData.charAt(0).toUpperCase() + modelData.slice(1)
                        typescale: Typography.label.medium
                        color: UI.Theme.onSurface
                    }
                }
            }
        }
    }
    UI.SettingsSection {
        visible: root.page === "divider"
        Layout.fillWidth: true
        TypeText { text: "Dividers"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        TypeText { text: "1dp · outline variant"; typescale: Typography.body.medium; color: UI.Theme.onSurfaceVariant }
        TypeText { text: "Full width"; typescale: Typography.label.large; color: UI.Theme.onSurface }
        UI.Divider {}
        TypeText { text: "Inset · 16dp left"; typescale: Typography.label.large; color: UI.Theme.onSurface }
        UI.Divider { variant: "inset" }
        TypeText { text: "Middle inset · 16dp each side"; typescale: Typography.label.large; color: UI.Theme.onSurface }
        UI.Divider { variant: "middle-inset" }
        TypeText { text: "Supporting text"; typescale: Typography.label.large; color: UI.Theme.onSurface }
        UI.Divider { variant: "middle-inset"; supportingText: "Supporting text sits 4dp below the divider." }
        TypeText { text: "Vertical"; typescale: Typography.label.large; color: UI.Theme.onSurface }
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: Units.dp(96)
            spacing: Spacing.space300
            TypeText { text: "Full"; typescale: Typography.label.medium; color: UI.Theme.onSurface }
            UI.Divider { orientation: "vertical" }
            TypeText { text: "Inset"; typescale: Typography.label.medium; color: UI.Theme.onSurface }
            UI.Divider { orientation: "vertical"; variant: "inset" }
            TypeText { text: "Middle inset"; typescale: Typography.label.medium; color: UI.Theme.onSurface }
            UI.Divider { orientation: "vertical"; variant: "middle-inset" }
            Item { Layout.fillWidth: true }
        }
    }
    UI.SettingsSection {
        visible: root.page === "switch"
        Layout.fillWidth: true
        TypeText { text: "Switch"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        TypeText {
            Layout.fillWidth: true
            text: "52 × 32dp track · 16dp off thumb · 24dp on thumb · 28dp pressed thumb"
            typescale: Typography.body.medium
            color: UI.Theme.onSurfaceVariant
            wrapMode: Text.WordWrap
        }
        UI.SettingsRow {
            title: "Without icons"
            description: "Click either switch to toggle it."
            UI.Switch { checked: false; Accessible.name: "Plain switch off" }
            UI.Switch { checked: true; Accessible.name: "Plain switch on" }
        }
        UI.SettingsRow {
            title: "With icons"
            description: "16dp cross and tick inside the thumb."
            UI.Switch { icons: ["cross", "tick"]; checked: false; Accessible.name: "Icon switch off" }
            UI.Switch { icons: ["cross", "tick"]; checked: true; Accessible.name: "Icon switch on" }
        }
        UI.SettingsRow {
            title: "Pressed preview"
            description: "28dp thumb in either state."
            UI.Switch { icons: ["cross", "tick"]; checked: false; down: true; Accessible.name: "Pressed off preview" }
            UI.Switch { icons: ["cross", "tick"]; checked: true; down: true; Accessible.name: "Pressed on preview" }
        }
    }
    UI.SettingsSection {
        visible: root.page === "buttons"
        Layout.fillWidth: true
        TypeText { text: "FAB menu"; typescale: Typography.title.large; color: UI.Theme.onSurface }
        TypeText { text: "Open a FAB to choose from related actions."; typescale: Typography.body.medium; color: UI.Theme.onSurfaceVariant }
        Rectangle {
            Layout.fillWidth: true; implicitHeight: Units.dp(360)
            radius: Units.dp(24); color: UI.Theme.surface
            Row {
                anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: Units.dp(16)
                spacing: Spacing.space400
                Repeater {
                    id: fabMenuExamples
                    model: ["primary", "secondary", "tertiary"]
                    delegate: UI.FabMenu {
                        required property string modelData
                        colorSet: modelData; text: "Create"; symbol: "add"
                        actions: [{text:"Document",symbol:"description"},{text:"Folder",symbol:"create_new_folder"},{text:"Upload",symbol:"upload"}]
                        onTriggered: (index, action) => fabMenuFeedback.text = "Selected: " + action.text
                    }
                }
            }
            TypeText { id: fabMenuFeedback; anchors.left:parent.left; anchors.top:parent.top; anchors.margins:Units.dp(24); text:"Primary · Secondary · Tertiary"; typescale: Typography.body.medium; color:UI.Theme.onSurfaceVariant }
        }
    }
    UI.SettingsSection {
        visible: root.page === "buttons"
        Layout.fillWidth: true
        TypeText { text: "Extended FABs"; typescale: Typography.title.large; color: UI.Theme.onSurface }
        TypeText { text: "Extended floating action buttons help people take primary actions."; typescale: Typography.body.medium; color: UI.Theme.onSurfaceVariant; wrapMode: Text.Wrap; Layout.fillWidth: true }
        Flow {
            Layout.fillWidth: true; spacing: Spacing.space400
            UI.ExtendedFab { objectName: "fab-small"; text: "Compose"; symbol: "edit"; onClicked: fabFeedback.text = "Small FAB activated" }
            UI.ExtendedFab { objectName: "fab-medium"; text: "Compose"; symbol: "edit"; size: UI.ExtendedFab.Medium; onClicked: fabFeedback.text = "Medium FAB activated" }
            UI.ExtendedFab { objectName: "fab-large"; text: "Compose"; symbol: "edit"; size: UI.ExtendedFab.Large; onClicked: fabFeedback.text = "Large FAB activated" }
        }
        TypeText { text: "Color styles"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        Flow {
            Layout.fillWidth: true; spacing: Spacing.space300
            Repeater {
                model: ["primaryContainer", "secondaryContainer", "tertiaryContainer", "primary", "secondary", "tertiary"]
                delegate: UI.ExtendedFab {
                    required property string modelData
                    objectName: "fab-" + modelData
                    colorStyle: modelData; text: modelData; symbol: "add"
                    onClicked: fabFeedback.text = modelData + " FAB activated"
                }
            }
        }
        UI.ExtendedFab { objectName: "fab-lowered"; text: "Lowered elevation"; symbol: "edit"; lowered: true; onClicked: fabFeedback.text = "Lowered FAB activated" }
        TypeText { id: fabFeedback; text: "Hover or focus a specimen, then activate it."; typescale: Typography.body.small; color: UI.Theme.onSurfaceVariant }
    }
    UI.SettingsSection {
        visible: root.page === "buttons"
        Layout.fillWidth: true
        TypeText { text: "Button color styles"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        Repeater {
            model: ["elevated", "filled", "tonal", "outlined", "text"]
            delegate: RowLayout {
                required property string modelData
                spacing: Spacing.space200
                TypeText { text: parent.modelData; Layout.preferredWidth: Units.dp(80); typescale: Typography.label.medium; color: UI.Theme.onSurfaceVariant }
                UI.Button { text: "Default"; symbol: "add"; variant: parent.modelData }
                UI.Button { text: "Unselected"; variant: parent.modelData; checkable: parent.modelData !== "text"; visible: parent.modelData !== "text" }
                UI.Button { text: "Selected"; variant: parent.modelData; checkable: true; checked: true; visible: parent.modelData !== "text" }
                UI.Button { text: "Disabled"; variant: parent.modelData; enabled: false }
            }
        }
        TypeText { text: "Sizes and shapes · XS / S / M / L / XL"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        Repeater {
            model: 5
            delegate: RowLayout {
                required property int index
                spacing: Spacing.space200
                UI.Button { text: "Round"; symbol: "add"; size: parent.index }
                UI.Button { text: "Square"; symbol: "add"; size: parent.index; shape: UI.Button.Square; variant: "tonal" }
            }
        }
        TypeText { text: "Button groups"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        Repeater {
            model: [{name:"Connected · round",arrangement:UI.ButtonGroup.Connected,form:UI.ButtonGroup.Round},
                {name:"Connected · square",arrangement:UI.ButtonGroup.Connected,form:UI.ButtonGroup.Square},
                {name:"Standard · round",arrangement:UI.ButtonGroup.Separated,form:UI.ButtonGroup.Round},
                {name:"Standard · square",arrangement:UI.ButtonGroup.Separated,form:UI.ButtonGroup.Square}]
            delegate: ColumnLayout {
                id: groupExample
                required property var modelData
                Layout.fillWidth: true
                TypeText { text: groupExample.modelData.name; typescale: Typography.label.medium; color: UI.Theme.onSurfaceVariant }
                UI.ButtonGroup {
                    Layout.fillWidth: true
                    arrangement: groupExample.modelData.arrangement
                    defaultShape: groupExample.modelData.form
                    selectionRequired: true
                    selection: UI.ButtonGroup.Single
                    accessibleName: groupExample.modelData.name
                    UI.Button { Layout.fillWidth: true; text: "First"; checked: true }
                    UI.Button { Layout.fillWidth: true; text: "Second" }
                    UI.Button { Layout.fillWidth: true; text: "Third" }
                }
            }
        }
        TypeText { text: "Group sizes · XS / S / M / L / XL"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        Repeater {
            model: 5
            delegate: UI.ButtonGroup {
                required property int index
                size: index
                arrangement: UI.ButtonGroup.Connected
                selection: UI.ButtonGroup.Multiple
                UI.Button { text: "One"; checked: true }
                UI.Button { text: "Two" }
                UI.Button { text: "Three" }
            }
        }
        TypeText { text: "Quick Settings tiles"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        UI.ButtonGroup {
            Layout.fillWidth: true
            arrangement: UI.ButtonGroup.Separated
            buttonHeight: Units.dp(56)
            spacing: Spacing.space100
            UI.QuickSettingsTile { symbol: "wifi"; checkable: true; checked: true; Accessible.name: "Wi-Fi sample" }
            UI.QuickSettingsTile { symbol: "bluetooth"; checkable: true; Accessible.name: "Bluetooth sample" }
            UI.QuickSettingsTile { symbol: "contrast"; checkable: true; iconMirrored: checked; Accessible.name: "Contrast sample" }
            UI.QuickSettingsTile { symbol: "nightlight"; enabled: false; Accessible.name: "Disabled tile" }
        }
        TypeText { text: "Material Symbols"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        RowLayout {
            spacing: Spacing.space300
            Repeater {
                model: ["owl", "mobile", "notifications", "volume_up", "settings"]
                delegate: MaterialIcon {
                    required property string modelData
                    icon: modelData
                    iconSize: Units.dp(24)
                    color: UI.Theme.onSurface
                }
            }
        }
    }
    UI.SettingsSection {
        visible: root.page === "cards"
        Layout.fillWidth: true
        TypeText { text: "Cards"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        RowLayout {
            Layout.fillWidth: true
            spacing: Spacing.space100
            UI.Card {
                Layout.fillWidth: true
                label: "Elevated"
                variant: "elevated"
                TypeText { Layout.fillWidth: true; text: "Container surface · 1dp elevation"; typescale: Typography.body.medium; color: UI.Theme.onSurfaceVariant; wrapMode: Text.WordWrap }
            }
            UI.Card {
                Layout.fillWidth: true
                label: "Filled"
                variant: "filled"
                TypeText { Layout.fillWidth: true; text: "Container surface"; typescale: Typography.body.medium; color: UI.Theme.onSurfaceVariant; wrapMode: Text.WordWrap }
            }
            UI.Card {
                Layout.fillWidth: true
                label: "Outlined"
                variant: "outlined"
                TypeText { Layout.fillWidth: true; text: "Surface · 1dp outline"; typescale: Typography.body.medium; color: UI.Theme.onSurfaceVariant; wrapMode: Text.WordWrap }
            }
        }
        TypeText { text: "Surface containers"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        TypeText { text: "SettingsSection provides rounded corners and internal padding."; typescale: Typography.body.medium; color: UI.Theme.onSurfaceVariant; wrapMode: Text.WordWrap; Layout.fillWidth: true }
        UI.SettingsSection {
            Layout.fillWidth: true
            color: UI.Theme.surfaceContainer
            TypeText { text: "Nested surface"; typescale: Typography.title.small; color: UI.Theme.onSurface }
            TypeText { text: "Content inherits the shell color scheme."; typescale: Typography.body.medium; color: UI.Theme.onSurfaceVariant }
        }
        TypeText { text: "Media card · read-only preview"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        Bar.NowPlayingTile { Layout.preferredWidth: Units.dp(400); Layout.preferredHeight: Units.dp(176); keyboardControls: false; enabled: false }
        TypeText { text: "Elevation and shape"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: Units.dp(112)
            Rectangle {
                x: Units.dp(16); y: Units.dp(16)
                width: Units.dp(180); height: Units.dp(80)
                radius: Units.md.sys.shape.corner.large
                color: UI.Theme.surfaceContainerLow
                Bar.SurfaceElevation { anchors.fill: parent; z: -1; radius: parent.radius; level: 2 }
                TypeText { anchors.centerIn: parent; text: "Elevated surface"; typescale: Typography.label.large; color: UI.Theme.onSurface }
            }
            Bar.IconShapeBackground { x: Units.dp(232); y: Units.dp(16); width: Units.dp(80); height: width; shapeName: "4-leaf-clover"; fillColor: UI.Theme.primaryContainer; strokeColor: UI.Theme.outlineVariant }
        }
    }
    UI.SettingsSection {
        visible: root.page === "chips"
        Layout.fillWidth: true
        TypeText { text: "Chips and status pills"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        Flow {
            Layout.fillWidth: true
            spacing: Spacing.space200
            UI.Chip { text: "Plain chip" }
            UI.Chip { text: "Selected"; checkable: true; checked: true; backgroundColor: checked ? UI.Theme.secondaryContainer : UI.Theme.surfaceContainer; textColor: checked ? UI.Theme.onSecondaryContainer : UI.Theme.onSurface }
            UI.Chip { text: "With icon"; iconSource: "../assets/icons/owl.svg" }
            UI.Chip { text: "Disabled"; enabled: false; opacity: UI.Theme.disabledOpacity }
            UI.StatusPill { text: "Status pill" }
        }
    }
    ColumnLayout {
        visible: root.page === "lists"
        Layout.fillWidth: true
        spacing: Spacing.space200
        TypeText { text: "Standard lists"; typescale: Typography.headline.small; color: UI.Theme.onSurface }
        TypeText { Layout.fillWidth: true; text: "One-, two-, and three-line items with optional leading and trailing content."; typescale: Typography.body.medium; color: UI.Theme.onSurfaceVariant; wrapMode: Text.WordWrap }
        UI.Card {
            Layout.fillWidth: true
            UI.Lists {
                Layout.fillWidth: true
                UI.ListItem { text: "One-line item"; leadingIcon: "inbox"; trailingIcon: "chevron_right"; divider: true }
                UI.ListItem { text: "Two-line item"; supportingText: "Supporting text adds context"; avatarText: "A"; trailingText: "Today"; divider: true }
                UI.ListItem { text: "Three-line item"; overline: "OVERLINE"; supportingText: "Additional supporting information"; leadingIcon: "description"; trailingIcon: "more_vert" }
                UI.ListItem { text: "Disabled item"; supportingText: "Unavailable action"; leadingIcon: "cloud_off"; enabled: false }
            }
        }
        TypeText { text: "Segmented · single selection"; typescale: Typography.headline.small; color: UI.Theme.onSurface }
        UI.Card {
            Layout.fillWidth: true
            UI.Lists {
                Layout.fillWidth: true
                style: "segmented"
                selectionMode: "single-select"
                UI.ListItem { text: "Daily summary"; leadingIcon: "today"; trailingIcon: checked ? "check" : ""; checked: true }
                UI.ListItem { text: "Weekly summary"; leadingIcon: "date_range"; trailingIcon: checked ? "check" : "" }
                UI.ListItem { text: "Monthly summary"; leadingIcon: "calendar_month"; trailingIcon: checked ? "check" : "" }
            }
        }
        TypeText { text: "Segmented · multiple selection"; typescale: Typography.headline.small; color: UI.Theme.onSurface }
        UI.Card {
            Layout.fillWidth: true
            UI.Lists {
                Layout.fillWidth: true
                style: "segmented"
                selectionMode: "multi-select"
                UI.ListItem { text: "Photos"; supportingText: "Include image files"; leadingIcon: "photo_library"; checked: true; trailingIcon: checked ? "check_box" : "check_box_outline_blank" }
                UI.ListItem { text: "Music"; supportingText: "Include audio files"; leadingIcon: "music_note"; trailingIcon: checked ? "check_box" : "check_box_outline_blank" }
                UI.ListItem { text: "Videos"; leadingIcon: "video_library"; checked: true; trailingIcon: checked ? "check_box" : "check_box_outline_blank" }
            }
        }
        TypeText { text: "Custom trailing slots"; typescale: Typography.headline.small; color: UI.Theme.onSurface }
        UI.Card {
            Layout.fillWidth: true
            UI.Lists {
                Layout.fillWidth: true
                selectionMode: "multi-action"
                UI.ListItem {
                    text: "Notifications"
                    supportingText: "A shared Switch in the trailing slot"
                    leadingIcon: "notifications"
                    trailing: Component { UI.Switch { checked: true; Accessible.name: "Enable notifications" } }
                }
                UI.ListItem {
                    text: "Downloads"
                    leadingIcon: "download"
                    trailing: Component { UI.Button { text: "Open"; onClicked: text = "Opened" } }
                }
            }
        }
    }
    UI.SettingsSection {
        visible: root.page === "menus"
        Layout.fillWidth: true
        TypeText { text: "Menus"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        TypeText { text: "Standard and vibrant menus support icons, supporting text, selection, disabled actions, separators and submenus."; typescale: Typography.body.medium; color: UI.Theme.onSurfaceVariant; wrapMode: Text.WordWrap; Layout.fillWidth: true }
        RowLayout {
            UI.Button { text: "Standard menu"; onClicked: standardMenu.popup() }
            UI.Button { text: "Vibrant menu"; onClicked: vibrantMenu.popup() }
            UI.Button { text: "Grouped menu"; onClicked: groupedMenu.popup() }
        }
        UI.Menu {
            id: standardMenu
            UI.MenuItem { text: "Edit metadata"; leadingIcon: "edit"; supportingText: "Review shared fields before saving" }
            UI.MenuItem { text: "Favourite"; leadingIcon: "favorite"; checkable: true; checked: true }
            UI.MenuSeparator {}
            UI.Menu { title: "Add to playlist"; UI.MenuItem { text: "Evening listening" } UI.MenuItem { text: "New playlist…"; leadingIcon: "add" } }
            UI.MenuItem { text: "Unavailable action"; enabled: false }
        }
        UI.Menu {
            id: groupedMenu; layout: "grouped"
            UI.MenuItem { text: "Copy"; leadingIcon: "content_copy"; trailingText: "Ctrl+C" }
            UI.MenuItem { text: "Paste"; leadingIcon: "content_paste"; trailingText: "Ctrl+V" }
            UI.MenuSeparator { style: "gap" }
            UI.MenuItem { text: "Move to folder"; labelText: "Organise"; trailingIcon: "drive_file_move" }
            UI.MenuItem { text: "Delete"; leadingIcon: "delete"; enabled: false }
        }
        UI.Menu {
            id: vibrantMenu; vibrant: true
            UI.MenuItem { text: "Selected option"; checkable: true; checked: true }
            UI.MenuItem { text: "New releases"; leadingIcon: "music_note"; badgeText: "8" }
            UI.MenuSeparator {}
            UI.MenuItem { text: "Download"; leadingIcon: "download"; trailingText: "Ctrl+D" }
        }
    }
    UI.SettingsSection {
        visible: root.page === "textfields"
        Layout.fillWidth: true
        TypeText { text: "Text fields"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        UI.TextField { Layout.fillWidth: true; placeholderText: "Enter some text"; Accessible.name: "Editable sample" }
        UI.TextField { Layout.fillWidth: true; text: "Read-only value"; readOnly: true; Accessible.name: "Read-only sample" }
        UI.TextField { Layout.fillWidth: true; text: "Disabled field"; enabled: false; Accessible.name: "Disabled sample" }
        UI.TextField { Layout.fillWidth: true; placeholderText: "Password"; echoMode: TextInput.Password; Accessible.name: "Password sample" }
    }
    UI.SettingsSection {
        visible: root.page === "tooltips"
        Layout.fillWidth: true
        TypeText { text: "Plain and rich tooltips"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        TypeText { text: "Hover a button to preview positioning, entrance and dismissal."; typescale: Typography.body.medium; color: UI.Theme.onSurfaceVariant }
        RowLayout {
            spacing: Spacing.space200
            UI.Button {
                id: plainTarget
                text: "Plain tooltip"
                Bar.StyledToolTip { visible: plainTarget.hovered; text: "A short description" }
            }
            UI.Button {
                id: richTarget
                text: "Rich tooltip"
                UI.RichToolTip { visible: richTarget.hovered; title: "Rich tooltip"; text: "Supporting information with room for richer content." }
            }
        }
    }
}
