import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// The first step: an illustration, a greeting that changes language now and
// then, and what the installer is about to do.
Item {
    id: root
    property var installer
    readonly property var backend: installer.backend
    readonly property bool wide: width >= Units.dp(820)
    readonly property var greetings: ["Hi there", "Hola", "Bonjour", "Hallo", "Ciao", "Olá", "Hej", "Merhaba", "Cześć", "Hei", "Salut", "Ahoj"]
    property int greeting: 0

    Timer {
        interval: 2600
        repeat: true
        running: root.visible && !Motion.reducedMotion
        onTriggered: greetingFade.start()
    }
    SequentialAnimation {
        id: greetingFade
        NumberAnimation { target: greetingText; property: "opacity"; to: 0; duration: Motion.durationShort4; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingFastEffects }
        ScriptAction { script: root.greeting = (root.greeting + 1) % root.greetings.length }
        NumberAnimation { target: greetingText; property: "opacity"; to: 1; duration: Motion.durationMedium2; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingDefaultEffects }
    }

    GridLayout {
        anchors.fill: parent
        anchors.margins: root.wide ? Units.dp(48) : Units.dp(28)
        columns: root.wide ? 2 : 1
        columnSpacing: Units.dp(48)
        rowSpacing: Units.dp(24)

        ShapeArt {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            Layout.maximumHeight: root.wide ? Units.dp(460) : Units.dp(220)
            Layout.alignment: Qt.AlignVCenter
            kind: root.visible ? "welcome" : ""
            animate: root.visible
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.alignment: Qt.AlignVCenter
            spacing: Units.dp(16)
            UI.TypeText {
                id: greetingText
                Layout.fillWidth: true
                text: root.greetings[root.greeting]
                typescale: Typography.display.medium
                color: UI.Theme.onSurface
            }
            UI.TypeText {
                Layout.fillWidth: true
                text: "Welcome to Alvarium"
                typescale: Typography.headline.small
                color: UI.Theme.primary
            }
            UI.TypeText {
                Layout.fillWidth: true
                text: root.installer.systemMode
                    ? "A Material desktop for Hyprland. This installs Arch Linux with Alvarium already set up: connect a mouse and the internet, choose a disk, and make your account."
                    : "A Material desktop for Hyprland. This sets up what Alvarium needs: packages, your Hyprland config, your name and photo, and, if you like, the login screen and other accounts."
                typescale: Typography.body.large
                color: UI.Theme.onSurfaceVariant
                wrapMode: Text.Wrap
            }
            UI.TypeText {
                Layout.fillWidth: true
                text: root.installer.systemMode
                    ? "Nothing is written to any disk until you press Install on the Review page."
                    : "Nothing changes until you press Install on the Review page. Anything that needs an administrator asks for the password once."
                typescale: Typography.body.medium
                color: UI.Theme.onSurfaceVariant
                wrapMode: Text.Wrap
            }
            // Test modes, so it is plain nothing real will happen.
            UI.Card {
                Layout.fillWidth: true
                visible: root.backend.dryRun || root.backend.prefix.length > 0
                color: UI.Theme.tertiaryContainer
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Units.dp(12)
                    UI.MaterialIcon { icon: "science"; color: UI.Theme.onTertiaryContainer }
                    UI.TypeText {
                        Layout.fillWidth: true
                        text: root.backend.prefix
                            ? "Test prefix: your files go under " + root.backend.prefix + ", and system changes are only described."
                            : "Dry run: every step says what it would do, and nothing is changed."
                        color: UI.Theme.onTertiaryContainer
                        typescale: Typography.body.medium
                        wrapMode: Text.Wrap
                    }
                }
            }
        }
    }
}
