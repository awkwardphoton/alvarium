import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root
    readonly property bool configured: !!Quickshell.env("GREETD_SOCK")
    property bool available: false
    property int state: 0
    signal authMessage(string message, bool error, bool responseRequired, bool echoResponse)
    signal authFailure(string message)
    signal error(string error)
    signal readyToLaunch()
    function reconnect() {
        if (!configured || worker.running) return;
        worker.running = true;
    }
    function send(value) {
        if (!worker.running || !available) { error("The login service is unavailable."); return; }
        worker.write(JSON.stringify(value)+"\n");
    }
    function createSession(user) { send({type:"create_session",username:user}); }
    function cancelSession() { send({type:"cancel_session"}); }
    function respond(value) { send({type:"post_auth_message_response",response:value}); }
    function launch(command, environment) { send({type:"start_session",cmd:command,env:environment}); }
    property Process worker: Process {
        id: worker
        running: root.configured
        stdinEnabled: true
        command: ["python3",decodeURIComponent(Qt.resolvedUrl("transport.py").toString().replace(/^file:\/\//,""))]
        stdout: SplitParser {
            onRead: data => {
                let event;
                try { event=JSON.parse(data); }
                catch (_) { root.error("Invalid login service response."); return; }
                switch(event.event) {
                    case "connected": root.available=true; break;
                    case "state": root.state=event.state; break;
                    case "prompt": root.authMessage(event.message,false,true,event.echo); break;
                    case "information": root.authMessage(event.message,event.error,false,false); break;
                    case "failure": root.authFailure(event.message); break;
                    case "error": root.error(event.message); break;
                    case "fatal": root.available=false;root.state=0;root.error(event.message);break;
                    case "ready": root.readyToLaunch();break;
                    case "launched": Qt.quit();break;
                }
            }
        }
        onExited: code => {
            root.available=false;
            if(root.state!==4 && root.configured)root.error("The login service connection closed.");
        }
    }
}
