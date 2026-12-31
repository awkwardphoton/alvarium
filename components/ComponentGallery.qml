pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."
import "." as UI

ColumnLayout {
    id: root
    property string section: "all"
    readonly property var sizes: [
        { label: "XS", size: UI.Sliders.ExtraSmall },
        { label: "S", size: UI.Sliders.Small },
        { label: "M", size: UI.Sliders.Medium },
        { label: "L", size: 3 },
        { label: "XL", size: 4 }
    ]
    readonly property var examples: ["Standard", "Centered", "Range", "Stepped", "Stoppers", "Inset icon", "Label"]
    readonly property real labelWidth: Units.dp(40)

    spacing: Spacing.space200
    Repeater {
        model: root.section === "all" || root.section === "sliders" ? [false, true] : []
        delegate: UI.SettingsSection {
            id: showcaseCard
            required property bool modelData
            Layout.fillWidth: true
            TypeText {
                Layout.fillWidth: true
                text: showcaseCard.modelData ? "Disabled sliders" : "Sliders"
                color: UI.Theme.onSurface
                typescale: Typography.title.medium
            }
            Item {
                Layout.fillWidth: true
                implicitHeight: table.implicitHeight + Units.dp(16)
            Flickable {
                id: tableScroll
                anchors.fill: parent
                contentWidth: width
                contentHeight: table.implicitHeight
                flickableDirection: Flickable.HorizontalFlick
                boundsBehavior: Flickable.StopAtBounds
                clip: true
    
                ColumnLayout {
                    id: table
                    width: parent.width
                    spacing: Spacing.space200
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Spacing.space200
                        TypeText {
                            Layout.preferredWidth: root.labelWidth
                            text: "Size"
                            color: UI.Theme.onSurfaceVariant
                            typescale: Typography.label.small
                        }
                        Repeater {
                            model: root.examples
                            delegate: TypeText {
                                required property string modelData
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                Layout.minimumWidth: 0
                                text: modelData
                                color: UI.Theme.onSurface
                                typescale: Typography.label.medium
                                wrapMode: Text.WordWrap
                                horizontalAlignment: Text.AlignHCenter
                            }
                        }
                    }
                    Repeater {
                        model: root.sizes
                        delegate: RowLayout {
                            id: sizeRow
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: Spacing.space200
                            Layout.minimumHeight: Units.dp(sizeRow.modelData.label === "XL" ? 124 : sizeRow.modelData.label === "L" ? 84 : 64)
                            TypeText {
                                Layout.preferredWidth: root.labelWidth
                                text: sizeRow.modelData.label
                                color: UI.Theme.onSurface
                                typescale: Typography.label.medium
                            }
                            Repeater {
                                model: root.examples
                                delegate: Item {
                                    id: cell
                                    required property string modelData
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    Layout.minimumWidth: 0
                                    Layout.preferredHeight: Units.dp(sizeRow.modelData.label === "XL" ? 124 : sizeRow.modelData.label === "L" ? 84 : 64)
                                    UI.Sliders {
                                        anchors.centerIn: parent
                                        width: parent.width
                                        visible: sizeRow.modelData.size >= 0
                                            && (cell.modelData !== "Inset icon" || sizeRow.modelData.size >= UI.Sliders.Medium)
                                        enabled: visible && !showcaseCard.modelData
                                        size: sizeRow.modelData.size >= 0 ? sizeRow.modelData.size : UI.Sliders.Medium
                                        variant: cell.modelData === "Centered" ? "centered" : cell.modelData === "Range" ? "range" : "standard"
                                        steps: cell.modelData === "Stepped" ? [1, 2, 3, 4, 5] : []
                                        from: cell.modelData === "Centered" ? -100 : cell.modelData === "Stepped" ? 1 : 0
                                        to: cell.modelData === "Stepped" ? 5 : 100
                                        value: cell.modelData === "Centered" ? 0 : cell.modelData === "Stepped" ? 3 : 50
                                        first.value: 25
                                        second.value: 75
                                        stepSize: cell.modelData === "Stepped" ? 0 : 1
                                        stopper: cell.modelData === "Stoppers" ? "both" : "none"
                                        insetIcon: cell.modelData === "Inset icon" ? "volume_up" : ""
                                        showLabel: cell.modelData === "Label"
                                        Accessible.name: sizeRow.modelData.label + " " + cell.modelData + " slider"
                                    }
                                }
                            }
                        }
                    }
                }
            }
            UI.ScrollBar {
                orientation: "horizontal"
                flickable: tableScroll
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.bottomMargin: Units.dp(1)
                visibility: "interact"
                style: "standard"
                visible: maximumScroll > 0
                accessibleName: "Slider table scroll bar"
            }
            }
        }
    }
    ColumnLayout {
        visible: root.section === "all" || root.section === "progress"
        Layout.fillWidth: true
        spacing: Spacing.space100
        TypeText {
            Layout.fillWidth: true
            text: "Loading Indicator"
            typescale: Typography.headline.medium
            color: UI.Theme.onSurface
        }
        TypeText {
            Layout.fillWidth: true
            text: "Loading indicators show the progress of a process for a short wait time"
            typescale: Typography.body.medium
            color: UI.Theme.onSurfaceVariant
            wrapMode: Text.WordWrap
        }
        UI.Card {
            Layout.fillWidth: true
            Layout.topMargin: Units.dp(16)
            verticalPadding: Spacing.space300
            Item {
                Layout.fillWidth: true
                implicitHeight: Units.dp(196)
                Row {
                    anchors.centerIn: parent
                    spacing: Units.dp(80)
                    Repeater {
                        model: 2
                        delegate: Column {
                            id: loadingSpecimen
                            required property int index
                            width: Units.dp(140)
                            spacing: Spacing.space300
                            Item {
                                width: parent.width
                                height: Units.dp(108)
                                UI.LoadingIndicator {
                                    anchors.centerIn: parent
                                    size: Units.dp(80)
                                    shapeContainer: loadingSpecimen.index === 1
                                    running: !loadingPause.checked
                                }
                            }
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: Units.dp(32)
                                height: width
                                radius: width / 2
                                color: UI.Theme.inverseSurface
                                TypeText {
                                    anchors.centerIn: parent
                                    text: loadingSpecimen.index + 1
                                    typescale: Typography.label.medium
                                    color: UI.Theme.inverseOnSurface
                                }
                            }
                        }
                    }
                }
                Controls.Button {
                    id: loadingPause
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    width: Units.dp(40)
                    height: width
                    padding: 0
                    checkable: true
                    Accessible.name: checked ? "Resume loading indicators" : "Pause loading indicators"
                    background: Rectangle { radius: width / 2; color: UI.Theme.primaryContainer }
                    contentItem: MaterialIcon {
                        icon: loadingPause.checked ? "play_arrow" : "pause"
                        iconSize: Units.dp(20)
                        color: UI.Theme.onPrimaryContainer
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }
        }
        ColumnLayout {
            Layout.topMargin: Units.dp(4)
            spacing: Spacing.space100
            Repeater {
                model: ["Loading indicator", "Contained loading indicator"]
                delegate: RowLayout {
                    required property int index
                    required property string modelData
                    id: loadingLegend
                    spacing: Units.dp(12)
                    Rectangle {
                        implicitWidth: Units.dp(24)
                        implicitHeight: Units.dp(32)
                        radius: width / 2
                        color: UI.Theme.inverseSurface
                        TypeText {
                            anchors.centerIn: parent
                            text: loadingLegend.index + 1
                            typescale: Typography.label.medium
                            color: UI.Theme.inverseOnSurface
                        }
                    }
                    TypeText {
                        text: loadingLegend.modelData
                        typescale: Typography.body.medium
                        color: UI.Theme.onSurfaceVariant
                    }
                }
            }
        }
    }
    TypeText {
        visible: root.section === "all" || root.section === "progress"
        Layout.fillWidth: true
        Layout.topMargin: Units.dp(16)
        text: "Progress"
        typescale: Typography.headline.medium
        color: UI.Theme.onSurface
    }
    UI.SettingsSection {
        visible: root.section === "all" || root.section === "progress"
        Layout.fillWidth: true
        GridLayout {
            Layout.fillWidth: true
            columns: 5
            columnSpacing: Units.dp(16)
            rowSpacing: Units.dp(24)
            TypeText {
                text: "Thickness"
                color: UI.Theme.onSurfaceVariant
                typescale: Typography.label.small
            }
            Repeater {
                model: ["Flat", "Wavy", "Flat · seek", "Wavy · seek"]
                delegate: TypeText {
                    required property string modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    text: modelData
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    color: UI.Theme.onSurface
                    typescale: Typography.label.small
                }
            }
            Repeater {
                model: 10
                delegate: Item {
                    id: progressCell
                    required property int index
                    readonly property int column: index % 5
                    readonly property int dpThickness: index < 5 ? 4 : 8
                    Layout.fillWidth: column > 0
                    Layout.preferredWidth: column === 0 ? Units.dp(56) : 1
                    Layout.minimumWidth: 0
                    Layout.preferredHeight: Units.dp(32)
                    TypeText {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: progressCell.column === 0
                        text: progressCell.dpThickness + "dp"
                        color: UI.Theme.onSurface
                        typescale: Typography.label.small
                    }
                    Controls.Slider {
                        id: seekExample
                        anchors.fill: parent
                        visible: progressCell.column > 0
                        padding: 0
                        value: 0.6
                        enabled: progressCell.column >= 3
                        Accessible.name: progressCell.dpThickness + "dp progress seek example"
                        background: UI.Progress {
                            anchors.verticalCenter: parent.verticalCenter
                            width: seekExample.availableWidth
                            height: implicitHeight
                            style: "linear"
                            behaviour: "determinate"
                            thickness: Units.dp(progressCell.dpThickness)
                            shape: progressCell.column % 2 === 0 ? "wavy" : "flat"
                            seek: progressCell.column >= 3
                            onSeekRequested: requestedValue => seekExample.value = requestedValue
                            animateProgress: !seekExample.pressed
                            value: seekExample.position
                        }
                        handle: Item {}
                    }
                }
            }
        }
        TypeText {
            text: "Indeterminate · flat and wavy"
            color: UI.Theme.onSurface
            typescale: Typography.label.small
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Spacing.space200
            Repeater {
                model: [{ thickness: 4, shape: "flat" }, { thickness: 8, shape: "flat" },
                    { thickness: 4, shape: "wavy" }, { thickness: 8, shape: "wavy" }]
                delegate: UI.Progress {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    behaviour: "indeterminate"
                    thickness: Units.dp(modelData.thickness)
                    shape: modelData.shape
                }
            }
        }
        TypeText {
            text: "Circular indeterminate · flat and wavy"
            color: UI.Theme.onSurface
            typescale: Typography.label.small
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Spacing.space200
            Repeater {
                model: [{ thickness: 4, shape: "flat" }, { thickness: 8, shape: "flat" },
                    { thickness: 4, shape: "wavy" }, { thickness: 8, shape: "wavy" }]
                delegate: UI.Progress {
                    required property var modelData
                    Layout.alignment: Qt.AlignVCenter
                    style: "circular"
                    behaviour: "indeterminate"
                    thickness: Units.dp(modelData.thickness)
                    shape: modelData.shape
                }
            }
        }
        Repeater {
            model: [{ thickness: 4, shape: "flat" }, { thickness: 8, shape: "flat" },
                { thickness: 4, shape: "wavy" }, { thickness: 8, shape: "wavy" }]
            delegate: RowLayout {
            id: circularRow
            required property var modelData
            Layout.fillWidth: true
            spacing: Spacing.space300
            TypeText {
                text: "Circular · " + circularRow.modelData.thickness + "dp · " + circularRow.modelData.shape
                color: UI.Theme.onSurface
                typescale: Typography.label.small
            }
            Repeater {
                model: [0, 0.25, 0.65, 1]
                delegate: ColumnLayout {
                    id: circularExample
                    required property real modelData
                    spacing: Spacing.space100
                    UI.Progress {
                        Layout.alignment: Qt.AlignHCenter
                        style: "circular"
                        thickness: Units.dp(circularRow.modelData.thickness)
                        shape: circularRow.modelData.shape
                        value: circularExample.modelData
                    }
                    TypeText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Math.round(circularExample.modelData * 100) + "%"
                        color: UI.Theme.onSurfaceVariant
                        typescale: Typography.label.small
                    }
                }
            }
            Item { Layout.fillWidth: true }
        }
        }
    }

    UI.SettingsSection {
        visible: root.section === "all" || root.section === "sliders"
        Layout.fillWidth: true
        TypeText { text: "Base slider"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        UI.Slider { Layout.fillWidth: true; value: 0.5; Accessible.name: "Base slider example" }
    }

    UI.CatalogueExamples { page:"sliders"; visible:root.section === "all" || root.section === "sliders"; Layout.fillWidth:true }

}
