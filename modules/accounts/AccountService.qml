import QtQuick
import Quickshell
import Quickshell.Io

// The accounts on this computer and their types, through scripts/alvarium-account.
// Reading runs the copy beside this file; changes run the installed,
// root-owned helper through pkexec, so an administrator's password is asked
// for (by PolkitPrompt) unless the change only restricts the caller.
Scope {
    id: root
    property var accounts: []
    property bool busy: false
    property string error: ""
    readonly property string currentUser: Quickshell.env("USER")
    readonly property var current: accounts.find(account => account.user === currentUser) ?? null
    // Overridable so tests can stand in for pkexec and the installed helper.
    property var reader: [decodeURIComponent(Qt.resolvedUrl("../../scripts/alvarium-account").toString().replace(/^file:\/\//, ""))]
    // The strix- helpers are the ones a computer set up before the rename to Alvarium has.
    function helper(name) {
        return ["sh", "-c", 'for h in "/usr/local/libexec/alvarium-$0" "/usr/local/libexec/strix-$0"; do '
            + 'if [ -x "$h" ]; then exec pkexec "$h" "$@"; fi; done; echo "The $0 helper is not installed" >&2; exit 127', name];
    }
    property var adminCommand: helper("account")
    property var restrictCommand: helper("account-restrict-self")
    // ok, and the error shown to the person when not.
    signal finished(bool ok, string message)

    // A refresh asked for while one is reading waits for it, rather than
    // being dropped and leaving the list out of date.
    property bool refreshQueued: false
    function refresh() { if (lister.running) refreshQueued = true; else lister.running = true; }
    function create(user, fullName, type, admin, password) {
        run(adminCommand.concat(["create", user, "--full-name", fullName, "--type", type], admin ? ["--admin"] : []), password + "\n");
    }
    function setType(user, type) { run(adminCommand.concat(["set-type", user, type]), ""); }
    function restrictSelf() { run(restrictCommand, ""); }

    function run(command, input) {
        if (busy) return;
        busy = true;
        error = "";
        changer.input = input;
        changer.output = "";
        changer.command = command;
        changer.running = true;
    }
    function explain(code, output) {
        if (/No such file|Cannot run program/i.test(output) || code === 127 && output.length === 0)
            return "Alvarium isn't installed for all accounts yet. Run: sudo scripts/install-alvarium-system";
        if (code === 126) return "Cancelled.";
        if (/Not authorized/i.test(output)) return "That needs an administrator.";
        return output.trim() || "Something went wrong.";
    }

    Process {
        id: lister
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.accounts = JSON.parse(text); } catch (error) { root.accounts = []; }
            }
        }
        command: root.reader.concat(["list"])
        onRunningChanged: if (!running && root.refreshQueued) { root.refreshQueued = false; Qt.callLater(root.refresh); }
    }
    Process {
        id: changer
        property string input: ""
        property string output: ""
        stdinEnabled: true
        onStarted: if (input.length) write(input)
        stderr: SplitParser { onRead: line => changer.output += line + "\n" }
        onExited: code => {
            root.busy = false;
            const ok = code === 0;
            root.error = ok ? "" : root.explain(code, output);
            root.refresh();
            root.finished(ok, root.error);
        }
    }
    Component.onCompleted: refresh()
}
