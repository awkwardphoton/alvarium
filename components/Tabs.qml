import ".."
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

Item {
    id: root

    property var tabs: [] // [{text,icon,badgeCount,enabled}]
    property string variant: "primary"
    property bool scrollable: false
    property int currentIndex: 0
    readonly property bool hasIcons: tabs.some((t) => {
        return !!t.icon;
    })

    // Optional hover targets for consumers that switch tabs during a drag.
    property var dragKeys:[]
    signal dragEntered(int index,var drag)
    signal dragExited(int index)
    signal activated(int index)

    function move(from, delta) {
        for (let n = 1; n <= tabs.length; n++) {
            let i = (from + delta * n + tabs.length * 2) % tabs.length;
            if (tabs[i].enabled !== false) {
                currentIndex = i;
                repeater.itemAt(i).forceActiveFocus();
                activated(i);
                return ;
            }
        }
    }

    implicitWidth: Units.dp(360)
    implicitHeight: Units.dp(hasIcons ? 64 : 48)
    Accessible.role: Accessible.PageTabList

    Flickable {
        anchors.fill: parent
        clip: true
        contentWidth: row.width
        contentHeight: height
        boundsBehavior: Flickable.StopAtBounds

        Row {
            id: row

            height: parent.height
            width: root.scrollable ? implicitWidth : root.width

            Repeater {
                id: repeater

                model: root.tabs

                delegate: Controls.AbstractButton {
                    id: tab
                    objectName:"tab-"+index

                    required property var modelData
                    required property int index

                    width: root.scrollable ? Math.max(Units.dp(90), label.implicitWidth + Units.dp(48)) : root.width / Math.max(1, root.tabs.length)
                    height: root.height
                    enabled: modelData.enabled !== false
                    hoverEnabled: true
                    Accessible.role: Accessible.PageTab
                    Accessible.name: modelData.text || modelData
                    Accessible.selected: root.currentIndex === index
                    onClicked: {
                        root.currentIndex = index;
                        root.activated(index);
                    }
                    Keys.onRightPressed: root.move(index, 1)
                    Keys.onLeftPressed: root.move(index, -1)
                    Keys.onPressed: (event) => {
                        if (event.key === Qt.Key_Home) {
                            root.move(root.tabs.length - 1, 1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_End) {
                            root.move(0, -1);
                            event.accepted = true;
                        }
                    }

                    DropArea {
                        anchors.fill:parent
                        enabled:root.dragKeys.length>0
                        keys:root.dragKeys
                        onEntered:drag=>root.dragEntered(tab.index,drag)
                        onExited:root.dragExited(tab.index)
                        onDropped:drop=>{root.dragExited(tab.index);drop.accepted=false;}
                    }
                    Badge {
                        target: tab.modelData.icon ? tab.contentItem.children[0] : label
                        visible: !!tab.modelData.showBadge || (tab.modelData.badgeCount || 0) > 0
                        count: tab.modelData.badgeCount || 0
                        variant: tab.modelData.badgeCount ? "large" : "small"
                    }

                    Rectangle {
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        height: Units.dp(root.variant === "primary" ? 3 : 2)
                        width: root.currentIndex === tab.index ? (root.variant === "primary" ? Math.max(Units.dp(24), label.implicitWidth + Units.dp(4)) : tab.width) : 0
                        radius: root.variant === "primary" ? height / 2 : 0
                        color: Theme.primary

                        Behavior on width {
                            enabled: !Motion.reducedMotion
                            NumberAnimation {
                                duration: Motion.duration(Motion.durationShort3)
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Motion.easingStandard
                            }

                        }

                    }

                    background: Item {
                        Rectangle {
                            anchors.fill: parent
                            color: Theme.onSurface
                            opacity: StateLayer.opacityFor(tab.enabled, tab.down, tab.visualFocus, tab.hovered)
                        }
                        // On the tab's own edges, so the scroll clip does not cut it.
                        FocusRing { anchors.margins: 0; shown: tab.visualFocus; targetRadius: Units.md.sys.shape.corner.small }
                    }

                    // Controls resize contentItem to the tab, so center the column inside it.
                    contentItem: Item {
                        implicitWidth: tabContent.implicitWidth
                        implicitHeight: tabContent.implicitHeight
                        Column {
                            id: tabContent
                            anchors.centerIn: parent
                            spacing: Spacing.space25

                            MaterialIcon {
                                visible: !!tab.modelData.icon
                                anchors.horizontalCenter: parent.horizontalCenter
                                icon: tab.modelData.icon || ""
                                iconSize: Units.dp(24)
                                color: label.color
                            }

                            TypeText {
                                id: label

                                anchors.horizontalCenter: parent.horizontalCenter
                                text: tab.modelData.text || tab.modelData
                                typescale: Typography.title.small
                                color: !tab.enabled ? Qt.rgba(Theme.onSurface.r, Theme.onSurface.g, Theme.onSurface.b, 0.38) : root.currentIndex === tab.index ? (root.variant === "primary" ? Theme.primary : Theme.onSurface) : Theme.onSurfaceVariant
                            }

                        }
                    }

                }

            }

        }

    }

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: Units.dp(1)
        color: Theme.outlineVariant
        z: -1
    }

}
