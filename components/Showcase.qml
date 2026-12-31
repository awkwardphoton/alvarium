pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import ".."
import "." as UI
import "universal" as Universal
import "../modules/bar" as Bar

Scope {
    id: app
    Component.onCompleted: ShellSettings.initialise()
    property string page: "buttons"
    readonly property var pages: [
        {id:"layouts",title:"Layouts",icon:"view_quilt"},
        {id:"styles",title:"Styles and tokens",icon:"palette"},
        {id:"aurafield",title:"Aura Field",icon:"blur_on"},
        {id:"assist",title:"Assist",icon:"blur_circular"},
        {id:"appbars",title:"App bars",icon:"toolbar"},
        {id:"badges",title:"Badges",icon:"notifications"},
        {id:"buttons",title:"Buttons and groups",icon:"touch_app"},
        {id:"iconbuttons",title:"Icon buttons",icon:"touch_app"},
        {id:"fabs",title:"Floating action buttons",icon:"edit"},
        {id:"splitbuttons",title:"Split buttons",icon:"arrow_drop_down"},
        {id:"segmentedbuttons",title:"Segmented buttons",icon:"view_week"},
        {id:"cards",title:"Cards",icon:"cards"},
        {id:"carousel",title:"Carousel",icon:"view_carousel"},
        {id:"checkbox",title:"Checkbox",icon:"check_box"},
        {id:"chips",title:"Chips",icon:"label"},
        {id:"datetime",title:"Date and Time pickers",icon:"calendar_month"},
        {id:"dialogs",title:"Dialogs",icon:"web_asset"},
        {id:"divider",title:"Divider",icon:"horizontal_rule"},
        {id:"lists",title:"Lists",icon:"list"},
        {id:"progress",title:"Loading and progress",icon:"progress_activity"},
        {id:"menus",title:"Menus",icon:"menu_open"},
        {id:"navigation",title:"Navigation rail",icon:"navigation"},
        {id:"navigationbar",title:"Navigation bar",icon:"bottom_navigation"},
        {id:"navigationdrawer",title:"Navigation drawer",icon:"menu"},
        {id:"radio",title:"Radio Button",icon:"radio_button_checked"},
        {id:"scrollbars",title:"Scroll Bars",icon:"swap_vert"},
        {id:"search",title:"Search",icon:"search"},
        {id:"shapes",title:"Shapes",icon:"shapes"},
        {id:"sheets",title:"Sheets",icon:"bottom_sheets"},
        {id:"sliders",title:"Sliders",icon:"tune"},
        {id:"snackbar",title:"Snackbar",icon:"notifications"},
        {id:"switch",title:"Switch",icon:"toggle_on"},
        {id:"tabs",title:"Tabs",icon:"tab"},
        {id:"textfields",title:"Text Fields",icon:"text_fields"},
        {id:"toolbars",title:"Toolbars",icon:"toolbar"},
        {id:"tooltips",title:"Tooltips",icon:"chat_bubble"}
    ]
    readonly property var current: pages.find(p => p.id === page)
    onPageChanged: Qt.callLater(() => { if (scroll.contentItem) scroll.contentItem.contentY = 0; })
    IpcHandler {
        target: "showcase"
        function open(): void {
            window.visible = true;
            window.requestActivate();
            Quickshell.execDetached(["hyprctl", "eval", 'hl.dispatch(hl.dsp.focus({window = "title:^Alvarium component showcase$"}))']);
        }
        function capture(path: string): void {
            showcaseContent.grabToImage(result => result.saveToFile(path));
        }
        function carouselPresentation(fullScreen: bool): void { if (fullScreen) window.showFullScreen(); else window.showNormal(); }
        function demoCarousel(): void { examples.demoCarousel(); }
        function recordCarousel(folder: string): void { examples.recordCarousel(folder); }
        function stopCarouselRecording(): void { examples.stopCarouselRecording(); }
        function carouselRecordingStatus(): string { return examples.carouselRecordingStatus(); }
        function captureFabMenu(path: string): void { examples.captureFabMenu(path); }
        function previewFabMenu(): void { examples.previewFabMenu(); }
        function previewMenu(grouped: bool): void { examples.previewMenu(grouped); }
        function captureMenu(path: string): void { examples.captureMenu(path); }
        function captureSearch(path: string): void { examples.captureSearch(path); }
        function previewSearch(fullScreen: bool): void { examples.previewSearch(fullScreen); }
        function captureNavigationRail(path: string): void { examples.captureNavigationRail(path); }
        function askAssistModel(): void { app.page = "assist"; windowScaffold.showDetail(); window.visible = true; assistGallery.askModel(); }
        function playAssistDemo(): void { app.page = "assist"; windowScaffold.showDetail(); window.visible = true; assistGallery.playDemo(); }
        function previewAuraField(show: bool): void { auraPreview.visible = show; }
        function captureAuraField(path: string): void {
            auraPreviewContent.grabToImage(result => result.saveToFile(path));
        }
        function showPage(pageId: string): void {
            const destination = pageId === "ambientloading" ? "aurafield" : pageId;
            if (app.pages.some(p => p.id === destination)) { app.page = destination; windowScaffold.showDetail(); }
            window.visible = true;
            window.requestActivate();
        }
    }
    Controls.ApplicationWindow {
        id: window
        visible: true
        width: Units.dp(1280)
        height: Units.dp(860)
        minimumWidth: Units.dp(360)
        minimumHeight: Units.dp(600)
        title: "Alvarium component showcase"
        color: UI.Theme.surface
        font: Typography.body.medium.font
        palette.window: UI.Theme.surface
        palette.windowText: UI.Theme.onSurface
        palette.text: UI.Theme.onSurface
        palette.buttonText: UI.Theme.onSurface
        palette.base: UI.Theme.surfaceContainerHigh
        palette.button: UI.Theme.secondaryContainer
        palette.highlight: UI.Theme.primary
        palette.highlightedText: UI.Theme.onPrimary
        Item {
            id: showcaseContent
            anchors.fill: parent
            Rectangle { anchors.fill: parent; color: UI.Theme.surface }
        UI.ListDetailScaffold {
            id: windowScaffold
            anchors.fill: parent
            contentMargin: 0
            paneSpacing: 0
            listPaneWidth: Units.dp(296)
            listTitle: "Alvarium components"
            detailTitle: app.current?.title ?? "Components"
            detailKey: app.page
            listContent: Rectangle {
                anchors.fill: parent
                color: UI.Theme.surfaceContainerLow
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Units.dp(16)
                    spacing: Spacing.space200
                    TypeText {
                        visible: windowScaffold.expanded
                        text: "Alvarium components"
                        typescale: Typography.title.large
                        color: UI.Theme.onSurface
                        Layout.topMargin: Units.dp(8)
                    }
                    TypeText {
                        text: "Component library"
                        typescale: Typography.body.small
                        color: UI.Theme.onSurfaceVariant
                    }
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Controls.ScrollView {
                            id: navigationScroll
                            anchors.fill: parent
                            contentWidth: availableWidth
                            clip: true
                            Controls.ScrollBar.vertical.policy: Controls.ScrollBar.AlwaysOff
                            Controls.ScrollBar.horizontal.policy: Controls.ScrollBar.AlwaysOff
                            UI.Lists {
                                width: navigationScroll.availableWidth
                                Repeater {
                                    model: app.pages
                                    delegate: UI.ListItem {
                                        required property var modelData
                                        text: modelData.title
                                        leadingIcon: modelData.icon
                                        checked: app.page === modelData.id
                                        onClicked: { app.page = modelData.id; windowScaffold.showDetail(); }
                                    }
                                }
                            }
                        }
                        UI.ScrollBar {
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            anchors.rightMargin: Units.dp(1)
                            visibility: "interact"
                            style: "standard"
                            flickable: navigationScroll.contentItem
                            visible: maximumScroll > 0
                            accessibleName: "Component navigation scroll bar"
                        }
                    }
                }
            }
            detailContent: ColumnLayout {
                anchors.fill: parent
                anchors.margins: UI.LayoutTokens.margin(windowScaffold.width)
                spacing: Spacing.space200
                TypeText {
                    visible: windowScaffold.expanded && app.page !== "progress"
                    text: app.current?.title ?? "Components"
                    typescale: Typography.headline.medium
                    color: UI.Theme.onSurface
                }
                TypeText {
                    visible: app.page !== "progress"
                    Layout.fillWidth: true
                    text: app.page === "styles" ? "Shared color, type, shape, spacing, elevation, icon and motion tokens." : app.page === "assist" ? "The look and motion of AI-assisted content." : "Explore the controls, shapes and interaction states."
                    typescale: Typography.body.medium
                    color: UI.Theme.onSurfaceVariant
                }
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Controls.ScrollView {
                        id: scroll
                        anchors.fill: parent
                        contentWidth: availableWidth
                        clip: true
                        Controls.ScrollBar.vertical.policy: Controls.ScrollBar.AlwaysOff
                        Controls.ScrollBar.horizontal.policy: Controls.ScrollBar.AlwaysOff
                        ColumnLayout {
                            width: scroll.availableWidth
                            spacing: Spacing.space300
                            UI.LayoutsGallery { Layout.fillWidth:true;visible:app.page === "layouts" }
                            UI.StylesGallery { Layout.fillWidth: true; visible: app.page === "styles" }
                            UI.ComponentGallery {
                                Layout.fillWidth: true
                                visible: app.page === "sliders" || app.page === "progress"
                                section: app.page
                            }
                            ColumnLayout {
                                visible: app.page === "aurafield"
                                Layout.fillWidth: true
                                spacing: Spacing.space200
                                TypeText {
                                    Layout.fillWidth: true
                                    text: "A softly moving, theme-colored aura behind a loading process."
                                    typescale: Typography.body.medium
                                    color: UI.Theme.onSurfaceVariant
                                    wrapMode: Text.WordWrap
                                }
                                UI.Button {
                                text: "View fullscreen"
                                onClicked: auraPreview.visible = true
                            }
                            Universal.AuraField {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: Units.dp(480)
                                    UI.LoadingIndicator {
                                        anchors.centerIn: parent
                                        size: Units.dp(80)
                                    }
                                }
                            }
                            UI.ShapesGallery {
                                Layout.fillWidth: true
                                visible: app.page === "shapes"
                            }
                            UI.AssistGallery {
                                id: assistGallery
                                Layout.fillWidth: true
                                visible: app.page === "assist"
                            }
                            UI.ShowcaseExamples {
                                id: examples
                                Layout.fillWidth: true
                                visible: app.page !== "layouts" && app.page !== "styles" && app.page !== "sliders" && app.page !== "progress" && app.page !== "shapes" && app.page !== "aurafield" && app.page !== "assist"
                                page: app.page
                            }
                        }
                    }
                    UI.ScrollBar {
                        anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            anchors.rightMargin: Units.dp(1)
                            visibility: "interact"
                            style: "standard"
                            flickable: scroll.contentItem
                        visible: maximumScroll > 0
                        accessibleName: "Showcase page scroll bar"
                    }
                }
            }
        }
        }
    }
    PanelWindow {
        id: auraPreview
        visible: false
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "alvarium-aura-field-preview"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        onVisibleChanged: if (visible) Qt.callLater(() => auraPreviewContent.forceActiveFocus())
        FocusScope {
            id: auraPreviewContent
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: auraPreview.visible = false
            Universal.AuraField {
                anchors.fill: parent
                UI.LoadingIndicator { anchors.centerIn: parent; size: Units.dp(80) }
            }
            UI.AppBarIconButton {
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: Units.dp(24)
                symbol: "close"
                iconColor: UI.Theme.onSurface
                accessibleName: "Close Aura Field"
                onClicked: auraPreview.visible = false
            }
        }
    }

}
