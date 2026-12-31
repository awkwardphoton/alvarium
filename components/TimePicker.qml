import ".."
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

Controls.Popup {
    id: root

    property int hour: 12
    property int minute: 0
    property bool use24Hour: false
    property string mode: "dial" // dial, input
    property int orientation: Qt.Vertical
    readonly property var timeStyle: mode === "input" ? Typography.display.medium : Typography.display.large
    readonly property font timeFont: Qt.font({
        "family": timeStyle.family,
        "weight": timeStyle.weight,
        "pixelSize": timeStyle.pixelSize,
        "letterSpacing": timeStyle.tracking,
        "variableAxes": timeStyle.font.variableAxes
    })
    readonly property bool horizontalLayout: mode === "dial" && orientation === Qt.Horizontal && (!parent || parent.width >= Units.dp(640))
    property bool selectingMinute: false
    property int draftHour: Math.max(0, Math.min(23, hour))
    property int draftMinute: Math.max(0, Math.min(59, minute))
    readonly property int displayHour: use24Hour ? draftHour : (draftHour % 12 || 12)
    readonly property bool validInput: mode !== "input" || (hours.acceptableInput && minutes.acceptableInput)
    property bool outcomeDelivered: false

    signal accepted(int hour, int minute)
    signal rejected()

    function setHour(h) {
        draftHour = use24Hour ? h : h % 12 + (draftHour >= 12 ? 12 : 0);
    }

    function setFromPoint(x, y) {
        const dx = x - dial.width / 2, dy = y - dial.height / 2;
        let angle = (Math.atan2(dx, -dy) + Math.PI * 2) % (Math.PI * 2);
        if (selectingMinute) {
            draftMinute = Math.round(angle / (Math.PI * 2) * 60) % 60;
        } else {
            let h = Math.round(angle / (Math.PI * 2) * 12) % 12;
            if (use24Hour)
                h = Math.hypot(dx, dy) < dial.width * 0.3 ? (h === 0 ? 0 : h + 12) : (h === 0 ? 12 : h);

            setHour(h);
        }
    }

    function commit() {
        if (!validInput)
            return ;

        if (mode === "input") {
            setHour(Number(hours.text));
            draftMinute = Number(minutes.text);
        }
        hour = draftHour;
        minute = draftMinute;
        outcomeDelivered = true;
        accepted(hour, minute);
        close();
    }

    onClosed: {
        if (!outcomeDelivered)
            rejected();

    }
    onDraftHourChanged: {
        if (mode === "dial")
            hours.text = String(displayHour).padStart(2, "0");

    }
    onDraftMinuteChanged: {
        if (mode === "dial")
            minutes.text = String(draftMinute).padStart(2, "0");

    }
    parent: Controls.Overlay.overlay
    x: parent ? (parent.width - width) / 2 : 0
    y: parent ? (parent.height - height) / 2 : 0
    width: Math.min(Units.dp(horizontalLayout && mode === "dial" ? 640 : 328), parent ? parent.width - Units.dp(32) : Units.dp(328))
    modal: true
    focus: true
    padding: Spacing.space300
    onOpened: {
        outcomeDelivered = false;
        draftHour = Math.max(0, Math.min(23, hour));
        draftMinute = Math.max(0, Math.min(59, minute));
        hours.text = String(displayHour).padStart(2, "0");
        minutes.text = String(draftMinute).padStart(2, "0");
    }
    closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutside

    background: Rectangle {
        color: Theme.surfaceContainerHigh
        radius: Units.md.sys.shape.corner.extraLarge
    }

    Controls.Overlay.modal: Rectangle {
        color: Qt.rgba(Theme.scrim.r, Theme.scrim.g, Theme.scrim.b, 0.32)
    }

    contentItem: ColumnLayout {
        spacing: Units.dp(20)

        TypeText {
            text: "Select time"
            typescale: Typography.label.medium
            color: Theme.onSurfaceVariant
        }

        GridLayout {
            columns: root.horizontalLayout && root.mode === "dial" ? 2 : 1
            columnSpacing: Units.dp(24)
            rowSpacing: Units.dp(24)

            ColumnLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: Spacing.space200

                RowLayout {
                    spacing: 0

                    Controls.TextField {
                        id: hours

                        objectName: "hourInput"
                        Accessible.name: "Hour"
                        readOnly: root.mode !== "input"
                        implicitWidth: Units.dp(root.use24Hour && root.mode === "dial" && !root.horizontalLayout ? 114 : 96)
                        implicitHeight: Units.dp(root.mode === "input" ? 72 : 80)
                        horizontalAlignment: Text.AlignHCenter
                        font: root.timeFont
                        color: root.selectingMinute ? Theme.onSurface : Theme.onPrimaryContainer
                        inputMethodHints: Qt.ImhDigitsOnly
                        maximumLength: 2
                        text: String(root.displayHour).padStart(2, "0")
                        onActiveFocusChanged: {
                            if (activeFocus)
                                root.selectingMinute = false;

                        }

                        TapHandler {
                            enabled: root.mode === "dial"
                            onTapped: root.selectingMinute = false
                        }

                        validator: IntValidator {
                            bottom: root.use24Hour ? 0 : 1
                            top: root.use24Hour ? 23 : 12
                        }

                        background: Rectangle {
                            radius: Units.md.sys.shape.corner.small
                            color: root.selectingMinute ? Theme.surfaceContainerHighest : Theme.primaryContainer
                        }

                    }

                    Text {
                        Layout.preferredWidth: Units.dp(24)
                        Layout.maximumWidth: Units.dp(24)
                        horizontalAlignment: Text.AlignHCenter
                        text: ":"
                        font: root.timeFont
                        color: Theme.onSurface
                    }

                    Controls.TextField {
                        id: minutes

                        objectName: "minuteInput"
                        Accessible.name: "Minute"
                        readOnly: root.mode !== "input"
                        implicitWidth: Units.dp(root.use24Hour && root.mode === "dial" && !root.horizontalLayout ? 114 : 96)
                        implicitHeight: Units.dp(root.mode === "input" ? 72 : 80)
                        horizontalAlignment: Text.AlignHCenter
                        font: root.timeFont
                        color: root.selectingMinute ? Theme.onPrimaryContainer : Theme.onSurface
                        inputMethodHints: Qt.ImhDigitsOnly
                        maximumLength: 2
                        text: String(root.draftMinute).padStart(2, "0")
                        onActiveFocusChanged: {
                            if (activeFocus)
                                root.selectingMinute = true;

                        }

                        TapHandler {
                            enabled: root.mode === "dial"
                            onTapped: root.selectingMinute = true
                        }

                        validator: IntValidator {
                            bottom: 0
                            top: 59
                        }

                        background: Rectangle {
                            radius: Units.md.sys.shape.corner.small
                            color: root.selectingMinute ? Theme.primaryContainer : Theme.surfaceContainerHighest
                        }

                    }

                    Column {
                        Layout.leftMargin: Units.dp(12)
                        visible: !root.use24Hour && !root.horizontalLayout
                        spacing: 0

                        Repeater {
                            model: ["AM", "PM"]

                            Controls.Button {
                                required property string modelData
                                required property int index

                                width: Units.dp(52)
                                height: Units.dp(root.mode === "input" ? 36 : 40)
                                text: modelData
                                onClicked: root.draftHour = root.draftHour % 12 + index * 12

                                background: Rectangle {
                                    color: (root.draftHour >= 12 ? 1 : 0) === index ? Theme.tertiaryContainer : "transparent"
                                    border.width: Units.dp(1)
                                    border.color: Theme.outline
                                    radius: Units.md.sys.shape.corner.extraSmall
                                    FocusRing { targetRadius: parent.radius; shown: parent.parent.visualFocus }
                                }

                                contentItem: TypeText {
                                    text: parent.text
                                    typescale: Typography.title.medium
                                    color: (root.draftHour >= 12 ? 1 : 0) === index ? Theme.onTertiaryContainer : Theme.onSurfaceVariant
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }

                            }

                        }

                    }

                }

                Row {
                    visible: root.horizontalLayout && !root.use24Hour
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 0

                    Repeater {
                        model: ["AM", "PM"]

                        Controls.Button {
                            required property string modelData
                            required property int index

                            width: Units.dp(108)
                            height: Units.dp(38)
                            text: modelData
                            onClicked: root.draftHour = root.draftHour % 12 + index * 12

                            background: Rectangle {
                                radius: Units.md.sys.shape.corner.extraSmall
                                color: (root.draftHour >= 12 ? 1 : 0) === index ? Theme.tertiaryContainer : "transparent"
                                border.width: Units.dp(1)
                                border.color: Theme.outline
                                FocusRing { targetRadius: parent.radius; shown: parent.parent.visualFocus }
                            }

                            contentItem: TypeText {
                                text: parent.text
                                typescale: Typography.title.medium
                                color: (root.draftHour >= 12 ? 1 : 0) === index ? Theme.onTertiaryContainer : Theme.onSurfaceVariant
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }

                        }

                    }

                }

            }

            Rectangle {
                id: dial

                readonly property real angle: (root.selectingMinute ? root.draftMinute / 60 : root.draftHour % 12 / 12) * Math.PI * 2
                readonly property real handLength: Units.dp(root.use24Hour && !root.selectingMinute && (root.draftHour === 0 || root.draftHour > 12) ? 64 : 100)

                visible: root.mode === "dial"
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: Units.dp(256)
                implicitHeight: implicitWidth
                radius: width / 2
                color: Theme.surfaceContainerHighest

                Rectangle {
                    x: parent.width / 2 - width / 2
                    y: parent.height / 2 - height
                    width: Units.dp(2)
                    height: dial.handLength
                    color: Theme.primary

                    transform: Rotation {
                        origin.x: Units.dp(1)
                        origin.y: dial.handLength
                        angle: dial.angle * 180 / Math.PI
                    }

                }

                Rectangle {
                    width: Units.dp(48)
                    height: width
                    radius: width / 2
                    x: dial.width / 2 + Math.sin(dial.angle) * dial.handLength - width / 2
                    y: dial.height / 2 - Math.cos(dial.angle) * dial.handLength - height / 2
                    color: Theme.primary
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: Units.dp(8)
                    height: width
                    radius: width / 2
                    color: Theme.primary
                }

                Repeater {
                    model: root.use24Hour && !root.selectingMinute ? 24 : 12

                    delegate: TypeText {
                        required property int index
                        readonly property real theta: index % 12 / 12 * Math.PI * 2
                        readonly property real r: Units.dp(index >= 12 ? 64 : 100)
                        readonly property int value: root.selectingMinute ? index * 5 : root.use24Hour ? (index === 0 ? 12 : index === 12 ? 0 : index) : index || 12

                        x: dial.width / 2 + Math.sin(theta) * r - width / 2
                        y: dial.height / 2 - Math.cos(theta) * r - height / 2
                        width: Units.dp(40)
                        height: Units.dp(40)
                        text: String(value).padStart(root.selectingMinute ? 2 : 1, "0")
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        typescale: Typography.body.large
                        color: value === (root.selectingMinute ? root.draftMinute : root.use24Hour ? root.draftHour : root.displayHour) ? Theme.onPrimary : Theme.onSurface
                    }

                }

                MouseArea {
                    anchors.fill: parent
                    onPressed: (mouse) => {
                        return root.setFromPoint(mouse.x, mouse.y);
                    }
                    onPositionChanged: (mouse) => {
                        if (pressed)
                            root.setFromPoint(mouse.x, mouse.y);

                    }
                    onReleased: root.selectingMinute = true
                }

            }

        }

        RowLayout {
            Layout.fillWidth: true

            AppBarIconButton {
                symbol: root.mode === "dial" ? "keyboard" : "schedule"
                accessibleName: "Toggle keyboard and clock"
                onClicked: {
                    if (root.mode === "input" && root.validInput) {
                        root.setHour(Number(hours.text));
                        root.draftMinute = Number(minutes.text);
                    }
                    root.mode = root.mode === "dial" ? "input" : "dial";
                    hours.text = String(root.displayHour).padStart(2, "0");
                    minutes.text = String(root.draftMinute).padStart(2, "0");
                }
            }

            Item {
                Layout.fillWidth: true
            }

            Button {
                text: "Cancel"
                variant: "text"
                onClicked: {
                    root.outcomeDelivered = true;
                    root.rejected();
                    root.close();
                }
            }

            Button {
                text: "OK"
                variant: "text"
                enabled: root.validInput
                onClicked: root.commit()
            }

        }

    }

    enter: Transition {
        NumberAnimation {
            property: "opacity"
            from: 0
            to: 1
            duration: Motion.duration(Motion.durationShort3)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingEmphasizedDecelerate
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

}
