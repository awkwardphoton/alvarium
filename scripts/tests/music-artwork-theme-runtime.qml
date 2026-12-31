import QtQuick
import QtQuick.Controls as Controls
import QtTest
import Quickshell
import "."
import "components" as UI
import "modules/music" as Music
import "BaselineSchemes.js" as Baseline
Scope {
 Controls.ApplicationWindow {
    visible:true;width:700;height:500
    Music.MusicTheme { id:theme }
    UI.NavigationRail { id:rail;width:100;height:400;destinations:[{text:"Songs",icon:"music_note"}] }
    UI.Button { id:button;x:150;y:50;text:"Button" }
    UI.Dialog { id:dialog;title:"Metadata";enter:null;exit:null }
    Timer {interval:200;running:true;onTriggered:tests.check()}
    TestCase {
        id:tests;when:false
        function check() {
            const originalPalette=Colors.palette,originalSource=ColorSettings.source,originalSeed=ColorSettings.seedColor;
            const light=Object.assign({},Baseline.schemes.light,{primary:"#734100",surface_container:"#f4e4d8",inverse_surface:"#362f28"});
            const dark=Object.assign({},Baseline.schemes.dark,{primary:"#ffbb79",surface_container:"#292018",inverse_surface:"#efdfd1"});
            theme.palette={schemes:{light:light,dark:dark}};
            ColorSettings.mode="light";wait(20);
            verify(theme.hasArtworkPalette);verify(!Colors.exportSystemTheme);
            compare(UI.Theme.primary.toString(),light.primary);compare(Colors.primary.toString(),light.primary);
            compare(rail.containerColor.toString(),light.surface_container);
            compare(ToolTipStyle.backgroundColor.toString(),light.inverse_surface);
            dialog.open();wait(30);compare(UI.Theme.surfaceContainerHigh.toString(),light.surface_container_high);dialog.close();
            ColorSettings.mode="dark";wait(20);compare(UI.Theme.primary.toString(),dark.primary);compare(rail.containerColor.toString(),dark.surface_container);
            // A new album replaces every role; empty art returns to the shell palette.
            theme.palette={schemes:{light:Baseline.schemes.light,dark:Baseline.schemes.dark}};wait(20);compare(UI.Theme.primary.toString(),Baseline.schemes.dark.primary);
            theme.palette={};wait(20);verify(!theme.hasArtworkPalette);compare(Colors.palette,originalPalette);
            compare(ColorSettings.source,originalSource);compare(ColorSettings.seedColor,originalSeed);
            console.log("MUSIC_ARTWORK_THEME_RUNTIME_PASS");Qt.quit();
        }
    }
 }
}
