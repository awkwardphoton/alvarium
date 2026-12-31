pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.impl as ControlsImpl
import QtQuick.Layouts
import "../.."
import "../../components" as UI

UI.StatusPill {
    id: root
    property bool filledBar: false
    property bool showIcon: true
    readonly property var mediaScheme: NowPlaying.palette.schemes?.[root.filledBar ? "dark" : ColorSettings.mode] || ({})
    readonly property color mediaBackground: mediaScheme.primary_container
        || (root.filledBar ? Colors.darkPrimaryContainer : Colors.primaryContainer)
    readonly property color mediaForeground: mediaScheme.on_primary_container
        || (root.filledBar ? Colors.darkOnPrimaryContainer : Colors.onPrimaryContainer)
    visible: NowPlaying.available
    readonly property string label: [NowPlaying.trackArtist, NowPlaying.trackTitle].filter(value => value).join(" - ") || "Now playing"
    property string displayedLabel: ""
    property string outgoingLabel: ""
    property real labelMix: 1
    property bool ready: false
    Component.onCompleted: { displayedLabel = label; ready = true; }
    onLabelChanged: {
        if (!ready) return;
        // Rapid metadata updates replace the pending transition cleanly.
        labelFade.stop();
        outgoingLabel = displayedLabel;
        displayedLabel = label;
        labelMix = 0;
        labelFade.start();
    }
    NumberAnimation {
        id: labelFade
        target: root
        property: "labelMix"
        to: 1
        duration: Motion.duration(Motion.durationShort3)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.easingStandard
        onFinished: root.outgoingLabel = ""
    }
    implicitWidth: Math.min(Units.dp(280), content.implicitWidth + leftPadding + rightPadding)
    iconSize: Units.trayIconSize
    Behavior on implicitWidth {
        enabled: !Motion.reducedMotion
        NumberAnimation {
            duration: Motion.duration(Motion.durationMedium2)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingStandard
        }
    }
    Accessible.name: label + ". Open media controls"
    onClicked: mediaPopup.toggle()
    backgroundColor: root.hovered ? Qt.lighter(root.mediaBackground, 1.08) : root.mediaBackground
    textColor: root.mediaForeground
    Behavior on backgroundColor {
        enabled: !Motion.reducedMotion
        ColorAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
    }
    contentItem: RowLayout {
        id: content
        spacing: root.iconTextSpacing
        Item {
            visible: root.showIcon
            Layout.preferredWidth: root.iconSize
            Layout.preferredHeight: root.iconSize
            Layout.alignment: Qt.AlignVCenter
            ControlsImpl.ColorImage {
                anchors.fill: parent
                source: "../../assets/icons/google-chrome.svg"
                sourceSize: Qt.size(Math.ceil(root.iconSize * 3), Math.ceil(root.iconSize * 3))
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
                color: root.textColor
                opacity: root.hovered ? 0 : 1
                Behavior on opacity {
                    enabled: !Motion.reducedMotion
                    NumberAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
                }
                Behavior on color {
                    enabled: !Motion.reducedMotion
                    ColorAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
                }
            }
            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: root.textColor
                opacity: root.hovered ? 1 : 0
                Behavior on opacity {
                    enabled: !Motion.reducedMotion
                    NumberAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
                }
                UI.MaterialIcon {
                    anchors.centerIn: parent
                    icon: "play_arrow"
                    fill: 1
                    iconSize: root.iconSize
                    color: root.backgroundColor
                }
            }
        }
        Item {
            Layout.fillWidth: true
            implicitWidth: currentLabel.implicitWidth
            implicitHeight: currentLabel.implicitHeight
            clip: true
            Text {
                anchors.fill: parent
                text: root.outgoingLabel
                opacity: 1 - root.labelMix
                font: currentLabel.font
                color: currentLabel.color
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                visible: root.outgoingLabel.length > 0
            }
            Text {
                id: currentLabel
                anchors.fill: parent
                text: root.displayedLabel
                opacity: root.labelMix
                font: root.font
                color: root.textColor
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                Behavior on color {
                    enabled: !Motion.reducedMotion
                    ColorAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
                }
            }
        }
    }
    NowPlayingPopup { id: mediaPopup; triggerItem: root }
}
