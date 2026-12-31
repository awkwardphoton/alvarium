import ".."
import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property string text: "Action"
    property string symbol: ""
    property int size: 1
    property string variant: "filled"
    property var actions: [] // [{text,icon,enabled}]
    property alias menu: options
    readonly property int sizeIndex: Math.max(0, Math.min(4, size))
    readonly property real innerRadius: Units.dp([4, 4, 4, 8, 12][sizeIndex])

    signal clicked()
    signal actionTriggered(int index)

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    Row {
        id: row

        spacing: Spacing.space25

        Button {
            id: main

            text: root.text
            symbol: root.symbol
            size: root.size
            variant: root.variant
            rightPadding: Units.dp([10, 12, 24, 48, 64][root.sizeIndex])
            leftCorner: visualHeight / 2
            rightCorner: down || hovered ? Units.dp([8, 12, 12, 20, 20][root.sizeIndex]) : root.innerRadius
            onClicked: root.clicked()
        }

        Button {
            id: more

            size: root.size
            variant: root.variant
            symbol: "keyboard_arrow_down"
            leftPadding: Units.dp([13, 13, 15, 29, 43][root.sizeIndex])
            rightPadding: leftPadding
            leftCorner: options.visible ? visualHeight / 2 : down || hovered ? Units.dp([8, 12, 12, 20, 20][root.sizeIndex]) : root.innerRadius
            rightCorner: visualHeight / 2
            Accessible.name: "More actions"
            onClicked: options.visible ? options.close() : options.popup()

            contentItem: BarIcon {
                x: options.visible ? 0 : -Units.dp([1, 1, 2, 3, 6][root.sizeIndex])
                rotation: options.visible ? 180 : 0

                Behavior on rotation {
                    enabled: !Motion.reducedMotion
                    NumberAnimation {
                        duration: Motion.duration(Motion.durationShort3)
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Motion.easingStandard
                    }

                }

            }

        }

    }

    Menu {
        id: options

        y: root.height

        Repeater {
            model: root.actions

            MenuItem {
                required property var modelData
                required property int index

                text: modelData.text
                enabled: modelData.enabled !== false
                onTriggered: root.actionTriggered(index)
            }

        }

    }

    component BarIcon: Item {
        implicitWidth: Units.dp([22, 22, 26, 38, 50][root.sizeIndex])
        implicitHeight: implicitWidth

        // Keep the menu arrow on the same token mapping as its button.
        MaterialIcon {
            anchors.centerIn: parent
            icon: "keyboard_arrow_down"
            iconSize: parent.implicitWidth
            color: more.textColor
        }

    }

}
