import QtQuick
import "../.."
import "../../components" as UI

// Buttons over the desktop while editing widgets: open the picker, or finish.
// Bind `shown`; the bar drops in from above as it fades.
UI.Reveal {
    id: root
    signal widgetsRequested()
    signal doneRequested()
    implicitWidth: buttons.implicitWidth
    implicitHeight: buttons.implicitHeight
    hiddenScale: 0.8
    speed: "fast"
    transform: Translate { y: root.shown ? 0 : -Units.dp(16); Behavior on y { enabled: !Motion.reducedMotion; SpringAnimation { spring: Motion.qtSpring(root.spring.stiffness); damping: root.spring.damping } } }
    Row {
        id: buttons
        spacing: Units.dp(8)
        UI.Button {
            objectName: "openWidgetPicker"
            variant: "tonal"
            symbol: "widgets"
            text: "Widgets"
            onClicked: root.widgetsRequested()
        }
        UI.Button {
            variant: "filled"
            symbol: "check"
            text: "Done"
            onClicked: root.doneRequested()
        }
    }
}
