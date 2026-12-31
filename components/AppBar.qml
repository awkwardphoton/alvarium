pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."
import "." as UI

Rectangle {
    id: root
    property string variant: "small" // small, search, medium-flexible, large-flexible
    property string title: ""
    property string subtitle: ""
    property string titleAlignment: "leading" // leading, center
    readonly property bool mirrored: Qt.application.layoutDirection === Qt.RightToLeft
    property string leadingIcon: "arrow_back"
    property string leadingAccessibleName: "Back"
    property var actions: [] // [{icon: "search", name: "Search"}]
    property Component leading: null
    property Component trailing: null
    property Component titleContent: null
    property string searchPlaceholder: "Search"
    property Flickable flickable: null
    property bool scrolled: flickable ? flickable.contentY > flickable.originY : false
    readonly property bool flexible: variant === "medium-flexible" || variant === "large-flexible"
    readonly property bool large: variant === "large-flexible"
    readonly property real minimumHeight: Units.dp(flexible ? (large ? (subtitle.length > 0 ? 152 : 120) : (subtitle.length > 0 ? 136 : 112)) : 64)
    property color containerColor: scrolled ? Theme.surfaceContainer : Theme.surface
    property color titleColor: Theme.onSurface
    property color subtitleColor: Theme.onSurfaceVariant
    property color leadingColor: Theme.onSurface
    property color actionColor: Theme.onSurfaceVariant
    signal leadingClicked()
    signal actionTriggered(int index)
    signal searchRequested()

    implicitWidth: 0
    implicitHeight: Math.max(minimumHeight, flexible ? Units.dp(64 + 12) + titleBlock.implicitHeight
        : variant === "search" ? minimumHeight : titleBlock.implicitHeight + Units.dp(16))
    color: containerColor
    Behavior on color {
        enabled: !Motion.reducedMotion; ColorAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
    LayoutMirroring.enabled: root.mirrored
    LayoutMirroring.childrenInherit: true

    RowLayout {
        id: topRow
        x: Units.dp(4)
        width: Math.max(0, root.width - Units.dp(8))
        height: Units.dp(64)
        spacing: 0
        Item {
            id: leadingArea
            visible: root.leading !== null || root.leadingIcon.length > 0
            implicitWidth: root.leading !== null ? leadingLoader.implicitWidth : Units.dp(48)
            implicitHeight: Units.dp(48)
            Loader { id: leadingLoader; anchors.centerIn: parent; sourceComponent: root.leading }
            UI.AppBarIconButton {
                objectName: "appBarLeadingButton"
                anchors.centerIn: parent
                visible: root.leading === null
                symbol: root.leadingIcon
                iconColor: root.leadingColor
                accessibleName: root.leadingAccessibleName
                onClicked: root.leadingClicked()
            }
        }
        Item { Layout.fillWidth: true }
        RowLayout {
            id: trailingArea
            spacing: 0
            Loader { visible: root.trailing !== null; sourceComponent: root.trailing }
            Repeater {
                model: root.trailing === null ? root.actions.slice(0, 3) : []
                delegate: UI.AppBarIconButton {
                    required property var modelData
                    required property int index
                    objectName: "appBarAction" + index
                    symbol: typeof modelData === "string" ? modelData : modelData.icon
                    accessibleName: typeof modelData === "string" ? modelData.replace(/_/g, " ") : modelData.name || modelData.icon.replace(/_/g, " ")
                    iconColor: root.actionColor
                    onClicked: root.actionTriggered(index)
                }
            }
        }
    }
    readonly property real leadingInset: leadingArea.visible ? leadingArea.width + Units.dp(8) : Units.dp(12)
    readonly property real trailingInset: trailingArea.width > 0 ? trailingArea.width + Units.dp(8) : Units.dp(12)
    readonly property real titleInset: titleAlignment === "center" ? Math.max(leadingInset, trailingInset) : leadingInset
    ColumnLayout {
        id: titleBlock
        objectName: "appBarTitle"
        visible: root.variant !== "search"
        x: root.flexible ? Units.dp(16) : Units.dp(4) + (root.titleAlignment === "center"
            ? root.titleInset : root.mirrored ? root.trailingInset : root.leadingInset)
        y: root.flexible ? Units.dp(64) : (root.height - height) / 2
        width: Math.max(0, root.flexible ? root.width - Units.dp(32) : root.width - Units.dp(8)
            - (root.titleAlignment === "center" ? 2 * root.titleInset : root.leadingInset + root.trailingInset))
        height: implicitHeight
        spacing: 0
        Loader { visible: root.titleContent !== null; sourceComponent: root.titleContent; Layout.alignment: root.titleAlignment === "center" ? Qt.AlignHCenter : Qt.AlignLeft }
        TypeText {
            visible: root.titleContent === null
            Layout.fillWidth: true
            text: root.title
            typescale: root.flexible ? (root.large ? Typography.display.small : Typography.headline.medium) : Typography.title.large
            color: root.titleColor
            horizontalAlignment: root.titleAlignment === "center" ? Text.AlignHCenter : root.mirrored ? Text.AlignRight : Text.AlignLeft
            wrapMode: root.flexible ? Text.WordWrap : Text.NoWrap
            elide: root.flexible ? Text.ElideNone : Text.ElideRight
        }
        TypeText {
            visible: root.subtitle.length > 0
            Layout.fillWidth: true
            text: root.subtitle
            typescale: root.flexible ? (root.large ? Typography.title.medium : Typography.label.large) : Typography.label.medium
            color: root.subtitleColor
            horizontalAlignment: root.titleAlignment === "center" ? Text.AlignHCenter : root.mirrored ? Text.AlignRight : Text.AlignLeft
            wrapMode: root.flexible ? Text.WordWrap : Text.NoWrap
            elide: root.flexible ? Text.ElideNone : Text.ElideRight
        }
    }
    Controls.Button {
        id: searchButton
        objectName: "appBarSearch"
        visible: root.variant === "search"
        x: root.mirrored ? root.trailingInset + Units.dp(4) : root.leadingInset + Units.dp(4)
        y: Units.dp(4)
        width: Math.max(0, root.width - root.leadingInset - root.trailingInset - Units.dp(8))
        height: Units.dp(56)
        leftPadding: Spacing.space300
        rightPadding: Spacing.space300
        Accessible.name: root.searchPlaceholder
        onClicked: root.searchRequested()
        background: Rectangle { radius: height / 2; color: root.scrolled ? Theme.surfaceContainerHighest : Theme.surfaceContainer }
        contentItem: TypeText {
            text: root.searchPlaceholder
            typescale: Typography.body.large
            color: Theme.onSurfaceVariant
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
    }
}
