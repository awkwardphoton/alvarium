import Quickshell
import Quickshell.Io
import QtQuick
import "modules/bar"
import "modules/lock"
import "modules/settings"
import "modules/desktop"
import "modules/accounts"
import "modules/assistant"
import "modules/pointer"
import "modules/remote"
import "modules/lyrics"

ShellRoot {
    Component.onCompleted: {NotificationCenter.enabled=true;LiveNotifications.enabled=true;ShellSettings.initialise();ClipboardHistory.watching=true;}
    SettingsApp {}
    // The Assistant app: chats, characters, memory and model.
    AssistantApp {}
    // The magic pointer: wiggle, or Mod+G, then point at something to ask about it.
    MagicPointer {}
    // What the Muse gadget (scripts/muse-gadget) may read and control.
    RemoteControl {}
    // Answers administrator password requests (pkexec) for this session.
    PolkitPrompt {}
    IpcHandler {
        target: "shell"
        function reload(): void { reloadTimer.restart(); }
    }
    Timer {
        id: reloadTimer
        interval: 50
        onTriggered: Quickshell.reload(false)
    }
    PanelBackdrop {}
    VolumePopup {}
    NotificationPopups {}
    ShellSnackbar {}
    CaptureToolbar {}
    DesksOverview {}
    DesktopWidgets {}
    PipDock {}
    // Floating synced lyrics for what is playing (`lyrics toggle`, or the now-playing card).
    LyricsWindow {}
    // A call with your Muse: its floating window, and the call bar it
    // minimises to.
    MuseCallWindow {}
    MuseCallBar {}
    StartupVeil {}
    PowerMenu { id: powerMenu }
    IpcHandler {
        target: "power-menu"
        function toggle(): void { if (powerMenu.visible) powerMenu.close(); else powerMenu.open(); }
    }
    LockScreen {}

    Variants {
        model: Quickshell.screens
        delegate: TopBar {
            required property var modelData
            screen: modelData
        }
    }

    // Mod+V: clipboard history, on the focused screen (scripts/clipboard-panel).
    Variants {
        model: Quickshell.screens
        delegate: ClipboardPanel {
            required property var modelData
            screen: modelData
        }
    }
    // Mod+.: the emoji picker, on the focused screen (scripts/emoji-picker).
    Variants {
        model: Quickshell.screens
        delegate: EmojiPicker {
            required property var modelData
            screen: modelData
        }
    }

    // Mod+A: the assistant, on the focused screen (scripts/assistant).
    Variants {
        model: Quickshell.screens
        delegate: AssistantPanel {
            required property var modelData
            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens
        delegate: Shelf {
            required property var modelData
            screen: modelData
        }
    }
}
