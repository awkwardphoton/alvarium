import QtQuick
import QtTest
import Quickshell
import Quickshell.Io
import "modules/bar" as Bar

// Muse's call video keeps moving: FFmpeg writes a made-up stream frame by
// frame the way the gadget does (one JPEG, replaced atomically, 25 a
// second), and the call screen's MuseVideoFrames keeps showing new ones
// instead of sticking on the first.
Scope {
    id: scope
    readonly property string frame: Quickshell.env("XDG_RUNTIME_DIR") + "/alvarium-muse-video-test/frame.jpg"
    Process {
        id: encoder
        running: true
        command: ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && exec ffmpeg -nostdin -v error -y -re -f lavfi -i testsrc2=size=320x640:rate=25 -t 8 -pix_fmt yuvj420p -q:v 4 -f image2 -update 1 -atomic_writing 1 \"$1\"", "sh", scope.frame]
    }
    FloatingWindow {
        visible: true; implicitWidth: 320; implicitHeight: 640
        Bar.MuseVideoFrames {
            id: video
            anchors.fill: parent
            property int swaps: 0
            onShownChanged: if (shown) swaps++
        }
        Timer { interval: 1000; running: true; onTriggered: video.source = scope.frame }
        Timer { interval: 300; running: true; onTriggered: tests.check() }
        TestCase {
            id: tests; when: false
            function check() {
                tryVerify(() => video.live, 5000, "the first frame shows");
                const start = video.swaps;
                wait(2000);
                const swaps = video.swaps - start;
                console.log("MUSE_VIDEO swaps in 2 s: " + swaps);
                // 25 frames a second come in; well over half should show.
                verify(swaps >= 25, "frames keep coming, got " + swaps);
                // A new call's stream starts clean.
                video.source = "";
                verify(!video.live);
                console.log("MUSE_VIDEO_RUNTIME_PASS"); Qt.quit();
            }
        }
    }
}
