import ".."
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

Controls.Drawer {
    id: root

    default property alias body: column.data
    property Component footer: null
    property string title: ""
    property bool showDivider: !modal

    edge: Qt.RightEdge
    parent: Controls.Overlay.overlay
    width: Math.min(Units.dp(400), parent ? parent.width : Units.dp(400))
    height: parent ? parent.height : Units.dp(600)
    modal: true
    focus: true
    padding: Spacing.space300
    closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutside

    background: Rectangle {
        color: root.modal ? Theme.surfaceContainerLow : Theme.surface

        Rectangle {
            visible: root.showDivider
            width: Units.dp(1)
            height: parent.height
            color: Theme.outlineVariant
        }

    }

    Controls.Overlay.modal: Rectangle {
        color: Qt.rgba(Theme.scrim.r, Theme.scrim.g, Theme.scrim.b, 0.32)
    }

    contentItem: ColumnLayout {
        spacing: Units.dp(12)

        RowLayout {
            Layout.fillWidth: true

            TypeText {
                Layout.fillWidth: true
                text: root.title
                color: Theme.onSurfaceVariant
                typescale: Typography.title.large
            }

            AppBarIconButton {
                symbol: "close"
                accessibleName: "Close sheet"
                onClicked: root.close()
            }

        }

        Flickable {
            id: sideScroll

            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: column.implicitHeight
            clip: true

            ColumnLayout {
                id: column

                width: parent.width
                spacing: Spacing.space200
            }

            ScrollBar {
                flickable: sideScroll
                anchors.right: parent.right
            }

        }

        Item {
            visible: root.footer !== null
            Layout.fillWidth: true
            Layout.preferredHeight: Units.dp(72)

            Loader {
                anchors.fill: parent
                anchors.topMargin: Units.dp(16)
                anchors.bottomMargin: Units.dp(24)
                sourceComponent: root.footer
            }

        }

    }

    enter: Transition {
        NumberAnimation {
            duration: Motion.duration(Motion.durationMedium4)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingEmphasizedDecelerate
        }

    }

    exit: Transition {
        NumberAnimation {
            duration: Motion.duration(Motion.durationShort4)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingEmphasizedAccelerate
        }

    }

}
