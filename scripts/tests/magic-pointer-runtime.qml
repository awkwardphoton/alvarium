import QtQuick
import QtTest
import Quickshell
import Quickshell.Io
import "modules/pointer" as Pointer

// The magic pointer without grim or a model: a sample screen stands in for
// the capture, picking an area crops exactly that part, the bar's state
// follows the mode and phase, asking an unreachable endpoint shows its error
// in the bubble, closing it keeps the mode, and the bar's icon turns it off. Uses a scratch state
// file, so your chats are untouched.
Scope {
    id: scope
    readonly property string folder: Quickshell.env("XDG_RUNTIME_DIR") + "/alvarium-pointer"
    Component.onCompleted: {
        Assistant.pathOverride = Quickshell.env("XDG_RUNTIME_DIR") + "/pointer-test-assistant.json";
        AssistService.endpoint = "http://127.0.0.1:9/v1";
        AssistService.serverUnit = "";
    }
    Pointer.MagicPointer { id: pointer }
    // A 480x270 sample "screen": red left half, blue right half.
    Process {
        id: painter
        running: true
        command: ["python3", "-I", "-c", "import sys, os\nfrom PIL import Image\nos.makedirs(sys.argv[1], exist_ok=True)\nimage = Image.new('RGB', (480, 270), 'red')\nimage.paste((0, 0, 255), (240, 0, 480, 270))\nimage.save(sys.argv[1] + '/sample.png')", scope.folder]
        onExited: tests.when = true
    }
    Process {
        id: inspector
        property string result: ""
        stdout: StdioCollector { onStreamFinished: inspector.result = text.trim() }
    }
    TestCase {
        id: tests
        name: "MagicPointer"
        when: false
        function test_flow() {
            // Turning the mode on introduces it, until Don't show again; turning
            // it off closes the intro. (Don't show again itself isn't pressed:
            // it would write your real settings.)
            MagicPointerState.introSeen = false;
            pointer.toggle();
            const intro = pointer.introCard;
            verify(intro.shown);
            pointer.toggle();
            verify(!intro.shown);
            verify(!MagicPointerState.armed);
            MagicPointerState.introSeen = true;
            // Mod+G turns the mode on: the bar shows it before anything is picked.
            pointer.toggle();
            verify(!intro.shown);
            verify(MagicPointerState.armed);
            verify(MagicPointerState.active);
            compare(pointer.phase, "idle");
            const screen = Quickshell.screens[0];
            pointer.targetScreen = screen;
            pointer.reserved = [0, 0, 0, 0];
            pointer.shot = scope.folder + "/sample.png";
            pointer.phase = "selecting";
            compare(MagicPointerState.phase, "selecting");
            verify(MagicPointerState.active);
            // The right quarter of the screen, in screen pixels: all blue.
            pointer.pickArea(Qt.rect(screen.width * 0.75, 0, screen.width * 0.25, screen.height / 2));
            compare(pointer.phase, "asking");
            tryVerify(() => pointer.crop.length > 0, 1000);
            inspector.command = ["python3", "-I", "-c", "import sys, time\nfrom PIL import Image\nfor _ in range(50):\n    try:\n        image = Image.open(sys.argv[1]); break\n    except OSError: time.sleep(0.1)\nprint(image.size[0], image.size[1], image.getpixel((5, 5)), image.getpixel((image.size[0] - 5, image.size[1] - 5)))", pointer.crop];
            inspector.running = true;
            tryVerify(() => inspector.result.length > 0, 8000);
            const scale = 480 / screen.width;
            compare(inspector.result, Math.round(screen.width * 0.25 * scale) + " " + Math.round(screen.height / 2 * scale) + " (0, 0, 255) (0, 0, 255)");
            pointer.ask("Explain this");
            compare(pointer.exchange.length, 1);
            compare(pointer.exchange[0].images[0], pointer.crop);
            tryVerify(() => pointer.replyState === "error", 15000);
            verify(pointer.reply.length > 0);
            // Closing the selection leaves the mode on; the bar's icon turns it off.
            pointer.cancel();
            compare(pointer.phase, "idle");
            verify(MagicPointerState.active);
            MagicPointerState.cancel();
            compare(MagicPointerState.phase, "idle");
            verify(!MagicPointerState.armed);
            verify(!MagicPointerState.active);
            console.log("MAGIC_POINTER_PASS");
            Qt.quit();
        }
    }
}
