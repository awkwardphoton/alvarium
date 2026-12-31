pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import ".."
import "../modules/bar" as Bar

Bar.StyledToolTip {
    id: root
    property string title: ""
    property var actions: []
    signal actionTriggered(int index)
    property real topPadding: Units.dp(12)
    property real bottomPadding: Spacing.space100
    property real leftPadding: Spacing.space200
    property real rightPadding: Spacing.space200
    property color textColor: Theme.onSurfaceVariant
    property color actionColor: Theme.primary
    // Override this slot for richer content, including actions or illustrations.
    property Component content: defaultContent
    cornerRadius: Units.md.sys.shape.corner.medium
    backgroundColor: Theme.surfaceContainer
    customContent: Component {
        Item {
            implicitHeight: body.implicitHeight + root.topPadding + root.bottomPadding
            Loader {
                id: body
                x: root.leftPadding
                y: root.topPadding
                width: parent.width - root.leftPadding - root.rightPadding
                sourceComponent: root.content
            }
        }
    }
    Component {
        id: defaultContent
        ColumnLayout {
            spacing: Spacing.space50
            TypeText {
                Layout.fillWidth: true
                visible: root.title.length > 0
                text: root.title
                color: root.textColor
                typescale: Typography.title.small
                wrapMode: Text.WordWrap
            }
            TypeText {
                Layout.fillWidth: true
                visible: root.text.length > 0
                text: root.text
                color: root.textColor
                typescale: Typography.body.medium
                wrapMode: Text.WordWrap
            }
            RowLayout {
                visible:root.actions.length>0
                spacing:Units.dp(8)
                Repeater { model:root.actions; Button { required property var modelData; required property int index; text:typeof modelData === "string" ? modelData : modelData.text; variant:"text"; textColor:root.actionColor; enabled:modelData.enabled !== false; onClicked:{root.actionTriggered(index);root.visible=false;} } }
            }
        }
    }
}
