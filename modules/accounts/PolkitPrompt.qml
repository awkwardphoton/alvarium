pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Polkit
import "../.."
import "../../components" as UI

// Alvarium's polkit agent: when something asks for an administrator's
// password (adding an account, making someone a grown-up, or any other
// program using pkexec), this shows the request in an Alvarium dialog.
// Only one agent can run per session; the shell and the Welcome screen
// each start one.
Scope {
    id: root
    readonly property alias agent: agent
    readonly property var flow: agent.flow
    property string error: ""

    PolkitAgent { id: agent }

    Connections {
        target: agent
        function onIsActiveChanged() {
            if (agent.isActive) root.open();
            else dialog.close();
        }
    }
    Connections {
        target: root.flow
        ignoreUnknownSignals: true
        function onAuthenticationFailed() {
            root.error = "That password didn't work. Try again.";
            password.text = "";
            password.forceActiveFocus();
        }
        function onIsResponseRequiredChanged() {
            if (root.flow?.isResponseRequired) password.forceActiveFocus();
        }
    }

    function open() {
        error = "";
        password.text = "";
        window.visible = true;
        Qt.callLater(() => { dialog.open(); password.forceActiveFocus(); });
    }
    function submit() {
        if (!flow || !flow.isResponseRequired || password.text.length === 0) return;
        error = "";
        flow.submit(password.text);
        password.text = "";
    }

    PanelWindow {
        id: window
        visible: false
        screen: Quickshell.screens[0] ?? null
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "alvarium-polkit"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        Rectangle {
            anchors.fill: parent
            color: Colors.scrim
            opacity: dialog.opened ? 0.4 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: Motion.fallback("default", "effects", Motion.scheme).duration
                    easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingDefaultEffects
                }
            }
        }

        UI.Dialog {
            id: dialog
            objectName: "polkitDialog"
            parent: window.contentItem
            width: Math.min(Units.dp(440), window.width - Units.dp(48))
            symbol: "admin_panel_settings"
            title: "Administrator password"
            supportingText: root.flow?.message ?? ""
            acceptText: "Allow"
            rejectText: "Cancel"
            acceptEnabled: !!root.flow && root.flow.isResponseRequired && password.text.length > 0
            closeOnAccept: false
            closePolicy: Controls.Popup.CloseOnEscape
            onAccepted: root.submit()
            onRejected: root.flow?.cancelAuthenticationRequest()
            onClosed: {
                window.visible = false;
                if (root.flow && !root.flow.isCompleted) root.flow.cancelAuthenticationRequest();
            }

            // With more than one administrator, choose whose password.
            UI.ComboBox {
                visible: (root.flow?.identities?.length ?? 0) > 1
                Layout.fillWidth: true
                model: Array.from(root.flow?.identities ?? []).map(identity => identity.displayName ?? String(identity))
                onActivated: index => root.flow.selectedIdentity = Array.from(root.flow.identities)[index]
                Accessible.name: "Administrator"
            }
            UI.TextField {
                id: password
                objectName: "polkitPassword"
                Layout.fillWidth: true
                label: (root.flow?.inputPrompt ?? "").replace(/:\s*$/, "") || "Password"
                leadingIcon: "lock"
                echoMode: root.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                enabled: !!root.flow && root.flow.isResponseRequired
                error: root.error.length > 0
                supportingText: root.error || (root.flow?.supplementaryIsError ? "" : root.flow?.supplementaryMessage ?? "")
                onAccepted: root.submit()
            }
        }
    }
}
