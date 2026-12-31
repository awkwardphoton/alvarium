import QtQuick
import QtQuick.Controls as Controls
import QtTest
import Quickshell
import "components" as UI
Scope {
    Controls.ApplicationWindow {
        visible: true; width: 900; height: 500
        UI.Carousel { id: carousel; anchors.fill: parent; model:[{title:"One"},{title:"Two"},{title:"Three"},{title:"Four"},{title:"Five"},{title:"Six"}] }
        Timer { interval: 100; running: true; onTriggered: tests.check() }
        TestCase {
            id: tests; when: false
            function check() {
                compare(carousel.count,6);
                for (const layout of ["multiBrowse","hero","centerAlignedHero","uncontained","uncontainedMultiAspect","fullScreen"]) {
                    carousel.layout=layout; wait(20);
                    carousel.goTo(0,false); compare(carousel.currentIndex,0);
                    carousel.goTo(2); tryCompare(carousel,"moving",false,2000);
                    verify(carousel.currentIndex >= 1);
                    for (let i=0;i<carousel.count;i++) { verify(carousel.geometry(i).w > 0); verify(isFinite(carousel.geometry(i).x)); }
                    carousel.goTo(0,false); carousel.forceActiveFocus(); keyClick(Qt.Key_Right);
                    tryCompare(carousel,"moving",false,2000); verify(carousel.currentIndex >= 1);
                }
                carousel.layout="hero"; wait(20); carousel.goTo(0,false);
                mousePress(carousel,700,180,Qt.LeftButton);
                mouseMove(carousel,600,180,30); mouseMove(carousel,450,180,30); mouseMove(carousel,250,180,30);
                mouseRelease(carousel,250,180,Qt.LeftButton);
                tryVerify(() => carousel.currentIndex > 0,2000);
                carousel.model=[]; compare(carousel.count,0); carousel.next();
                console.log("CAROUSEL_RUNTIME_PASS"); Qt.quit();
            }
        }
    }
}
