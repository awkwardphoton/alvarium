import ".."
import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property var segments: [] // [{text, icon, enabled}]
    property bool multiSelect: false
    property bool selectionRequired: true
    property var selectedIndices: [0]
    property int currentIndex: selectedIndices.length ? selectedIndices[0] : -1

    signal activated(int index)

    function move(from, delta) {
        for (let n = 1; n <= segments.length; n++) {
            const i = (from + delta * n + segments.length * 2) % segments.length;
            if (segments[i].enabled !== false) {
                items.itemAt(i).forceActiveFocus();
                return ;
            }
        }
    }

    function choose(index) {
        if (index < 0 || index >= segments.length || segments[index].enabled === false)
            return ;

        let next = selectedIndices.slice();
        const at = next.indexOf(index);
        if (at >= 0) {
            if (!selectionRequired || next.length > 1)
                next.splice(at, 1);

        } else if (multiSelect) {
            next.push(index);
        } else {
            next = [index];
        }
        selectedIndices = next;
        activated(index);
    }

    implicitWidth: Units.dp(320)
    implicitHeight: Units.dp(48)

    RowLayout {
        anchors.fill: parent
        spacing: -Units.dp(1)

        Repeater {
            id: items

            model: root.segments

            delegate: Button {
                required property var modelData
                required property int index

                Layout.fillWidth: true
                Layout.minimumWidth: Units.dp(48)
                text: typeof modelData === "string" ? modelData : modelData.text || ""
                enabled: modelData.enabled !== false
                checked: root.selectedIndices.indexOf(index) >= 0
                symbol: checked ? "check" : modelData.icon || ""
                variant: "outlined"
                leftPadding: Units.dp(12)
                rightPadding: leftPadding
                backgroundColor: checked ? Theme.secondaryContainer : "transparent"
                textColor: checked ? Theme.onSecondaryContainer : Theme.onSurface
                leftCorner: index === 0 ? Units.dp(20) : 0
                rightCorner: index === root.segments.length - 1 ? Units.dp(20) : 0
                Keys.onLeftPressed: root.move(index, -1)
                Keys.onRightPressed: root.move(index, 1)
                onClicked: root.choose(index)

                background: Rectangle {
                    color: parent.backgroundColor
                    border.width: Units.dp(1)
                    border.color: Theme.outline
                    topLeftRadius: parent.leftCorner
                    bottomLeftRadius: parent.leftCorner
                    topRightRadius: parent.rightCorner
                    bottomRightRadius: parent.rightCorner
                }

            }

        }

    }

}
