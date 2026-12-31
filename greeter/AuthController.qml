import QtQuick

QtObject {
    id: root
    enum State { Inactive, Authenticating, ReadyToLaunch, Launching, Launched }
    property GreetdTransport transport: GreetdTransport {}
    property var service: transport
    property var command: []
    property var environment: []
    property bool active: false
    property bool awaitingResponse: false
    property bool canceling: false
    property bool launching: false
    property string pendingUser: ""
    signal prompt(string message, bool echo)
    signal information(string message, bool error)
    signal failed(string message, bool retryable)
    signal started()
    signal launchRequested()
    function begin(user) {
        if (launching || !user) return;
        if (!service.available) {
            if (service.configured && typeof service.reconnect === "function") {
                pendingUser=user;active=true;started();service.reconnect();
            } else failed("The login service is unavailable.", false);
            return;
        }
        pendingUser = user;
        if (service.state !== AuthController.Inactive) {
            canceling = true; active = false; awaitingResponse = false;
            service.cancelSession();
        } else startPending();
    }
    function startPending() {
        if (!pendingUser || service.state !== AuthController.Inactive) return;
        const user = pendingUser; pendingUser = "";
        canceling = false; active = true; awaitingResponse = false;
        started(); service.createSession(user);
    }
    function respond(value) {
        if (!active || canceling || !awaitingResponse || launching) return;
        awaitingResponse = false;
        service.respond(value);
    }
    function cancel() {
        if (launching) return;
        pendingUser = ""; awaitingResponse = false; active = false;
        if (service.state !== AuthController.Inactive) {
            canceling = true; service.cancelSession();
        } else canceling = false;
    }
    function fail(message, retryable) {
        if (canceling || !active) return;
        active = false; awaitingResponse = false; pendingUser="";
        failed(message || "Couldn’t sign in. Please try again.", !!retryable);
    }
    property Connections events: Connections {
        target: root.service
        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (!root.active || root.canceling || root.launching) return;
            if (responseRequired) {
                root.awaitingResponse = true;
                root.prompt(message || "Enter password", echoResponse);
            } else root.information(message, error);
        }
        function onAuthFailure(message) { root.fail(message, true); }
        function onError(error) { root.fail(error, false); }
        function onAvailableChanged() {
            if(root.service.available && root.pendingUser && !root.canceling)root.startPending();
        }
        function onStateChanged() {
            if (root.service.state === AuthController.Inactive && root.canceling) {
                root.canceling = false; root.startPending();
            }
        }
        function onReadyToLaunch() {
            if (!root.active || root.canceling || root.launching) return;
            if (!root.command.length) { root.cancel(); root.failed("No desktop session is selected.", false); return; }
            root.launching = true; root.awaitingResponse = false;
            root.launchRequested();
            root.service.launch(root.command, root.environment);
        }
    }
}
