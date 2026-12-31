pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../.."
import "../../components" as UI
import "../../components/assist" as Assist

// Introduces magic pointer mode when it's turned on: a card lit with assist
// energy, a large magic pointer acting out the wiggle, and what to do. Got it
// (or Esc) closes it; Don't show again also stops it coming back (setting
// "pointer" "introSeen").
PanelWindow {
    id: root
    property bool shown: false
    function open() {
        screen = Quickshell.screens.find(entry => entry.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        shown = true;
    }
    function close(forever) {
        if (forever) ShellSettings.set("pointer", "introSeen", true);
        shown = false;
    }

    visible: shown || card.visible
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "alvarium-magic-pointer-intro"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property var effects: Motion.fallback("default", "effects", Motion.scheme)

    Rectangle {
        anchors.fill: parent
        color: Colors.scrim
        opacity: root.shown ? 0.42 : 0
        Behavior on opacity { NumberAnimation { duration: root.effects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.effects.curve } }
        MouseArea { anchors.fill: parent; onClicked: root.close(false) }
    }

    UI.Reveal {
        id: card
        objectName: "magicPointerIntro"
        shown: root.shown
        anchors.centerIn: parent
        width: Math.min(Units.dp(460), parent.width - Units.dp(32))
        height: surface.implicitHeight
        focus: root.shown
        Keys.onEscapePressed: root.close(false)
        Keys.onReturnPressed: root.close(false)

        Assist.AssistSurface {
            id: surface
            width: parent.width
            assistState: "listening"
            color: Colors.surfaceContainer
            padding: Units.dp(24)
            spacing: Spacing.space200

            MagicPointerHero {
                Layout.fillWidth: true
                Layout.preferredHeight: Units.dp(220)
                running: root.shown
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Spacing.space100
                RowLayout {
                    spacing: Spacing.space100
                    Assist.AssistMark { size: Units.dp(20); assistState: "listening" }
                    UI.TypeText { text: "Magic pointer"; typescale: Typography.headline.small; color: Colors.onSurface }
                }
                UI.TypeText {
                    Layout.fillWidth: true
                    text: "Point at anything on your screen and ask about it. Wiggle the pointer, then click something or draw around it, "
                        + (Assistant.usesMuse ? "and " + Assistant.speakerName + " answers right there, through Muse."
                            : "and the assistant answers right there. It runs on your own computer.")
                    typescale: Typography.body.large
                    color: Colors.onSurfaceVariant
                    wrapMode: Text.WordWrap
                }
            }
            // The two moves, at a glance.
            Flow {
                Layout.fillWidth: true
                spacing: Spacing.space100
                Repeater {
                    model: [{icon: "swipe", text: "Wiggle to point"}, {icon: "keyboard_command_key", text: "Mod+G turns it off"}]
                    delegate: Rectangle {
                        id: hint
                        required property var modelData
                        implicitWidth: hintRow.implicitWidth + Units.dp(24)
                        implicitHeight: Units.dp(32)
                        radius: Units.md.sys.shape.corner.small
                        color: Colors.surfaceContainerHigh
                        RowLayout {
                            id: hintRow
                            anchors.centerIn: parent
                            spacing: Spacing.space100
                            UI.MaterialIcon { icon: hint.modelData.icon; iconSize: Units.dp(18); color: AssistStyle.tailFor("idle") }
                            UI.TypeText { text: hint.modelData.text; typescale: Typography.label.large; color: Colors.onSurface }
                        }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: Spacing.space100
                spacing: Spacing.space100
                UI.Button {
                    objectName: "magicPointerIntroNever"
                    variant: "text"
                    text: "Don't show again"
                    onClicked: root.close(true)
                }
                Item { Layout.fillWidth: true }
                UI.Button {
                    objectName: "magicPointerIntroOk"
                    text: "Got it"
                    onClicked: root.close(false)
                }
            }
        }
    }
}
