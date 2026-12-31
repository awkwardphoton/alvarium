pragma ComponentBehavior: Bound
import QtQuick
import "../../components" as UI
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../.."

PanelWindow {
    id: root
    property var triggerItem: null
    property string requestedScreen: ""
    property string pendingAction: ""
    property string executeAfterClose: ""
    visible: false
    screen: Quickshell.screens.find(output => output.name === root.requestedScreen)
        ?? triggerItem?.QsWindow.window?.screen ?? Quickshell.screens[0] ?? null
    Connections {
        target: PowerActions
        function onMenuRequested(screenName) { root.requestedScreen = screenName; root.open(); }
    }
    implicitWidth: Units.dp(360) + ElevationStyle.panelPadding * 2
    implicitHeight: Units.dp(420) + ElevationStyle.panelPadding * 2
    mask: Region { item: surface }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "alvarium-power-menu"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    function open() {
        exitMotion.stop();
        pendingAction = "";
        executeAfterClose = "";
        visible = true;
        PanelEffects.show(root);
        surface.opacity = 0;
        surface.scale = 0.92;
        enterMotion.restart();
        armGrab.restart();
        surface.forceActiveFocus();
    }
    function close() {
        if (!visible || exitMotion.running) return;
        enterMotion.stop();
        PanelEffects.hide(root);
        exitMotion.restart();
    }
    function choose(action) {
        if (action === "poweroff" || action === "reboot") pendingAction = action;
        else { executeAfterClose = action; close(); }
    }
    function execute(action) {
        if (action === "lock") PowerActions.lockRequested();
        else if (action === "logout")
            Quickshell.execDetached(["hyprctl", "eval", "hl.dispatch(hl.dsp.exit())"]);
        else if (action === "poweroff" || action === "reboot")
            Quickshell.execDetached(["systemctl", action]);
    }
    onVisibleChanged: if (!visible) {
        PanelEffects.hide(root);
        armGrab.stop();
        grab.active = false;
    }
    Connections { target: PanelEffects; function onCloseRequested() { root.close(); } }
    HyprlandFocusGrab {
        id: grab
        windows: [root, root.triggerItem?.QsWindow.window].filter(window => window != null)
        onCleared: root.close()
    }
    Timer { id: armGrab; interval: 200; onTriggered: if (root.visible && !exitMotion.running) grab.active = true }
    ParallelAnimation {
        id: enterMotion
        NumberAnimation { target: surface; property: "scale"; to: 1; duration: Motion.duration(Motion.durationMedium4); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate }
        NumberAnimation { target: surface; property: "opacity"; to: 1; duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
    }
    ParallelAnimation {
        id: exitMotion
        NumberAnimation { target: surface; property: "scale"; to: 0.92; duration: Motion.duration(Motion.durationShort4); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedAccelerate }
        NumberAnimation { target: surface; property: "opacity"; to: 0; duration: Motion.duration(Motion.durationShort4); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
        onFinished: {
            const action = root.executeAfterClose;
            root.executeAfterClose = "";
            root.visible = false;
            if (action) root.execute(action);
        }
    }
    Rectangle {
        id: surface
        anchors.fill: parent
        anchors.margins: ElevationStyle.panelPadding
        radius: Units.md.sys.shape.corner.extraExtraLarge
        color: Colors.darkSurface
        SurfaceElevation {
            anchors.fill: parent
            z: -1
            radius: surface.radius
            level: ElevationStyle.powerMenuLevel
        }
        enabled: !exitMotion.running
        focus: true
        Keys.onEscapePressed: {
            if (root.pendingAction) root.pendingAction = "";
            else root.close();
        }
        GridLayout {
            anchors.centerIn: parent
            columns: 2
            rowSpacing: Units.dp(28)
            columnSpacing: Units.dp(28)
            visible: !root.pendingAction
            Repeater {
                model: [
                    {label: "Lock", icon: "lock", action: "lock"},
                    {label: "Log out", icon: "logout", action: "logout"},
                    {label: "Power off", icon: "power_settings_new", action: "poweroff"},
                    {label: "Restart", icon: "restart_alt", action: "reboot"}
                ]
                delegate: Column {
                    id: option
                    required property var modelData
                    spacing: Units.dp(12)
                    Button {
                        width: Units.dp(120)
                        height: width
                        Accessible.name: option.modelData.label
                        onClicked: root.choose(option.modelData.action)
                        background: Rectangle {
                            radius: width / 2
                            color: parent.hovered ? Colors.darkSurfaceContainerHighest : Colors.darkSurfaceContainerHigh
                        }
                        contentItem: UI.MaterialIcon {
                            icon: option.modelData.icon
                            iconSize: Units.dp(32)
                            color: Colors.darkOnSurface
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                    UI.TypeText {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: option.modelData.label
                        typescale: Typography.title.medium
                        color: Colors.darkOnSurface
                    }
                }
            }
        }
        ColumnLayout {
            anchors.centerIn: parent
            width: parent.width - Units.dp(48)
            spacing: Units.dp(20)
            visible: root.pendingAction !== ""
            UI.MaterialIcon {
                Layout.alignment: Qt.AlignHCenter
                icon: root.pendingAction === "reboot" ? "restart_alt" : "power_settings_new"
                iconSize: Units.dp(48)
                color: Colors.darkOnSurface
            }
            UI.TypeText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: root.pendingAction === "reboot" ? "Restart your computer?" : "Power off your computer?"
                color: Colors.darkOnSurface
                typescale: Typography.title.large
                wrapMode: Text.WordWrap
            }
            UI.TypeText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: "Save your work before continuing."
                color: Colors.darkOnSurfaceVariant
                typescale: Typography.body.medium
            }
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: Units.dp(12)
                Button {
                    text: "Cancel"
                    implicitHeight: Units.dp(40)
                    implicitWidth: Units.dp(100)
                    onClicked: root.pendingAction = ""
                    background: Rectangle { radius: Units.md.sys.shape.corner.large; color: Colors.darkSurfaceContainerHigh }
                    contentItem: Text { text: parent.text; font.family: "Roboto"; color: Colors.darkOnSurface; horizontalAlignment: Text.AlignHCenter }
                }
                Button {
                    text: root.pendingAction === "reboot" ? "Restart" : "Power off"
                    implicitHeight: Units.dp(40)
                    implicitWidth: Units.dp(100)
                    onClicked: { root.executeAfterClose = root.pendingAction; root.close(); }
                    background: Rectangle { radius: Units.md.sys.shape.corner.large; color: Colors.darkPrimary }
                    contentItem: Text { text: parent.text; font.family: "Roboto"; color: Colors.darkOnPrimary; horizontalAlignment: Text.AlignHCenter }
                }
            }
        }
    }
}
