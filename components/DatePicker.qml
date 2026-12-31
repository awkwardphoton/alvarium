import ".."
import "../modules/bar" as Bar
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

Controls.Popup {
    id: root

    property string variant: "modal" // docked, modal, input
    property Item anchorItem: null
    readonly property point anchorPoint: anchorItem && parent ? anchorItem.mapToItem(parent, 0, anchorItem.height + Units.dp(2)) : Qt.point(0, 0)
    property bool range: false
    property date selectedDate: new Date()
    property date endDate: selectedDate
    property date minimumDate: new Date(1900, 0, 1)
    property date maximumDate: new Date(2100, 11, 31)
    property int displayedYear: selectedDate.getFullYear()
    property int displayedMonth: selectedDate.getMonth()
    property int firstDayOfWeek: Qt.locale().firstDayOfWeek % 7
    property bool choosingEnd: false
    property string view: variant === "input" ? "input" : "days"
    property date draftDate: selectedDate
    property date draftEnd: endDate
    readonly property bool validInput: view !== "input" ? (allowed(draftDate) && (!range || (allowed(draftEnd) && serial(draftEnd) >= serial(draftDate)))) : (parseDate(startInput.text) !== null && (!range || (parseDate(endInput.text) !== null && serial(parseDate(endInput.text)) >= serial(parseDate(startInput.text)))))
    property bool outcomeDelivered: false

    signal accepted(date start, date end)
    signal rejected()

    function serial(d) {
        return Date.UTC(d.getFullYear(), d.getMonth(), d.getDate());
    }

    function allowed(d) {
        return serial(d) >= serial(minimumDate) && serial(d) <= serial(maximumDate);
    }

    function iso(d) {
        return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0");
    }

    function parseDate(s) {
        const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(s);
        if (!m)
            return null;

        const d = new Date(+m[1], +m[2] - 1, +m[3]);
        return d.getFullYear() === +m[1] && d.getMonth() === +m[2] - 1 && d.getDate() === +m[3] && allowed(d) ? d : null;
    }

    function choose(d) {
        if (!allowed(d))
            return ;

        if (!range || !choosingEnd) {
            draftDate = d;
            draftEnd = d;
            choosingEnd = range;
        } else {
            if (serial(d) < serial(draftDate)) {
                draftEnd = draftDate;
                draftDate = d;
            } else {
                draftEnd = d;
            }
            choosingEnd = false;
        }
    }

    function focusRangeDate(d) {
        const index = (d.getFullYear() - minimumDate.getFullYear()) * 12 + d.getMonth() - minimumDate.getMonth();
        rangeMonths.positionViewAtIndex(index, ListView.Beginning);
        Qt.callLater(() => {
            const item = rangeMonths.itemAtIndex(index);
            if (item)
                item.focusDate(d);

        });
    }

    function showYears() {
        view = view === "years" ? "days" : "years";
        if (view === "years")
            Qt.callLater(() => {
            const rowHeight = years.implicitHeight / Math.max(1, Math.ceil((maximumDate.getFullYear() - minimumDate.getFullYear() + 1) / 3));
            yearScroll.contentY = Math.max(0, Math.min(yearScroll.contentHeight - yearScroll.height, Math.floor((displayedYear - minimumDate.getFullYear()) / 3) * rowHeight - yearScroll.height / 2));
        });

    }

    function focusDate(d) {
        displayedYear = d.getFullYear();
        displayedMonth = d.getMonth();
        Qt.callLater(() => {
            for (let i = 0; i < 42; i++) {
                const cell = dayCells.itemAt(i);
                if (cell && serial(cell.dateValue) === serial(d)) {
                    cell.forceActiveFocus();
                    break;
                }
            }
        });
    }

    function shiftMonth(delta) {
        const d = new Date(displayedYear, displayedMonth + delta, 1);
        displayedYear = d.getFullYear();
        displayedMonth = d.getMonth();
    }

    function commit() {
        if (!validInput || (range && choosingEnd))
            return ;

        if (view === "input") {
            draftDate = parseDate(startInput.text);
            draftEnd = range ? parseDate(endInput.text) : draftDate;
        }
        selectedDate = draftDate;
        endDate = range ? draftEnd : draftDate;
        outcomeDelivered = true;
        accepted(selectedDate, endDate);
        close();
    }

    onClosed: {
        if (!outcomeDelivered)
            rejected();

    }
    parent: Controls.Overlay.overlay
    x: parent ? (variant === "docked" && anchorItem ? Math.max(0, Math.min(anchorPoint.x, parent.width - width)) : (parent.width - width) / 2) : 0
    y: parent ? (variant === "docked" && anchorItem ? Math.max(0, Math.min(anchorPoint.y, parent.height - height)) : (parent.height - height) / 2) : 0
    width: Math.min(Units.dp(360), parent ? parent.width - Units.dp(32) : Units.dp(360))
    padding: Units.dp(12)
    modal: variant !== "docked"
    focus: true
    closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutside
    onOpened: {
        outcomeDelivered = false;
        draftDate = selectedDate;
        draftEnd = endDate;
        choosingEnd = false;
        displayedYear = selectedDate.getFullYear();
        displayedMonth = selectedDate.getMonth();
        startInput.text = iso(selectedDate);
        endInput.text = iso(endDate);
        if (range && view === "days")
            Qt.callLater(() => {
            return rangeMonths.positionViewAtIndex((draftDate.getFullYear() - minimumDate.getFullYear()) * 12 + draftDate.getMonth() - minimumDate.getMonth(), ListView.Beginning);
        });

    }
    height: Math.min(implicitHeight, parent ? parent.height - Units.dp(32) : implicitHeight)

    background: Rectangle {
        color: Theme.surfaceContainerHigh
        radius: Units.dp(root.variant === "docked" ? 16 : 28)
        Bar.SurfaceElevation {anchors.fill:parent;z:-1;radius:parent.radius;level:ElevationStyle.floatingSurfaceLevel}
    }

    Controls.Overlay.modal: Rectangle {
        color: Qt.rgba(Theme.scrim.r, Theme.scrim.g, Theme.scrim.b, 0.32)
    }

    contentItem: Flickable {
        id: pickerScroll

        implicitHeight: pickerColumn.implicitHeight
        contentWidth: width
        contentHeight: pickerColumn.implicitHeight
        clip: true

        ColumnLayout {
            id: pickerColumn

            width: parent.width
            spacing: Spacing.space100

            TypeText {
                text: root.range ? "Select dates" : "Select date"
                color: Theme.onSurfaceVariant
                typescale: Typography.label.large
                Layout.leftMargin: Units.dp(12)
            }

            RowLayout {
                Layout.fillWidth: true

                TypeText {
                    Layout.fillWidth: true
                    Layout.leftMargin: Units.dp(12)
                    text: root.range ? Qt.formatDate(root.draftDate, "MMM d") + " – " + Qt.formatDate(root.draftEnd, "MMM d") : Qt.formatDate(root.draftDate, "ddd, MMM d")
                    typescale: Typography.headline.small
                    color: Theme.onSurface
                    wrapMode: Text.Wrap
                }

                AppBarIconButton {
                    symbol: root.view === "input" ? "calendar_today" : "edit"
                    accessibleName: "Toggle calendar and date input"
                    onClicked: {
                        root.view = root.view === "input" ? "days" : "input";
                        startInput.text = root.iso(root.draftDate);
                        endInput.text = root.iso(root.draftEnd);
                    }
                }

            }

            Divider {
                Layout.fillWidth: true
            }

            ColumnLayout {
                visible: root.view === "input"
                Layout.fillWidth: true
                spacing: Spacing.space300

                TextField {
                    id: startInput

                    Layout.fillWidth: true
                    label: root.range ? "Start date" : "Date"
                    placeholderText: "YYYY-MM-DD"
                    error: text.length > 0 && root.parseDate(text) === null
                    supportingText: error ? "Enter a valid date in range" : "YYYY-MM-DD"
                }

                TextField {
                    id: endInput

                    visible: root.range
                    Layout.fillWidth: true
                    label: "End date"
                    placeholderText: "YYYY-MM-DD"
                    error: text.length > 0 && (root.parseDate(text) === null || !root.validInput)
                    supportingText: error ? "End date must follow start date" : "YYYY-MM-DD"
                }

            }

            RowLayout {
                visible: root.view !== "input" && !root.range
                Layout.fillWidth: true

                Button {
                    variant: "text"
                    text: Qt.locale().standaloneMonthName(root.displayedMonth, Locale.LongFormat)
                    onClicked: root.view = root.view === "months" ? "days" : "months"
                }

                Button {
                    variant: "text"
                    text: String(root.displayedYear)
                    onClicked: root.showYears()
                }

                Item {
                    Layout.fillWidth: true
                }

                AppBarIconButton {
                    symbol: "chevron_left"
                    accessibleName: "Previous month"
                    onClicked: root.shiftMonth(-1)
                }

                AppBarIconButton {
                    symbol: "chevron_right"
                    accessibleName: "Next month"
                    onClicked: root.shiftMonth(1)
                }

            }

            GridLayout {
                visible: root.view === "days" && !root.range
                Layout.fillWidth: true
                columns: 7
                rowSpacing: 0
                columnSpacing: 0

                Repeater {
                    model: 7

                    TypeText {
                        required property int index

                        Layout.fillWidth: true
                        Layout.preferredHeight: Units.dp(32)
                        text: Qt.locale().standaloneDayName((index + root.firstDayOfWeek) % 7, Locale.NarrowFormat)
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        typescale: Typography.body.large
                        color: Theme.onSurfaceVariant
                    }

                }

                Repeater {
                    id: dayCells

                    model: 42

                    delegate: Controls.AbstractButton {
                        id: day

                        required property int index
                        readonly property date dateValue: new Date(root.displayedYear, root.displayedMonth, 1 - ((new Date(root.displayedYear, root.displayedMonth, 1).getDay() - root.firstDayOfWeek + 7) % 7) + index)
                        readonly property bool selected: root.serial(dateValue) === root.serial(root.draftDate) || (root.range && root.serial(dateValue) === root.serial(root.draftEnd))
                        readonly property bool inRange: root.range && root.serial(dateValue) > root.serial(root.draftDate) && root.serial(dateValue) < root.serial(root.draftEnd)

                        Layout.fillWidth: true
                        Layout.preferredHeight: Units.dp(48)
                        enabled: root.allowed(dateValue)
                        hoverEnabled: true
                        Accessible.name: Qt.formatDate(dateValue, "dddd, MMMM d, yyyy")
                        Accessible.selected: selected
                        onClicked: root.choose(dateValue)
                        Keys.onPressed: (event) => {
                            let delta = event.key === Qt.Key_Right ? 1 : event.key === Qt.Key_Left ? -1 : event.key === Qt.Key_Down ? 7 : event.key === Qt.Key_Up ? -7 : 0;
                            if (delta) {
                                const d = new Date(dateValue.getFullYear(), dateValue.getMonth(), dateValue.getDate() + delta);
                                root.focusDate(d);
                                event.accepted = true;
                            }
                        }

                        background: Rectangle {
                            color: day.inRange ? Theme.secondaryContainer : "transparent"

                            Rectangle {
                                anchors.centerIn: parent
                                width: Units.dp(40)
                                height: width
                                radius: width / 2
                                color: day.selected ? Theme.primary : (day.down || day.visualFocus || day.hovered ? Theme.secondaryContainer : "transparent")
                                border.width: root.serial(day.dateValue) === root.serial(new Date()) ? Units.dp(1) : 0
                                border.color: Theme.primary
                                FocusRing { targetRadius: parent.radius; shown: day.visualFocus }
                            }

                        }

                        contentItem: TypeText {
                            text: day.dateValue.getDate()
                            typescale: Typography.body.large
                            color: day.selected ? Theme.onPrimary : day.dateValue.getMonth() === root.displayedMonth ? Theme.onSurface : Theme.onSurfaceVariant
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            opacity: day.enabled ? 1 : 0.38
                        }

                    }

                }

            }

            ColumnLayout {
                visible: root.range && root.view === "days"
                Layout.fillWidth: true
                spacing: 0

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Repeater {
                        model: 7

                        TypeText {
                            required property int index

                            Layout.fillWidth: true
                            text: Qt.locale().standaloneDayName((index + root.firstDayOfWeek) % 7, Locale.NarrowFormat)
                            typescale: Typography.body.large
                            color: Theme.onSurfaceVariant
                            horizontalAlignment: Text.AlignHCenter
                        }

                    }

                }

                ListView {
                    id: rangeMonths

                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.max(Units.dp(288), Math.min(Units.dp(480), root.parent ? root.parent.height - Units.dp(320) : Units.dp(480)))
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: (root.maximumDate.getFullYear() - root.minimumDate.getFullYear()) * 12 + root.maximumDate.getMonth() - root.minimumDate.getMonth() + 1

                    ScrollBar {
                        flickable: rangeMonths
                        anchors.right: parent.right
                    }

                    delegate: RangeCalendarMonth {
                        required property int index

                        width: rangeMonths.width
                        picker: root
                        year: root.minimumDate.getFullYear() + Math.floor((root.minimumDate.getMonth() + index) / 12)
                        month: (root.minimumDate.getMonth() + index) % 12
                    }

                }

            }

            GridLayout {
                visible: root.view === "months"
                columns: 3
                Layout.fillWidth: true

                Repeater {
                    model: 12

                    Button {
                        required property int index

                        Layout.fillWidth: true
                        text: Qt.locale().standaloneMonthName(index, Locale.ShortFormat)
                        variant: "text"
                        onClicked: {
                            root.displayedMonth = index;
                            root.view = "days";
                        }
                    }

                }

            }

            Flickable {
                id: yearScroll

                visible: root.view === "years"
                Layout.fillWidth: true
                Layout.preferredHeight: Units.dp(288)
                contentWidth: width
                contentHeight: years.implicitHeight
                clip: true

                GridLayout {
                    id: years

                    width: parent.width
                    columns: 3

                    Repeater {
                        model: root.maximumDate.getFullYear() - root.minimumDate.getFullYear() + 1

                        Button {
                            required property int index

                            Layout.fillWidth: true
                            text: String(root.minimumDate.getFullYear() + index)
                            variant: "text"
                            onClicked: {
                                root.displayedYear = Number(text);
                                root.view = "days";
                            }
                        }

                    }

                }

                ScrollBar {
                    flickable: yearScroll
                    anchors.right: parent.right
                }

            }

            RowLayout {
                Layout.fillWidth: true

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
                    enabled: root.validInput && (!root.range || !root.choosingEnd)
                    onClicked: root.commit()
                }

            }

        }

        ScrollBar {
            flickable: pickerScroll
            anchors.right: parent.right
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
