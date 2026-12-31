import QtQuick
import QtQuick.Layouts
import "." as UI

Item {
    id: root
    // Safe insets come from the host platform. Desktop client windows already exclude shell bars.
    property real safeTop: 0
    property real safeBottom: 0
    property real safeLeft: 0
    property real safeRight: 0
    property bool mirrored: Qt.application.layoutDirection === Qt.RightToLeft
    property Component topBar: null
    property Component bottomBar: null
    property Component leadingRail: null
    property Component trailingRail: null
    default property alias content: host.data
    readonly property alias contentItem: host
    readonly property string widthClass: UI.LayoutTokens.widthClass(width)
    ColumnLayout {
        x: root.safeLeft; y: root.safeTop
        width: Math.max(0, root.width-root.safeLeft-root.safeRight)
        height: Math.max(0, root.height-root.safeTop-root.safeBottom)
        spacing: 0
        Loader { Layout.fillWidth: true; visible: !!root.topBar; sourceComponent: root.topBar }
        RowLayout {
            Layout.fillWidth: true; Layout.fillHeight: true; spacing: 0
            layoutDirection: root.mirrored ? Qt.RightToLeft : Qt.LeftToRight
            Loader { Layout.fillHeight:true; visible:!!root.leadingRail; sourceComponent:root.leadingRail }
            FocusScope { id:host; Layout.fillWidth:true; Layout.fillHeight:true; Layout.minimumWidth:0 }
            Loader { Layout.fillHeight:true; visible:!!root.trailingRail; sourceComponent:root.trailingRail }
        }
        Loader { Layout.fillWidth: true; visible: !!root.bottomBar; sourceComponent: root.bottomBar }
    }
}
