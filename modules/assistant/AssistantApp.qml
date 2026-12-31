pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../.."
import "../../components" as UI

// The Assistant app ("Alvarium Assistant", scripts/launch-alvarium-app assistant):
// a collapsible sidebar of chats, and pages for the open chat, character
// cards, memory and the model. It runs inside the shell, so it shares chats
// with the Mod+A panel as they happen.
Scope {
    id: root
    property string page: "chat"
    property bool sidebarOpen: true
    property string renaming: ""

    function open() { window.visible = true; window.requestActivate(); }
    function chat(id) {
        if (id !== undefined) Assistant.newChat(id);
        page = "chat";
    }

    IpcHandler {
        target: "assistant-app"
        function open(): void { root.open(); }
        function show(page: string): void { root.page = page; root.open(); }
    }

    // Screenshots: the window steps aside while grim captures the monitor,
    // then comes back with the image attached.
    readonly property string shotFolder: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/alvarium-assistant"
    function screenshot() {
        if (shooter.running) return;
        shooter.monitor = Hyprland.focusedMonitor?.name ?? "";
        window.visible = false;
        shotDelay.restart();
    }
    Timer {
        id: shotDelay
        interval: 250
        onTriggered: {
            shooter.file = root.shotFolder + "/shot-" + Date.now() + ".png";
            shooter.command = ["sh", "-c", 'mkdir -p "$1" && chmod 700 "$1" && grim ${2:+-o "$2"} "$3"', "sh", root.shotFolder, shooter.monitor, shooter.file];
            shooter.running = true;
        }
    }
    Process {
        id: shooter
        property string file: ""
        property string monitor: ""
        onExited: exitCode => {
            root.open();
            if (exitCode === 0) chatPage.prompt.attach(file);
        }
    }

    ApplicationWindow {
        id: window
        title: "Alvarium Assistant"
        visible: false
        width: Units.dp(1120)
        height: Units.dp(780)
        minimumWidth: Units.dp(720)
        minimumHeight: Units.dp(480)
        color: Colors.surface

        RowLayout {
            anchors.fill: parent
            spacing: 0

            // Chats, and the other pages.
            Rectangle {
                id: sidebar
                objectName: "assistantSidebar"
                Layout.fillHeight: true
                Layout.preferredWidth: root.sidebarOpen ? Units.dp(300) : 0
                Behavior on Layout.preferredWidth {
                    enabled: !Motion.reducedMotion
                    NumberAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate }
                }
                visible: Layout.preferredWidth > 0.5
                clip: true
                color: Colors.surfaceContainerLow
                ColumnLayout {
                    width: Units.dp(300)
                    height: parent.height
                    spacing: Spacing.space100
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.margins: Units.dp(12)
                        Layout.bottomMargin: 0
                        UI.TypeText { Layout.fillWidth: true; Layout.leftMargin: Units.dp(8); text: "Assistant"; typescale: Typography.title.large; color: Colors.onSurface }
                    }
                    UI.Button {
                        objectName: "assistantAppNewChat"
                        Layout.fillWidth: true
                        Layout.leftMargin: Units.dp(12)
                        Layout.rightMargin: Units.dp(12)
                        symbol: "edit_square"
                        text: "New chat"
                        onClicked: root.chat(Assistant.defaultCharacter)
                    }
                    ListView {
                        id: chatList
                        objectName: "assistantChatList"
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.leftMargin: Units.dp(12)
                        Layout.rightMargin: Units.dp(12)
                        clip: true
                        spacing: Units.dp(2)
                        model: Assistant.chats
                        section.property: "updated"
                        delegate: Item {
                            id: chatItem
                            required property var modelData
                            width: ListView.view.width
                            implicitHeight: root.renaming === modelData.id ? renameField.implicitHeight + Units.dp(8) : row.implicitHeight
                            AssistantChatRow {
                                id: row
                                visible: root.renaming !== chatItem.modelData.id
                                width: parent.width
                                chat: chatItem.modelData
                                current: chatItem.modelData.id === Assistant.currentChat && root.page === "chat"
                                onClicked: { Assistant.openChat(chatItem.modelData.id); root.page = "chat"; }
                                onRenameRequested: root.renaming = chatItem.modelData.id
                                onDeleteRequested: Assistant.deleteChat(chatItem.modelData.id)
                            }
                            UI.TextField {
                                id: renameField
                                visible: root.renaming === chatItem.modelData.id
                                width: parent.width
                                text: Assistant.chatTitle(chatItem.modelData)
                                onVisibleChanged: if (visible) { forceActiveFocus(); selectAll(); }
                                onAccepted: { Assistant.renameChat(chatItem.modelData.id, text); root.renaming = ""; }
                                onActiveFocusChanged: if (!activeFocus && visible) root.renaming = ""
                                Keys.onEscapePressed: root.renaming = ""
                            }
                        }
                        add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Motion.fallback("default", "effects", Motion.scheme).duration } }
                        displaced: Transition { NumberAnimation { property: "y"; duration: Motion.duration(Motion.durationMedium1); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
                    }
                    UI.TypeText {
                        visible: Assistant.chats.length === 0
                        Layout.leftMargin: Units.dp(24)
                        text: "Your chats appear here."
                        typescale: Typography.body.medium
                        color: Colors.onSurfaceVariant
                    }
                    UI.Divider { Layout.fillWidth: true; Layout.leftMargin: Units.dp(12); Layout.rightMargin: Units.dp(12) }
                    Repeater {
                        model: [{id: "characters", text: "Characters", icon: "theater_comedy"}, {id: "memory", text: "Memory", icon: "bookmarks"}, {id: "model", text: "Model", icon: "memory"}]
                        delegate: AbstractButton {
                            id: navItem
                            required property var modelData
                            objectName: "assistantNav-" + modelData.id
                            Layout.fillWidth: true
                            Layout.leftMargin: Units.dp(12)
                            Layout.rightMargin: Units.dp(12)
                            implicitHeight: Units.dp(48)
                            hoverEnabled: true
                            checked: root.page === modelData.id
                            onClicked: root.page = modelData.id
                            Accessible.name: modelData.text
                            background: Rectangle {
                                radius: Units.fullRadius(width, height)
                                color: navItem.checked ? Colors.secondaryContainer : "transparent"
                                Rectangle {
                                    anchors.fill: parent
                                    radius: parent.radius
                                    color: Colors.onSurface
                                    opacity: StateLayer.opacityFor(navItem.enabled, navItem.down, navItem.visualFocus, navItem.hovered)
                                }
                                UI.FocusRing { targetRadius: parent.radius; shown: navItem.visualFocus }
                            }
                            contentItem: RowLayout {
                                spacing: Spacing.space150
                                UI.MaterialIcon { Layout.leftMargin: Units.dp(16); icon: navItem.modelData.icon; iconSize: Units.dp(24); color: navItem.checked ? Colors.onSecondaryContainer : Colors.onSurfaceVariant }
                                UI.TypeText {
                                    Layout.fillWidth: true
                                    text: navItem.modelData.text + (navItem.modelData.id === "memory" && Assistant.memories.length ? " · " + Assistant.memories.length : "")
                                    typescale: Typography.label.large
                                    color: navItem.checked ? Colors.onSecondaryContainer : Colors.onSurface
                                }
                            }
                        }
                    }
                    Item { Layout.preferredHeight: Units.dp(8) }
                }
            }

            // The page.
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                AssistantChatPage {
                    id: chatPage
                    anchors.fill: parent
                    visible: root.page === "chat"
                    sidebarOpen: root.sidebarOpen
                    onSidebarToggled: root.sidebarOpen = !root.sidebarOpen
                    onScreenshotRequested: root.screenshot()
                }
                Loader {
                    anchors.fill: parent
                    active: root.page !== "chat"
                    sourceComponent: root.page === "characters" ? charactersComponent : root.page === "memory" ? memoryComponent : modelComponent
                }
                UI.IconButton {
                    visible: root.page !== "chat" && !root.sidebarOpen
                    anchors { left: parent.left; top: parent.top; margins: Units.dp(8) }
                    size: 1
                    variant: "standard"
                    symbol: "left_panel_open"
                    accessibleName: "Show chats"
                    onClicked: root.sidebarOpen = true
                }
            }
        }
        Component { id: charactersComponent; AssistantCharactersPage { onChatRequested: id => root.chat(id) } }
        Component { id: memoryComponent; AssistantMemoryPage {} }
        Component { id: modelComponent; AssistantModelPage {} }
    }
}
