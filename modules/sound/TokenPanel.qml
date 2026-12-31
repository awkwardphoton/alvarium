import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// The shared tokens behind the selected sound: its timbre and envelope, the
// room, and the key. Every sound that uses a token changes with it.
Rectangle {
    id: root
    property var studio: null
    readonly property var doc: studio?.doc ?? null
    readonly property var item: studio?.item ?? null
    readonly property string timbreName: item?.timbre ?? ""
    readonly property var timbre: doc?.timbres?.[timbreName] ?? null
    readonly property string envelopeName: item?.envelope ?? ""
    readonly property var envelope: doc?.envelopes?.[envelopeName] ?? null
    function users(group, name) {
        return Object.values(doc?.sounds ?? {}).filter(sound => sound[group] === name).length;
    }
    function shared(group, name) {
        const count = users(group, name);
        return count > 1 ? "Shared by " + count + " sounds" : "Used by this sound only";
    }
    radius: Units.md.sys.shape.corner.extraLarge
    color: UI.Theme.surfaceContainerLow

    ColumnLayout {
        anchors { fill: parent; margins: Units.dp(8) }
        spacing: Units.dp(8)
        UI.Tabs {
            id: tabs
            Layout.fillWidth: true
            tabs: [{text: "Timbre"}, {text: "Envelope"}, {text: "Room"}, {text: "Key"}]
        }
        Flickable {
            id: pageView
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: pages.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            StackLayout {
                id: pages
                width: pageView.width - Units.dp(16)
                x: Units.dp(8)
                currentIndex: tabs.currentIndex

                // Timbre.
                ColumnLayout {
                    spacing: Units.dp(8)
                    UI.TypeText { text: root.timbreName; typescale: Typography.title.medium }
                    UI.TypeText { Layout.fillWidth: true; text: (root.timbre?.description ?? "") + "\n" + root.shared("timbre", root.timbreName); typescale: Typography.body.small; color: UI.Theme.onSurfaceVariant; wrapMode: Text.WordWrap }
                    Repeater {
                        model: root.timbre?.partials.length ?? 0
                        delegate: PartialRow {
                            required property int index
                            Layout.fillWidth: true
                            ratio: root.timbre.partials[index][0]
                            gain: root.timbre.partials[index][1]
                            removable: root.timbre.partials.length > 1
                            onChanged: (ratio, gain) => root.studio.edit(next => next.timbres[root.timbreName].partials[index] = [ratio, gain])
                            onRemoved: root.studio.edit(next => next.timbres[root.timbreName].partials.splice(index, 1))
                        }
                    }
                    UI.Button {
                        variant: "text"; symbol: "add"; text: "Add a partial"
                        enabled: (root.timbre?.partials.length ?? 12) < 12
                        onClicked: root.studio.edit(next => next.timbres[root.timbreName].partials.push([2, 0.2]))
                    }
                    SoundSlider {
                        Layout.fillWidth: true; label: "Damping"; from: 0; to: 3; stepSize: 0.05; value: root.timbre?.upperDamping ?? 0
                        onMoved: value => root.studio.edit(next => next.timbres[root.timbreName].upperDamping = value)
                    }
                    SoundSlider {
                        Layout.fillWidth: true; label: "Strike"; from: 0; to: 0.4; stepSize: 0.01; value: root.timbre?.strike ?? 0
                        onMoved: value => root.studio.edit(next => next.timbres[root.timbreName].strike = value)
                    }
                    RowLayout {
                        UI.TypeText { Layout.fillWidth: true; text: "Sub-layer"; typescale: Typography.body.medium; color: UI.Theme.onSurfaceVariant }
                        UI.Switch {
                            checked: root.timbre?.sub !== undefined
                            onToggled: root.studio.edit(next => { if (checked) next.timbres[root.timbreName].sub = {ratio: 0.5, gain: 0.2, attackMs: 12}; else delete next.timbres[root.timbreName].sub; })
                        }
                    }
                    SoundSlider {
                        Layout.fillWidth: true; visible: root.timbre?.sub !== undefined; label: "Sub gain"; from: 0; to: 0.6; stepSize: 0.01; value: root.timbre?.sub?.gain ?? 0
                        onMoved: value => root.studio.edit(next => next.timbres[root.timbreName].sub.gain = value)
                    }
                    SoundSlider {
                        Layout.fillWidth: true; visible: root.timbre?.sub !== undefined; label: "Sub attack"; from: 0; to: 200; stepSize: 1; decimals: 0; unit: "ms"; value: root.timbre?.sub?.attackMs ?? 0
                        onMoved: value => root.studio.edit(next => next.timbres[root.timbreName].sub.attackMs = Math.round(value))
                    }
                }

                // Envelope, and the selected sound's stagger and level.
                ColumnLayout {
                    spacing: Units.dp(8)
                    UI.TypeText { text: root.envelopeName; typescale: Typography.title.medium }
                    UI.TypeText { text: root.shared("envelope", root.envelopeName); typescale: Typography.body.small; color: UI.Theme.onSurfaceVariant }
                    SoundSlider {
                        Layout.fillWidth: true; label: "Attack"; from: 0; to: 100; stepSize: 1; decimals: 0; unit: "ms"; value: root.envelope?.attackMs ?? 0
                        onMoved: value => root.studio.edit(next => next.envelopes[root.envelopeName].attackMs = Math.round(value))
                    }
                    SoundSlider {
                        Layout.fillWidth: true; label: "Decay"; from: 20; to: 2000; stepSize: 10; decimals: 0; unit: "ms"; value: root.envelope?.decayMs ?? 20
                        onMoved: value => root.studio.edit(next => next.envelopes[root.envelopeName].decayMs = Math.round(value))
                    }
                    UI.TypeText { Layout.topMargin: Units.dp(12); text: "Stagger · " + (root.item?.stagger ?? ""); typescale: Typography.title.small }
                    SoundSlider {
                        Layout.fillWidth: true; label: "Gap"; from: 0; to: 400; stepSize: 5; decimals: 0; unit: "ms"; value: root.doc?.stagger?.[root.item?.stagger] ?? 0
                        onMoved: value => root.studio.edit(next => next.stagger[root.item.stagger] = Math.round(value))
                    }
                    UI.TypeText { Layout.topMargin: Units.dp(12); text: "Level · " + (root.item?.level ?? ""); typescale: Typography.title.small }
                    SoundSlider {
                        Layout.fillWidth: true; label: "Peak"; from: -40; to: 0; stepSize: 0.5; decimals: 1; unit: "dB"; value: root.doc?.levels?.[root.item?.level] ?? 0
                        onMoved: value => root.studio.edit(next => next.levels[root.item.level] = value)
                    }
                }

                // The room every sound shares.
                ColumnLayout {
                    spacing: Units.dp(8)
                    UI.TypeText { text: "Room"; typescale: Typography.title.medium }
                    UI.TypeText { text: "Shared by every sound"; typescale: Typography.body.small; color: UI.Theme.onSurfaceVariant }
                    SoundSlider {
                        Layout.fillWidth: true; label: "Mix"; from: 0; to: 0.6; stepSize: 0.01; value: root.doc?.space.mix ?? 0
                        onMoved: value => root.studio.edit(next => next.space.mix = value)
                    }
                    SoundSlider {
                        Layout.fillWidth: true; label: "Ring"; from: 50; to: 2000; stepSize: 10; decimals: 0; unit: "ms"; value: root.doc?.space.decayMs ?? 50
                        onMoved: value => root.studio.edit(next => next.space.decayMs = Math.round(value))
                    }
                    SoundSlider {
                        Layout.fillWidth: true; label: "Pre-delay"; from: 0; to: 80; stepSize: 1; decimals: 0; unit: "ms"; value: root.doc?.space.preDelayMs ?? 0
                        onMoved: value => root.studio.edit(next => next.space.preDelayMs = Math.round(value))
                    }
                    SoundSlider {
                        Layout.fillWidth: true; label: "Darkness"; from: 0; to: 0.95; stepSize: 0.01; value: root.doc?.space.tone ?? 0
                        onMoved: value => root.studio.edit(next => next.space.tone = value)
                    }
                }

                // The key, tuning and length limit.
                ColumnLayout {
                    spacing: Units.dp(12)
                    ChoiceChips {
                        Layout.fillWidth: true
                        label: "Root"
                        options: ["C", "C#", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"]
                        current: root.doc?.scale.root ?? ""
                        onChosen: name => root.studio.edit(next => next.scale.root = name)
                    }
                    ChoiceChips {
                        Layout.fillWidth: true
                        label: "Mode"
                        options: ["major", "minor", "majorPentatonic", "minorPentatonic"]
                        current: root.doc?.scale.mode ?? ""
                        onChosen: name => root.studio.edit(next => next.scale.mode = name)
                    }
                    SoundSlider {
                        Layout.fillWidth: true; label: "A4"; from: 415; to: 466; stepSize: 1; decimals: 0; unit: "Hz"; value: root.doc?.tuning.a4 ?? 440
                        onMoved: value => root.studio.edit(next => next.tuning.a4 = Math.round(value))
                    }
                    SoundSlider {
                        Layout.fillWidth: true; label: "Longest"; from: 100; to: 5000; stepSize: 50; decimals: 0; unit: "ms"; value: root.doc?.maxLengthMs ?? 1500
                        onMoved: value => root.studio.edit(next => next.maxLengthMs = Math.round(value))
                    }
                    UI.TypeText {
                        Layout.fillWidth: true
                        text: "Changing the key can leave notes outside it; the preview says which."
                        typescale: Typography.body.small
                        color: UI.Theme.onSurfaceVariant
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }
}
