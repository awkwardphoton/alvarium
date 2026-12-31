import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../.."
import "../../components" as UI

// Sound Studio's editor: edit the sound tokens and hear the result. Every
// change re-renders the waveform through scripts/alvarium-sounds, so what you
// hear is exactly what the build writes. Save writes the tokens and rebuilds
// every sound; until then nothing outside the studio changes. Used by its own
// window and by the System sounds page in Settings; when narrow, the sounds
// move into a menu.
Item {
    id: root
    // The working copy of the tokens' sound section, and the saved one as text.
    property var doc: null
    property string savedText: ""
    property string selected: ""
    readonly property bool dirty: doc !== null && JSON.stringify(doc) !== savedText
    readonly property var item: doc?.sounds?.[selected] ?? null
    readonly property var soundNames: doc ? Object.keys(doc.sounds) : []
    property var preview: ({})
    property var errors: []
    property string message: ""
    property bool playRequested: false
    property bool previewPending: false
    readonly property string script: decodeURIComponent(Qt.resolvedUrl("../../scripts/alvarium-sounds").toString().replace(/^file:\/\//, ""))
    readonly property string tokensPath: decodeURIComponent(Qt.resolvedUrl("../../design-system/tokens.json").toString().replace(/^file:\/\//, ""))

    function clone(value) { return JSON.parse(JSON.stringify(value)); }
    // Every change goes through here: copy, change, refresh the preview.
    function edit(change) {
        const next = clone(doc);
        change(next);
        doc = next;
        refresh(false);
    }
    function setRecipe(key, value) { edit(next => next.sounds[selected][key] = value); }
    function toggleNote(note) {
        edit(next => {
            const notes = next.sounds[selected].notes;
            const at = notes.indexOf(note);
            if (at >= 0) notes.splice(at, 1); else notes.push(note);
        });
    }
    function uniqueName(base) {
        let name = base, count = 2;
        while (doc.sounds[name]) name = base + "-" + count++;
        return name;
    }
    function addSound() {
        const name = uniqueName(selected ? selected + "-copy" : "new-sound");
        edit(next => next.sounds[name] = clone(item ?? {timbre: Object.keys(next.timbres)[0], envelope: Object.keys(next.envelopes)[0],
            notes: ["C5"], stagger: Object.keys(next.stagger)[0], level: Object.keys(next.levels)[0]}));
        selected = name;
    }
    function removeSound() {
        if (soundNames.length < 2) return;
        const index = soundNames.indexOf(selected);
        edit(next => delete next.sounds[selected]);
        selected = soundNames[Math.min(index, soundNames.length - 1)];
    }
    // Renames in place, keeping the sounds in order.
    function rename(name) {
        if (name === selected || !/^[a-z][a-z0-9]*(-[a-z0-9]+)*$/.test(name) || doc.sounds[name]) return false;
        const old = selected;
        edit(next => {
            const sounds = {};
            for (const key of Object.keys(next.sounds)) sounds[key === old ? name : key] = next.sounds[key];
            next.sounds = sounds;
        });
        selected = name;
        return true;
    }
    function revert() { doc = JSON.parse(savedText); if (!doc.sounds[selected]) selected = Object.keys(doc.sounds)[0]; refresh(false); }

    // Notes of the key within its range, as the generator checks them.
    readonly property var noteNames: ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
    readonly property var modes: ({major: [0, 2, 4, 5, 7, 9, 11], minor: [0, 2, 3, 5, 7, 8, 10], majorPentatonic: [0, 2, 4, 7, 9], minorPentatonic: [0, 3, 5, 7, 10]})
    function midi(note) {
        const match = /^([A-G])([#b]?)(\d)$/.exec(note);
        return match ? noteNames.indexOf(match[1]) + (match[2] === "#" ? 1 : match[2] === "b" ? -1 : 0) + (Number(match[3]) + 1) * 12 : -1;
    }
    readonly property var allowedNotes: {
        if (!doc) return [];
        const root_ = (midi(doc.scale.root + "4") % 12 + 12) % 12, degrees = modes[doc.scale.mode] ?? [];
        const list = [];
        for (let number = midi(doc.scale.lowest); number <= midi(doc.scale.highest); number++)
            if (degrees.includes(((number - root_) % 12 + 12) % 12)) list.push(noteNames[number % 12] + (Math.floor(number / 12) - 1));
        return list;
    }

    // Renders the selected sound, and plays it when asked; one at a time, the latest wins.
    function refresh(play) {
        if (play) playRequested = true;
        if (!doc || !selected) return;
        if (previewer.running) { previewPending = true; return; }
        const command = [script, "preview", selected, "--json", JSON.stringify(doc)];
        if (playRequested) command.push("--play");
        playRequested = false;
        previewer.command = command;
        previewer.running = true;
    }
    Process {
        id: previewer
        stdout: SplitParser {
            onRead: data => {
                try {
                    const result = JSON.parse(data);
                    root.errors = result.errors ?? [];
                    if (result.ok) {
                        root.preview = result;
                        if (previewer.command.includes("--play")) waveform.playing = true;
                    }
                } catch (error) { root.errors = ["Could not read the preview"]; }
            }
        }
        onExited: {
            waveform.playing = false;
            if (root.previewPending) { root.previewPending = false; Qt.callLater(() => root.refresh(false)); }
        }
    }
    function save() {
        if (saver.running || !dirty) return;
        message = "Saving and building…";
        saver.command = [script, "save", "--json", JSON.stringify(doc)];
        saver.running = true;
    }
    Process {
        id: saver
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const result = JSON.parse(text);
                    root.errors = result.errors ?? [];
                    if (result.ok) {
                        root.savedText = JSON.stringify(root.doc);
                        root.message = "Saved, and built " + result.built.length + (result.built.length === 1 ? " sound" : " sounds");
                    } else root.message = "Not saved: fix the problems first";
                } catch (error) { root.message = "Could not save"; }
            }
        }
    }

    FileView {
        id: tokensFile
        path: root.tokensPath
        printErrors: false
        onLoaded: {
            const sound = JSON.parse(text()).sound;
            root.savedText = JSON.stringify(sound);
            root.doc = sound;
            root.selected = Object.keys(sound.sounds)[0] ?? "";
            root.refresh(false);
        }
    }
    onSelectedChanged: refresh(false)

    readonly property bool compact: width < Units.dp(980)
    // Narrower still, the sound and its shared tokens take turns on tabs.
    readonly property bool narrow: width < Units.dp(760)
    // Space plays and Ctrl+S saves, except while typing.
    readonly property bool typing: Window.activeFocusItem !== null && "cursorPosition" in Window.activeFocusItem
    Shortcut { sequence: "Space"; enabled: root.visible && !root.typing; onActivated: root.refresh(true) }
    Shortcut { sequence: "Ctrl+S"; enabled: root.visible; onActivated: root.save() }

    ColumnLayout {
        anchors.fill: parent
        spacing: Units.dp(12)
        visible: root.doc !== null

        // Where things stand, the sounds when compact, and revert and save.
        RowLayout {
            Layout.fillWidth: true
            spacing: Units.dp(8)
            UI.ComboBox {
                id: soundMenu
                objectName: "soundMenu"
                visible: root.compact
                Layout.preferredWidth: Units.dp(240)
                model: root.soundNames
                Accessible.name: "Sound"
                onActivated: index => root.selected = root.soundNames[index]
            }
            Binding { target: soundMenu; property: "currentIndex"; value: root.soundNames.indexOf(root.selected) }
            UI.IconButton { visible: root.compact; variant: "standard"; symbol: "add"; accessibleName: "New sound"; onClicked: root.addSound() }
            UI.IconButton { visible: root.compact; variant: "standard"; symbol: "delete"; accessibleName: "Delete sound"; enabled: root.soundNames.length > 1; onClicked: root.removeSound() }
            UI.TypeText {
                objectName: "studioStatus"
                Layout.fillWidth: true
                text: root.message || (root.dirty ? "Unsaved changes" : "Matches the saved tokens")
                typescale: Typography.body.medium
                color: UI.Theme.onSurfaceVariant
                elide: Text.ElideRight
            }
            UI.Button { visible: !root.narrow; variant: "text"; symbol: "undo"; text: "Revert"; enabled: root.dirty; onClicked: root.revert() }
            UI.Button { visible: !root.narrow; objectName: "saveSounds"; variant: "filled"; symbol: "save"; text: "Save and build"; enabled: root.dirty && !saver.running; onClicked: root.save() }
            UI.IconButton { visible: root.narrow; variant: "standard"; symbol: "undo"; accessibleName: "Revert"; enabled: root.dirty; onClicked: root.revert() }
            UI.IconButton { visible: root.narrow; variant: "filled"; symbol: "save"; accessibleName: "Save and build"; enabled: root.dirty && !saver.running; onClicked: root.save() }
        }

        UI.Tabs {
            id: panes
            objectName: "studioPanes"
            visible: root.narrow
            Layout.fillWidth: true
            tabs: [{text: "Sound", icon: "music_note"}, {text: "Shared tokens", icon: "tune"}]
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Units.dp(16)

            // The sounds.
            Rectangle {
                visible: !root.compact
                Layout.preferredWidth: Units.dp(240)
                Layout.fillHeight: true
                radius: Units.md.sys.shape.corner.extraLarge
                color: UI.Theme.surfaceContainerLow
                ColumnLayout {
                    anchors { fill: parent; margins: Units.dp(12) }
                    spacing: Units.dp(8)
                    UI.TypeText { Layout.leftMargin: Units.dp(8); text: "Sounds"; typescale: Typography.title.medium }
                    ListView {
                        objectName: "soundList"
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: Units.dp(4)
                        model: root.soundNames
                        delegate: Rectangle {
                            id: row
                            required property string modelData
                            readonly property bool current: modelData === root.selected
                            width: ListView.view.width
                            height: Units.dp(60)
                            radius: Units.md.sys.shape.corner.large
                            color: current ? UI.Theme.secondaryContainer : rowArea.containsMouse ? UI.Theme.surfaceContainerHigh : "transparent"
                            Behavior on color { ColorAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingFastEffects } }
                            activeFocusOnTab: true
                            Keys.onReturnPressed: root.selected = row.modelData
                            Keys.onSpacePressed: root.selected = row.modelData
                            Accessible.role: Accessible.PageTab
                            Accessible.name: modelData
                            Accessible.selected: current
                            Accessible.onPressAction: root.selected = row.modelData
                            UI.FocusRing { targetRadius: row.radius; shown: row.activeFocus }
                            Column {
                                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: Units.dp(12) }
                                UI.TypeText { width: parent.width; text: row.modelData; typescale: Typography.title.small; elide: Text.ElideRight
                                    color: row.current ? UI.Theme.onSecondaryContainer : UI.Theme.onSurface }
                                UI.TypeText { width: parent.width; text: root.doc?.sounds[row.modelData]?.description ?? ""; typescale: Typography.body.small; elide: Text.ElideRight
                                    color: row.current ? UI.Theme.onSecondaryContainer : UI.Theme.onSurfaceVariant }
                            }
                            MouseArea { id: rowArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.selected = row.modelData }
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        UI.Button { Layout.fillWidth: true; variant: "tonal"; symbol: "add"; text: "New sound"; onClicked: root.addSound() }
                        UI.IconButton { variant: "standard"; symbol: "delete"; accessibleName: "Delete sound"; enabled: root.soundNames.length > 1; onClicked: root.removeSound() }
                    }
                }
            }

            // The selected sound's recipe.
            Flickable {
                id: recipeView
                visible: !root.narrow || panes.currentIndex === 0
                objectName: "recipeView"
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: recipe.implicitHeight + Units.dp(8)
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                ColumnLayout {
                    id: recipe
                    // Room for the first field's floating label.
                    y: Units.dp(8)
                    width: recipeView.width
                    spacing: Units.dp(20)
                    // Side by side when there's room, stacked when narrow.
                    GridLayout {
                        Layout.fillWidth: true
                        columns: recipeView.width >= Units.dp(560) ? 2 : 1
                        columnSpacing: Units.dp(12)
                        rowSpacing: Units.dp(4)
                        UI.TextField {
                            id: nameField
                            objectName: "soundName"
                            Layout.preferredWidth: Units.dp(220)
                            Layout.fillWidth: parent.columns === 1
                            label: "File name"
                            error: !/^[a-z][a-z0-9]*(-[a-z0-9]+)*$/.test(text) || (text !== root.selected && root.doc?.sounds[text] !== undefined)
                            supportingText: error ? "Lowercase words joined by hyphens, not taken" : ".oga in assets/sounds"
                            onEditingFinished: if (!root.rename(text)) text = root.selected
                        }
                        Binding { target: nameField; property: "text"; value: root.selected; when: !nameField.activeFocus }
                        UI.TextField {
                            id: descriptionField
                            Layout.fillWidth: true
                            Layout.preferredWidth: Units.dp(120)
                            label: "What it's for"
                            supportingText: "Shown here and in the generator's list"
                            onTextEdited: root.setRecipe("description", text)
                        }
                        Binding { target: descriptionField; property: "text"; value: root.item?.description ?? ""; when: !descriptionField.activeFocus }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: preview.implicitHeight + Units.dp(32)
                        radius: Units.md.sys.shape.corner.extraLarge
                        color: UI.Theme.surfaceContainerLow
                        ColumnLayout {
                            id: preview
                            anchors { left: parent.left; right: parent.right; top: parent.top; margins: Units.dp(16) }
                            spacing: Units.dp(12)
                            WaveformView {
                                id: waveform
                                Layout.fillWidth: true
                                peaks: root.preview.waveform ?? []
                                durationMs: root.preview.durationMs ?? 0
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Units.dp(12)
                                UI.Button { objectName: "playSound"; variant: "filled"; symbol: "play_arrow"; text: "Play"; enabled: root.errors.length === 0; onClicked: root.refresh(true) }
                                UI.TypeText {
                                    Layout.fillWidth: true
                                    text: root.errors.length ? root.errors.join("\n") : (root.preview.durationMs ?? 0) + " ms · Space plays"
                                    typescale: Typography.body.medium
                                    color: root.errors.length ? UI.Theme.error : UI.Theme.onSurfaceVariant
                                    wrapMode: Text.WordWrap
                                }
                            }
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Units.dp(8)
                        RowLayout {
                            UI.TypeText { Layout.fillWidth: true; text: "Notes · " + (root.item?.notes ?? []).join(" → "); typescale: Typography.title.small; color: UI.Theme.onSurfaceVariant }
                            UI.Button { variant: "text"; text: "Clear"; enabled: (root.item?.notes.length ?? 0) > 0; onClicked: root.setRecipe("notes", []) }
                        }
                        PianoKeys {
                            objectName: "piano"
                            Layout.fillWidth: true
                            lowest: root.doc?.scale.lowest ?? "C4"
                            highest: root.doc?.scale.highest ?? "C7"
                            allowed: root.allowedNotes
                            notes: root.item?.notes ?? []
                            onToggled: note => root.toggleNote(note)
                        }
                        UI.TypeText {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            text: "Click keys in the order they should sound. Dimmed keys are outside " + (root.doc?.scale.root ?? "") + " " + (root.doc?.scale.mode ?? "") + "."
                            typescale: Typography.body.small
                            color: UI.Theme.onSurfaceVariant
                        }
                    }
                    ChoiceChips {
                        Layout.fillWidth: true
                        label: "Timbre"
                        options: Object.keys(root.doc?.timbres ?? {})
                        current: root.item?.timbre ?? ""
                        onChosen: name => root.setRecipe("timbre", name)
                    }
                    ChoiceChips {
                        Layout.fillWidth: true
                        label: "Envelope"
                        options: Object.keys(root.doc?.envelopes ?? {})
                        details: { const out = {}; for (const [name, shape] of Object.entries(root.doc?.envelopes ?? {})) out[name] = shape.decayMs + " ms"; return out; }
                        current: root.item?.envelope ?? ""
                        onChosen: name => root.setRecipe("envelope", name)
                    }
                    ChoiceChips {
                        Layout.fillWidth: true
                        label: "Stagger"
                        options: Object.keys(root.doc?.stagger ?? {})
                        details: { const out = {}; for (const [name, ms] of Object.entries(root.doc?.stagger ?? {})) out[name] = ms + " ms"; return out; }
                        current: root.item?.stagger ?? ""
                        onChosen: name => root.setRecipe("stagger", name)
                    }
                    ChoiceChips {
                        Layout.fillWidth: true
                        label: "Level"
                        options: Object.keys(root.doc?.levels ?? {})
                        details: { const out = {}; for (const [name, db] of Object.entries(root.doc?.levels ?? {})) out[name] = db + " dB"; return out; }
                        current: root.item?.level ?? ""
                        onChosen: name => root.setRecipe("level", name)
                    }
                }
            }

            // The shared tokens behind the recipe. Changing them changes every sound that uses them.
            TokenPanel {
                objectName: "tokenPanel"
                visible: !root.narrow || panes.currentIndex === 1
                Layout.fillWidth: root.narrow
                Layout.preferredWidth: Math.min(Units.dp(360), root.width * 0.4)
                Layout.fillHeight: true
                studio: root
            }
        }
    }
}
