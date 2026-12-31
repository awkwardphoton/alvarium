import ".."
import "../modules/bar" as Bar
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

Controls.Popup {
    id: root

    default property alias body: bodyColumn.data
    property string title: ""
    property string supportingText: ""
    property string symbol: ""
    property bool fullScreen: false
    property string acceptText: "OK"
    property string rejectText: "Cancel"
    property bool acceptEnabled: true
    property bool rejectEnabled: true
    property bool closeOnAccept: true
    property bool outcomeDelivered: false

    signal accepted()
    signal rejected()

    function accept() {
        if (acceptEnabled) {
            outcomeDelivered = true;
            accepted();
            if (closeOnAccept) close();
        }
    }

    function reject() {
        if (!rejectEnabled) return;
        outcomeDelivered = true;
        rejected();
        close();
    }

    onOpened: outcomeDelivered = false
    onClosed: {
        if (!outcomeDelivered) {
            rejected();
        }
    }
    parent: Controls.Overlay.overlay
    anchors.centerIn: parent
    modal: true
    focus: true
    closePolicy: Controls.Popup.CloseOnEscape
    width: fullScreen ? (parent ? parent.width : Units.dp(560)) : Math.min(Units.dp(560), Math.max(Units.dp(280), parent ? parent.width - Units.dp(48) : Units.dp(360)))
    height: fullScreen && parent ? parent.height : Math.min(implicitHeight, parent ? parent.height - Units.dp(48) : implicitHeight)
    padding: fullScreen ? 0 : Units.dp(24)

    background: Rectangle {
        color: Theme.surfaceContainerHigh
        radius: root.fullScreen ? 0 : Units.dp(28)
        Bar.SurfaceElevation {anchors.fill:parent;z:-1;radius:parent.radius;level:ElevationStyle.floatingSurfaceLevel;visible:!root.fullScreen}
    }

    Controls.Overlay.modal: Rectangle {
        color: Qt.rgba(Theme.scrim.r, Theme.scrim.g, Theme.scrim.b, 0.32)
    }

    enter: Transition {
        ParallelAnimation {
            NumberAnimation {
                property: "opacity"
                from: 0
                to: 1
                duration: Motion.duration(Motion.durationShort3)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.easingStandard
            }

            NumberAnimation {
                property: "scale"
                from: 0.9
                to: 1
                duration: Motion.duration(Motion.durationMedium1)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.easingEmphasizedDecelerate
            }

        }

    }

    exit: Transition {
        NumberAnimation {
            property: "opacity"
            to: 0
            duration: Motion.duration(Motion.durationShort2)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingEmphasizedAccelerate
        }

    }

    contentItem: ColumnLayout {
        spacing: 0

        RowLayout {
            visible: root.fullScreen
            Layout.fillWidth: true
            Layout.preferredHeight: Units.dp(56)
            spacing: Spacing.space100

            AppBarIconButton {
                symbol: "close"
                accessibleName: "Close dialog"
                enabled: root.rejectEnabled
                onClicked: root.reject()
            }

            TypeText {
                Layout.fillWidth: true
                text: root.title
                typescale: Typography.title.large
                color: Theme.onSurface
                elide: Text.ElideRight
            }

            Button {
                text: root.acceptText
                variant: "text"
                enabled: root.acceptEnabled
                onClicked: root.accept()
            }

        }

        MaterialIcon {
            visible: !root.fullScreen && root.symbol.length > 0
            Layout.alignment: Qt.AlignHCenter
            icon: root.symbol
            iconSize: Units.dp(24)
            color: Theme.secondary
            Layout.bottomMargin: Units.dp(16)
        }

        TypeText {
            visible: !root.fullScreen && root.title.length > 0
            Layout.fillWidth: true
            text: root.title
            typescale: Typography.headline.small
            color: Theme.onSurface
            wrapMode: Text.Wrap
            horizontalAlignment: root.symbol.length ? Text.AlignHCenter : Text.AlignLeft
            Layout.bottomMargin: Units.dp(16)
        }

        Flickable {
            id: bodyScroll

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0
            Layout.leftMargin: root.fullScreen ? Units.dp(24) : 0
            Layout.rightMargin: Layout.leftMargin
            Layout.topMargin: root.fullScreen ? Units.dp(24) : 0
            Layout.bottomMargin: Layout.topMargin
            implicitHeight: bodyColumn.implicitHeight
            contentWidth: width
            contentHeight: bodyColumn.implicitHeight
            clip: true

            ColumnLayout {
                id: bodyColumn

                width: parent.width
                spacing: Spacing.space200

                TypeText {
                    visible: root.supportingText.length > 0
                    Layout.fillWidth: true
                    text: root.supportingText
                    typescale: Typography.body.medium
                    color: Theme.onSurfaceVariant
                    wrapMode: Text.Wrap
                }

            }

            ScrollBar {
                flickable: bodyScroll
                anchors.right: parent.right
            }

        }

        RowLayout {
            visible: !root.fullScreen
            Layout.fillWidth: true
            Layout.topMargin: Units.dp(24)
            spacing: Spacing.space100

            Item {
                Layout.fillWidth: true
            }

            Button {
                visible: root.rejectText.length > 0
                text: root.rejectText
                enabled: root.rejectEnabled
                variant: "text"
                onClicked: root.reject()
            }

            Button {
                visible: root.acceptText.length > 0
                text: root.acceptText
                enabled: root.acceptEnabled
                variant: "text"
                onClicked: root.accept()
            }

        }

    }

}
