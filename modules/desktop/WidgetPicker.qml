import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// The "Widgets" sheet: widget types on the left, a live preview of each size
// they offer on the right. Choosing a preview asks for that widget to be added.
// Bind `shown`: the scrim fades and the sheet scales in on the spatial spring.
DesktopDialog {
    id: root
    accessibleName: "Widgets"
    surfaceName: "widgetPicker"
    surfaceWidth: Units.dp(920)
    surfaceHeight: Math.min(height - Units.dp(160), Units.dp(600))
    // Widget components by type, as DesktopWidgets.components.
    property var components: ({})
    property real cell: Units.dp(80)
    property real gap: Units.dp(32)
    // Shown under the previews, for example when there is no room.
    property string message: ""
    property int selected: 0
    readonly property var entry: DesktopStyle.catalogue[selected] ?? null
    signal chosen(string type, int columns, int rows)
    function span(cells) { return cells * cell + (cells - 1) * gap; }
    onSelectedChanged: message = ""

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Units.dp(16)
        spacing: Units.dp(12)
        Item {
            Layout.fillWidth: true
            implicitHeight: Units.dp(48)
            UI.TypeText { anchors.centerIn: parent; text: "Widgets"; typescale: Typography.title.large }
            UI.IconButton {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                variant: "standard"
                symbol: "close"
                accessibleName: "Close widgets"
                onClicked: root.closed()
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Units.dp(16)
            // Widget types, scrolling when there are more than fit.
            Item {
                Layout.preferredWidth: Units.dp(240)
                Layout.fillHeight: true
                ListView {
                    id: kinds
                    objectName: "widgetKinds"
                    anchors.fill: parent
                    clip: true
                    spacing: Units.dp(4)
                    boundsBehavior: Flickable.StopAtBounds
                    model: DesktopStyle.catalogue
                    delegate: Rectangle {
                        id: kind
                        required property var modelData
                        required property int index
                        readonly property bool current: index === root.selected
                        width: ListView.view.width
                        height: Units.dp(64)
                        radius: Units.md.sys.shape.corner.extraLarge
                        color: current ? UI.Theme.secondaryContainer : kindArea.containsMouse ? UI.Theme.surfaceContainerHigh : "transparent"
                        Behavior on color { ColorAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingFastEffects } }
                        activeFocusOnTab: true
                        Keys.onReturnPressed: root.selected = kind.index
                        Keys.onSpacePressed: root.selected = kind.index
                        Keys.onUpPressed: kinds.itemAtIndex(kind.index - 1)?.forceActiveFocus()
                        Keys.onDownPressed: kinds.itemAtIndex(kind.index + 1)?.forceActiveFocus()
                        Accessible.role: Accessible.PageTab
                        Accessible.name: modelData.title
                        Accessible.selected: current
                        Accessible.onPressAction: root.selected = kind.index
                        UI.FocusRing { targetRadius: kind.radius; shown: kind.activeFocus }
                        RowLayout {
                            anchors { fill: parent; leftMargin: Units.dp(12); rightMargin: Units.dp(12) }
                            spacing: Units.dp(12)
                            Rectangle {
                                implicitWidth: Units.dp(40); implicitHeight: Units.dp(40); radius: width / 2
                                color: UI.Theme.primaryContainer
                                UI.MaterialIcon { anchors.centerIn: parent; icon: kind.modelData.symbol; iconSize: Units.dp(22); color: UI.Theme.onPrimaryContainer }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                UI.TypeText { text: kind.modelData.title; typescale: Typography.title.medium; color: kind.current ? UI.Theme.onSecondaryContainer : UI.Theme.onSurface }
                                UI.TypeText {
                                    text: kind.modelData.sizes.length + (kind.modelData.sizes.length === 1 ? " size" : " sizes")
                                    typescale: Typography.body.medium
                                    color: kind.current ? UI.Theme.onSecondaryContainer : UI.Theme.onSurfaceVariant
                                }
                            }
                        }
                        MouseArea { id: kindArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.selected = kind.index }
                    }
                }
                UI.ScrollBar {
                    anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
                    flickable: kinds
                    visibility: "interact"
                    style: "standard"
                }
            }
            // Previews of each size.
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Units.md.sys.shape.corner.extraLarge
                color: UI.Theme.surfaceContainerLow
                clip: true
                Flickable {
                    id: previews
                    anchors.fill: parent
                    anchors.margins: Units.dp(20)
                    contentHeight: content.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    // Scale the largest size to fit the pane's width.
                    readonly property real scale: root.entry
                        ? Math.min(0.6, width / Math.max(...root.entry.sizes.map(size => root.span(size[0])))) : 0.6
                    ColumnLayout {
                        id: content
                        width: previews.width
                        spacing: Units.dp(16)
                        UI.TypeText {
                            Layout.fillWidth: true
                            text: root.entry ? root.entry.description + ". Choose a size to add it to the desktop." : ""
                            typescale: Typography.body.medium
                            color: UI.Theme.onSurfaceVariant
                            wrapMode: Text.WordWrap
                        }
                        Flow {
                            Layout.fillWidth: true
                            spacing: Units.dp(20)
                            Repeater {
                                model: root.entry ? root.entry.sizes : []
                                Column {
                                    id: option
                                    required property var modelData
                                    readonly property real fullWidth: root.span(modelData[0])
                                    readonly property real fullHeight: root.span(modelData[1])
                                    spacing: Units.dp(8)
                                    Item {
                                        objectName: "widgetPreview"
                                        width: option.fullWidth * previews.scale
                                        height: option.fullHeight * previews.scale
                                        activeFocusOnTab: true
                                        Keys.onReturnPressed: optionArea.clicked(null)
                                        Keys.onSpacePressed: optionArea.clicked(null)
                                        Accessible.role: Accessible.Button
                                        Accessible.name: "Add " + root.entry.title + ", " + option.modelData[0] + " by " + option.modelData[1]
                                        Accessible.onPressAction: optionArea.clicked(null)
                                        Loader {
                                            width: option.fullWidth
                                            height: option.fullHeight
                                            enabled: false
                                            transform: Scale { xScale: previews.scale; yScale: previews.scale }
                                            sourceComponent: root.components[root.entry.type] ?? null
                                            onLoaded: if ("columns" in item && "rows" in item) {
                                                item.columns = option.modelData[0];
                                                item.rows = option.modelData[1];
                                            }
                                        }
                                        Rectangle {
                                            anchors { fill: parent; margins: -Units.dp(4) }
                                            radius: DesktopStyle.cardRadius * previews.scale + Units.dp(4)
                                            color: "transparent"
                                            border.width: Units.dp(2)
                                            border.color: UI.Theme.primary
                                            opacity: optionArea.containsMouse || parent.activeFocus ? 1 : 0
                                        Behavior on opacity { NumberAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingFastEffects } }
                                        }
                                        MouseArea {
                                            id: optionArea
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.chosen(root.entry.type, option.modelData[0], option.modelData[1])
                                        }
                                    }
                                    UI.TypeText {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: option.modelData[0] + " × " + option.modelData[1]
                                        typescale: Typography.label.large
                                        color: UI.Theme.onSurfaceVariant
                                    }
                                }
                            }
                        }
                        UI.TypeText {
                            objectName: "widgetPickerMessage"
                            visible: root.message !== ""
                            Layout.fillWidth: true
                            text: root.message
                            typescale: Typography.body.medium
                            color: UI.Theme.error
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }
        }
    }
}
