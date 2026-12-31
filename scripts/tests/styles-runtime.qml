import QtQuick
import QtQuick.Controls as Controls
import QtTest
import Quickshell
import "."
import "components" as UI
import "ColorRoles.js" as Roles
import "BaselineSchemes.js" as Baseline
Scope {
    Controls.ApplicationWindow {
        id: window
        visible:true;width:1200;height:900
        UI.StylesGallery {id:gallery;width:1100}
        UI.TypeText {id:text;typescale:Typography.body.medium;text:"Type sample"}
        UI.Progress {id:progress;seek:true;width:200;value:0.2}
        UI.LoadingIndicator {id:loader}
        UI.ViewTransition {id:transition;width:200;height:100}
        Timer {interval:200;running:true;onTriggered:checks.check()}
        TestCase {
            id:checks;when:false
            function check() {
                compare(Units.dp(16),16);compare(Typography.body.medium.font.pixelSize,14);
                compare(Typography.display.large.tracking,-0.25);
                compare(Typography.md.sys.typescale.emphasized["title-medium"].wght,600);
                compare(Typography.emphasized.label.small.weight,700);
                compare(text.lineHeight,Typography.body.medium.lineHeightPixels);
                compare(ShapeStyle.corners("largeStart",88,64,false).topLeft,16);compare(ShapeStyle.corners("largeStart",88,64,true).topLeft,0);
                compare(Units.fullRadius(52,32),16);compare(Units.nestedRadius(28,16),12);
                compare(Spacing.space125,10);compare(Spacing.md.sys.measurement.space100,8);
                compare(ElevationStyle.height(3),6);compare(StateLayer.disabledContent,0.38);
                compare(Motion.expressive.defaultSpatial.stiffness,380);compare(Motion.standard.fastSpatial.stiffness,1400);
                Motion.scheme="expressive";compare(Motion.springDefaultSpatialStiffness,380);compare(Motion.md.sys.motion.spring.fast.spatial.damping,.6);Motion.scheme="standard";
                compare(Motion.fallback("slow","spatial","expressive").duration,650);
                compare(Roles.contrast("#000000","#ffffff"),21);
                Roles.validatePalette({schemes:Baseline.schemes});
                var invalid=false;try {Roles.validatePalette({schemes:{light:{primary:"#ffffff"}}});}catch(e){invalid=true;}verify(invalid);
                for(var mode of ["light","dark"])for(var pair of Roles.pairs(Baseline.schemes[mode]))verify(pair.ratio>=3,mode+" "+pair.background);
                Units.scale=1.25;Units.fontScale=1.2;compare(Units.dp(16),20);compare(Typography.body.medium.font.pixelSize,21);
                compare(Units.sp(.5),.75);Units.scale=1;Units.fontScale=1;
                Typography.languageHeight="large";compare(Typography.body.medium.lineHeightPixels,26);Typography.languageHeight="small";
                compare(MaterialSymbols.normalized({FILL:2,wght:900,GRAD:-100,opsz:2}).opsz,20);
                Motion.reducedMotion=true;compare(Motion.duration(400),0);verify(!transition.motionEnabled);progress.value=.8;compare(progress.displayedPosition,.8);
                Motion.reducedMotion=false;compare(Motion.duration(400),400);
                verify(gallery.implicitHeight>2000);
                console.log("STYLES_RUNTIME_PASS");Qt.quit();
            }
        }
    }
}
