import QtQuick
import Quickshell.Io
import "../.."
import "../../ColorRoles.js" as Roles

// The light color scheme of one screensaver photo, from a small copy of it.
// Any failure falls back to the shell's light scheme.
QtObject {
    id: root
    property var photo: ({})
    property var scheme: ({})
    readonly property bool ready: scheme.secondary_container !== undefined
    readonly property string artwork: !photo || !photo.source ? "" : photo.remote ? photo.source + "=w256-h256" : photo.source
    onArtworkChanged: {
        scheme = ({});
        generator.running = false;
        Qt.callLater(() => {
            if (!root.artwork) return;
            generator.command = [decodeURIComponent(Qt.resolvedUrl("../../scripts/dynamic-colors").toString().replace(/^file:\/\//, "")),
                "--artwork", root.artwork, "--variant", ColorSettings.variant, "--contrast", String(ColorSettings.contrast)];
            generator.running = true;
        });
    }
    property Process generator: Process {
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.generator.command[2] !== root.artwork) return;
                try { root.scheme = Roles.validatePalette(JSON.parse(text)).schemes.light; }
                catch (error) { root.scheme = Colors.lightScheme; }
            }
        }
        onExited: exitCode => { if (exitCode !== 0 && root.generator.command[2] === root.artwork) root.scheme = Colors.lightScheme; }
    }
}
