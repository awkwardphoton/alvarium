pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import ".."
import "." as UI

ColumnLayout {
    id: root
    readonly property var layouts: ["multiBrowse","uncontained","uncontainedMultiAspect","hero","centerAlignedHero","fullScreen"]
    readonly property var names: ["Multi-browse","Uncontained","Uncontained · mixed aspect ratios","Hero","Centre-aligned hero","Full-screen"]
    property int variantIndex: 0
    property string selection: "Drag horizontally, use Shift+wheel, or use the arrow keys."
    property int demoStep: 0
    property bool recording: false
    property bool capturing: false
    property string recordingFolder: ""
    property var frames: []
    property int frameNumber: 0
    readonly property var specimens: [
        {title:"Discover",subtitle:"A wider perspective",icon:"landscape",aspectRatio:1.78,containerColor:UI.Theme.primaryContainer,contentColor:UI.Theme.onPrimaryContainer},
        {title:"Explore",subtitle:"Find your next favourite",icon:"forest",aspectRatio:0.75,containerColor:UI.Theme.tertiaryContainer,contentColor:UI.Theme.onTertiaryContainer},
        {title:"Create",subtitle:"Make room for new ideas",icon:"palette",aspectRatio:1,containerColor:UI.Theme.secondaryContainer,contentColor:UI.Theme.onSecondaryContainer},
        {title:"Unwind",subtitle:"Take a moment",icon:"water",aspectRatio:1.33,containerColor:UI.Theme.primaryContainer,contentColor:UI.Theme.onPrimaryContainer},
        {title:"Wander",subtitle:"Follow your curiosity",icon:"hiking",aspectRatio:0.56,containerColor:UI.Theme.tertiaryContainer,contentColor:UI.Theme.onTertiaryContainer},
        {title:"Imagine",subtitle:"Something different",icon:"auto_awesome",aspectRatio:1.5,containerColor:UI.Theme.secondaryContainer,contentColor:UI.Theme.onSecondaryContainer},
        {title:"Recharge",subtitle:"A fresh start",icon:"wb_sunny",aspectRatio:1,containerColor:UI.Theme.primaryContainer,contentColor:UI.Theme.onPrimaryContainer}
    ]
    function demo() { demoStep=0; variantIndex=0; specimen.goTo(0,false); demoTimer.restart(); }
    function record(folder) { frames=[]; frameNumber=0; recordingFolder=folder; recording=true; demo(); }
    function stopRecording() { recording=false; demoTimer.stop(); }
    Timer {
        id: demoTimer
        interval: 1100; repeat: true
        onTriggered: {
            root.demoStep++;
            const step = root.demoStep % 4;
            if (step === 0) {
                if (root.variantIndex === root.layouts.length-1) { stop(); return; }
                root.variantIndex++; specimen.goTo(0,false);
            } else if (step === 3) specimen.previous(); else specimen.next();
        }
    }
    Timer {
        interval: 32; repeat: true; running: root.recording
        onTriggered: {
            if (root.capturing) return;
            root.capturing=true;
            const number=root.frameNumber++, time=Date.now();
            const path=root.recordingFolder + "/frame-" + String(number).padStart(5,"0") + ".png";
            stage.grabToImage(result => {
                if (result.saveToFile(path)) root.frames.push({file:path,time:time});
                root.capturing=false;
            });
        }
    }
    spacing: Spacing.space200
    TypeText { Layout.fillWidth: true; text: "Carousels show a collection of items that can be scrolled on and off the screen"; typescale: Typography.body.large; color: UI.Theme.onSurfaceVariant; wrapMode: Text.Wrap }
    Rectangle {
        id: stage
        Layout.fillWidth: true
        Layout.maximumWidth: Units.dp(1100)
        implicitHeight: stageContent.implicitHeight + Units.dp(40)
        radius: Units.md.sys.shape.corner.extraLarge
        color: UI.Theme.surfaceContainerLow
        ColumnLayout {
            id: stageContent
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: Units.dp(20)
            spacing: Spacing.space200
            RowLayout {
                Layout.fillWidth: true
                TypeText { Layout.fillWidth: true; Layout.minimumWidth: 0; elide: Text.ElideRight; text: root.names[root.variantIndex]; typescale: Typography.title.large; color: UI.Theme.onSurface }
                UI.ComboBox { model: root.names; Layout.preferredWidth: Units.dp(300); currentIndex: root.variantIndex; onActivated: { demoTimer.stop(); root.variantIndex=currentIndex; } }
            }
            UI.Carousel {
                id: specimen
                Layout.fillWidth: true; Layout.preferredHeight: Units.dp(300)
                model: root.specimens
                layout: root.layouts[root.variantIndex]
                maximumItemWidth: Units.dp(280)
                onActivated: (index,item) => root.selection = "Selected “" + item.title + "” · item " + (index+1)
            }
            RowLayout {
                Layout.fillWidth: true
                UI.Button { text: "Previous"; enabled: !specimen.atBeginning; onClicked: { demoTimer.stop(); specimen.previous(); } }
                UI.Button { text: "Next"; enabled: !specimen.atEnd; onClicked: { demoTimer.stop(); specimen.next(); } }
                TypeText { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: (specimen.currentIndex+1) + " / " + specimen.count; typescale: Typography.label.large; color: UI.Theme.onSurfaceVariant }
                UI.Button { text: demoTimer.running ? "Stop demo" : "Play demo"; onClicked: { if (demoTimer.running) demoTimer.stop(); else root.demo(); } }
            }
            TypeText { Layout.fillWidth: true; text: root.selection; typescale: Typography.body.small; color: UI.Theme.onSurfaceVariant; wrapMode: Text.Wrap }
        }
    }
    TypeText { Layout.fillWidth: true; text: "Six layouts · 28dp item corners · 8dp gaps · 16dp horizontal and 8dp vertical padding (full-screen uses no padding and a 16dp gap). Items resize and mask continuously as they move through the contained layouts."; typescale: Typography.body.medium; color: UI.Theme.onSurfaceVariant; wrapMode: Text.Wrap }
    UI.Carousel { Layout.fillWidth: true; Layout.maximumWidth: Units.dp(720); itemHeight: Units.dp(100); enabled: false; model: root.specimens; accessibleName: "Disabled carousel" }
}
