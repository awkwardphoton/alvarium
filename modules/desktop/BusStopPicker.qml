import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../.."
import "../../components" as UI

// "Choose a bus stop": search TfL stops by name or the 5-digit code on the
// stop's sign, then pick one. Bind `shown`; the scrim fades and the sheet
// scales in on the spatial spring.
DesktopDialog {
    id: root
    accessibleName: "Choose a bus stop"
    surfaceName: "busStopPicker"
    surfaceWidth: Units.dp(560)
    surfaceHeight: Math.min(height - Units.dp(160), Units.dp(560))
    property var result: ({})
    readonly property var stops: result.stops ?? []
    readonly property bool searching: worker.running || debounce.running
    signal chosen(string stop)

    onShownChanged: if (shown) {
        query.text = "";
        result = ({});
        query.forceActiveFocus();
    }
    function search() {
        const text = query.text.trim();
        if (text.length < 2) { result = ({}); return; }
        if (worker.running) { debounce.restart(); return; }
        worker.command = [Qt.resolvedUrl("../../scripts/tfl-bus").toString().replace(/^file:\/\//, ""), "search", text];
        worker.running = true;
    }
    Timer { id: debounce; interval: 400; onTriggered: root.search() }
    Process {
        id: worker
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.result = JSON.parse(text); } catch (error) { root.result = {error: "Could not read the search results"}; }
            }
        }
    }
    Keys.onEscapePressed: root.closed()

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Units.dp(16)
        spacing: Units.dp(12)
        Item {
            Layout.fillWidth: true
            implicitHeight: Units.dp(48)
            UI.TypeText { anchors.centerIn: parent; text: "Choose a bus stop"; typescale: Typography.title.large }
            UI.IconButton {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                variant: "standard"
                symbol: "close"
                accessibleName: "Close"
                onClicked: root.closed()
            }
        }
        UI.TextField {
            id: query
            objectName: "busStopQuery"
            Layout.fillWidth: true
            label: "Stop name or code"
            leadingIcon: "search"
            supportingText: "In London, the 5-digit code on the stop's sign works too"
            onTextChanged: debounce.restart()
            onAccepted: { debounce.stop(); root.search(); }
            Keys.onEscapePressed: root.closed()
        }
        // Results, or what the search is doing.
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            UI.TypeText {
                anchors.centerIn: parent
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                visible: results.count === 0
                text: root.searching ? "Searching…" : root.result.error ?? (query.text.trim().length >= 2 && root.result.stops ? "No bus stops match" : "Search London bus stops")
                typescale: Typography.body.medium
                color: root.result.error ? UI.Theme.error : UI.Theme.onSurfaceVariant
                wrapMode: Text.WordWrap
            }
            ListView {
                id: results
                anchors.fill: parent
                clip: true
                spacing: Units.dp(4)
                boundsBehavior: Flickable.StopAtBounds
                model: root.stops
                opacity: root.searching ? 0.5 : 1
                Behavior on opacity { NumberAnimation { duration: sheetReveal.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: sheetReveal.fade.curve } }
                delegate: Rectangle {
                    id: option
                    required property var modelData
                    required property int index
                    objectName: "busStopOption"
                    width: ListView.view.width
                    height: Units.dp(72)
                    radius: Units.md.sys.shape.corner.large
                    color: optionArea.containsMouse ? UI.Theme.surfaceContainerHigh : "transparent"
                    Behavior on color { ColorAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingFastEffects } }
                    Accessible.role: Accessible.Button
                    // Where the stop's buses go: TfL's direction in London, each route's destination elsewhere.
                    readonly property string heading: modelData.towards ? "Towards " + modelData.towards
                        : (modelData.routes ?? []).map(route => route.line + " to " + route.destination).join(" · ")
                    Accessible.name: modelData.name + (modelData.letter ? ", stop " + modelData.letter : modelData.indicator ? ", " + modelData.indicator : "") + (heading ? ", " + heading : "")
                    // Results rise in one after another.
                    opacity: 0
                    Component.onCompleted: appear.start()
                    SequentialAnimation {
                        id: appear
                        PauseAnimation { duration: Motion.duration(Math.min(option.index, 6) * 30) }
                        NumberAnimation { target: option; property: "opacity"; to: 1; duration: sheetReveal.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: sheetReveal.fade.curve }
                    }
                    RowLayout {
                        anchors { fill: parent; leftMargin: Units.dp(12); rightMargin: Units.dp(12) }
                        spacing: Units.dp(12)
                        BusStopRoundel { letter: option.modelData.letter }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            UI.TypeText {
                                Layout.fillWidth: true
                                text: option.modelData.name + (option.modelData.indicator ? " (" + option.modelData.indicator + ")" : "")
                                typescale: Typography.title.medium
                                elide: Text.ElideRight
                            }
                            UI.TypeText {
                                Layout.fillWidth: true
                                visible: text !== ""
                                text: option.heading
                                typescale: Typography.body.medium
                                color: UI.Theme.onSurfaceVariant
                                elide: Text.ElideRight
                            }
                            UI.TypeText {
                                Layout.fillWidth: true
                                visible: text !== ""
                                // Routes already list the lines.
                                text: option.modelData.towards ? option.modelData.lines.join(" · ") : ""
                                typescale: Typography.label.medium
                                color: UI.Theme.onSurfaceVariant
                                elide: Text.ElideRight
                            }
                        }
                    }
                    MouseArea {
                        id: optionArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.chosen(option.modelData.id)
                    }
                }
            }
        }
    }
}
