import ".."
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

Rectangle {
    id: root

    property string title: ""
    property var destinations: []
    property int currentIndex: 0

    signal activated(int index, var destination)

    function move(from, delta) {
        for (let n = 1; n <= destinations.length; n++) {
            const i = (from + delta * n + destinations.length * 2) % destinations.length;
            if (destinations[i].enabled !== false) {
                entries.itemAt(i).forceActiveFocus();
                return ;
            }
        }
    }

    implicitWidth: Units.dp(360)
    implicitHeight: Units.dp(500)
    color: Theme.surfaceContainerLow
    topRightRadius: Units.dp(16)
    bottomRightRadius: Units.dp(16)

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Units.dp(12)
        spacing: 0

        TypeText {
            visible: root.title.length > 0
            text: root.title
            typescale: Typography.title.small
            color: Theme.onSurfaceVariant
            Layout.fillWidth: true
            Layout.leftMargin: Units.dp(16)
            Layout.preferredHeight: Units.dp(56)
            verticalAlignment: Text.AlignVCenter
        }

        Flickable {
            id: drawerScroll

            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: column.implicitHeight
            clip: true

            Column {
                id: column

                width: parent.width

                Repeater {
                    id: entries

                    model: root.destinations

                    delegate: Controls.ItemDelegate {
                        id: item

                        required property var modelData
                        required property int index
                        readonly property bool selected: root.currentIndex === index

                        width: column.width
                        height: Units.dp(56)
                        leftPadding: Spacing.space200
                        rightPadding: Spacing.space300
                        enabled: modelData.enabled !== false
                        // ItemDelegate is not tab-focusable by default; destinations must be.
                        focusPolicy: Qt.StrongFocus
                        Accessible.selected: selected
                        Accessible.name: modelData.text
                        Keys.onUpPressed: root.move(index, -1)
                        Keys.onDownPressed: root.move(index, 1)
                        Keys.onPressed: (event) => {
                            if (event.key === Qt.Key_Home) {
                                root.move(root.destinations.length - 1, 1);
                                event.accepted = true;
                            } else if (event.key === Qt.Key_End) {
                                root.move(0, -1);
                                event.accepted = true;
                            }
                        }
                        onActiveFocusChanged: {
                            if (activeFocus) {
                                if (y < drawerScroll.contentY)
                                    drawerScroll.contentY = y;
                                else if (y + height > drawerScroll.contentY + drawerScroll.height)
                                    drawerScroll.contentY = y + height - drawerScroll.height;
                            }
                        }
                        onClicked: {
                            root.currentIndex = index;
                            root.activated(index, modelData);
                        }

                        background: Rectangle {
                            radius: Units.md.sys.shape.corner.extraLarge
                            color: item.selected ? Theme.secondaryContainer : "transparent"

                            Rectangle {
                                anchors.fill: parent
                                radius: parent.radius
                                color: Theme.onSurface
                                opacity: StateLayer.opacityFor(item.enabled, item.down, item.visualFocus, item.hovered)
                            }

                            FocusRing { targetRadius: parent.radius; shown: item.visualFocus }

                        }

                        contentItem: RowLayout {
                            spacing: Units.dp(12)

                            MaterialIcon {
                                icon: item.modelData.icon || ""
                                iconSize: Units.dp(24)
                                color: item.selected ? Theme.onSecondaryContainer : Theme.onSurfaceVariant
                            }

                            TypeText {
                                Layout.fillWidth: true
                                text: item.modelData.text
                                typescale: Typography.label.large
                                color: item.selected ? Theme.onSecondaryContainer : Theme.onSurfaceVariant
                            }

                            TypeText {
                                visible: !!item.modelData.badge
                                text: item.modelData.badge || ""
                                typescale: Typography.label.large
                                color: Theme.onSurfaceVariant
                            }

                        }

                    }

                }

            }

            ScrollBar {
                flickable: drawerScroll
                anchors.right: parent.right
            }

        }

    }

}
