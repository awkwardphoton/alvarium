import ".."
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

Rectangle {
    id: root

    property var destinations: []
    property int currentIndex: 0
    property string itemLayout: "vertical"

    signal activated(int index, var destination)

    function move(from, delta) {
        for (let n = 1; n <= destinations.length; n++) {
            let i = (from + n * delta + destinations.length * 2) % destinations.length;
            if (destinations[i].enabled !== false) {
                currentIndex = i;
                items.itemAt(i).forceActiveFocus();
                activated(i, destinations[i]);
                return ;
            }
        }
    }

    implicitWidth: Units.dp(360)
    implicitHeight: Units.dp(64)
    color: Theme.surfaceContainer

    RowLayout {
        anchors.centerIn: parent
        width: root.itemLayout === "vertical" ? parent.width : implicitWidth
        height: parent.height
        spacing: 0

        Repeater {
            id: items

            model: root.destinations

            delegate: Controls.AbstractButton {
                id: button

                required property var modelData
                required property int index
                readonly property bool selected: root.currentIndex === index

                Layout.fillWidth: root.itemLayout === "vertical"
                Layout.preferredWidth: root.itemLayout === "vertical" ? Units.dp(80) : label.implicitWidth + Units.dp(72)
                Layout.fillHeight: true
                enabled: modelData.enabled !== false
                hoverEnabled: true
                Accessible.role: Accessible.PageTab
                Accessible.name: modelData.text
                Accessible.selected: selected
                onClicked: {
                    root.currentIndex = index;
                    root.activated(index, modelData);
                }
                Keys.onRightPressed: root.move(index, 1)
                Keys.onLeftPressed: root.move(index, -1)
                opacity: enabled ? 1 : StateLayer.disabledContent

                contentItem: Item {
                    Rectangle {
                        id: pill

                        anchors.horizontalCenter: parent.horizontalCenter
                        y: root.itemLayout === "vertical" ? Units.dp(6) : (parent.height - height) / 2
                        width: root.itemLayout === "vertical" ? Units.dp(56) : parent.width - Units.dp(16)
                        height: Units.dp(root.itemLayout === "vertical" ? 32 : 40)
                        radius: height / 2
                        color: button.selected ? Theme.secondaryContainer : "transparent"

                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            color: Theme.onSecondaryContainer
                            opacity: StateLayer.opacityFor(button.enabled, button.down, button.visualFocus, button.hovered)
                        }

                        FocusRing { targetRadius: parent.radius; shown: button.visualFocus }

                    }

                    GridLayout {
                        anchors.centerIn: parent
                        columns: root.itemLayout === "vertical" ? 1 : 2
                        rowSpacing: Units.dp(4)
                        columnSpacing: Units.dp(4)

                        MaterialIcon {
                            id: glyph

                            Layout.alignment: Qt.AlignHCenter
                            icon: button.modelData.icon
                            iconSize: Units.dp(24)
                            color: button.selected ? Theme.onSecondaryContainer : Theme.onSurfaceVariant

                            Badge {
                                target: glyph
                                visible: !!button.modelData.showBadge || (button.modelData.badgeCount || 0) > 0
                                count: button.modelData.badgeCount || 0
                                variant: button.modelData.badgeCount ? "large" : "small"
                            }

                        }

                        TypeText {
                            id: label

                            Layout.alignment: Qt.AlignHCenter
                            text: button.modelData.text
                            typescale: Typography.label.medium
                            color: button.selected ? Theme.secondary : Theme.onSurfaceVariant
                        }

                    }

                }

            }

        }

    }

}
