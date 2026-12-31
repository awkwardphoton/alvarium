pragma ComponentBehavior: Bound
import QtQuick
import "../DesignTokens.js" as Shared
import QtQuick.Controls as Controls
import ".."

Slider {
    enum Size { ExtraSmall, Small, Medium, Large, ExtraLarge }
    id: root
    property int size: SliderControl.Medium
    property string variant: "standard"
    property real valueLabelRotation: -rotation
    property bool showLabel: false
    property int keyboardHandle: 0
    property bool keyboardMotion: false
    property bool animateExternalChanges: false
    onValueChanged: {
        if (animateExternalChanges && enabled && variant !== "range" && !pressed && !steppedInput.pressed)
            animateKeyboardHandle(1);
    }
    property bool keyboardKeyHeld: false
    function keyboardPressed(event, index) {
        if ([Qt.Key_Left, Qt.Key_Right, Qt.Key_Up, Qt.Key_Down, Qt.Key_Home, Qt.Key_End, Qt.Key_PageUp, Qt.Key_PageDown].includes(event.key)) {
            keyboardKeyHeld = true;
            animateKeyboardHandle(index);
        }
        event.accepted = false;
    }
    Keys.onPressed: event => root.keyboardPressed(event, 1)
    Keys.onReleased: event => { if (!event.isAutoRepeat) root.keyboardKeyHeld = false; event.accepted = false; }
    function animateKeyboardHandle(index) {
        keyboardMotion = true;
        keyboardHandle = index;
        keyboardRelease.restart();
    }
    Timer {
        id: keyboardRelease
        interval: Motion.durationShort3
        onTriggered: root.keyboardHandle = 0
    }
    onPressedChanged: if (pressed && !keyboardKeyHeld) { keyboardMotion = false; keyboardHandle = 0; }
    // Track opacity is applied per segment, rather than dimming the whole control.
    opacity: 1
    property var steps: []
    readonly property bool hasSteps: steps.length > 0
    from: hasSteps ? steps[0] : variant === "centered" ? -1 : 0
    to: hasSteps ? steps[steps.length - 1] : 1
    value: hasSteps ? steps[0] : 0
    property alias first: rangeControl.first
    property alias second: rangeControl.second
    readonly property real zeroPosition: to === from ? 0.5 : Math.max(0, Math.min(1, (0 - from) / (to - from)))
    readonly property real zeroX: handleCenter(mirrored ? 1 - zeroPosition : zeroPosition)
    property bool showStopper: false // Compatibility: true selects the end stopper.
    property string stopper: showStopper ? "end" : "none"
    readonly property real startInset: Units.dp(hasSteps || stopper === "start" || stopper === "both" ? 6 : 2)
    readonly property real endInset: Units.dp(hasSteps || stopper === "end" || stopper === "both" ? 6 : 2)
    function handleCenter(visualPosition) {
        const leftInset = mirrored ? endInset : startInset;
        const rightInset = mirrored ? startInset : endInset;
        return Math.min(availableWidth / 2, leftInset)
            + visualPosition * Math.max(0, availableWidth - leftInset - rightInset);
    }
    function stepIndex(candidate) {
        let nearest = 0;
        for (let i = 1; i < steps.length; ++i)
            if (Math.abs(steps[i] - candidate) < Math.abs(steps[nearest] - candidate)) nearest = i;
        return nearest;
    }
    function valuePosition(candidate, fallback) {
        if (!hasSteps) return fallback;
        const position = steps.length > 1 ? stepIndex(candidate) / (steps.length - 1) : 0.5;
        return mirrored ? 1 - position : position;
    }
    property real stopperSnapDistance: Units.dp(6)
    function snappedValue(candidate) {
        if (hasSteps) return steps[stepIndex(candidate)];
        if (from === to) return candidate;
        const position = (candidate - from) / (to - from);
        const threshold = Math.min(0.5, stopperSnapDistance / Math.max(1, availableWidth - startInset - endInset));
        if ((stopper === "start" || stopper === "both") && position <= threshold) return from;
        if ((stopper === "end" || stopper === "both") && position >= 1 - threshold) return to;
        return candidate;
    }
    Connections {
        target: root
        function onMoved() {
            if (root.variant !== "range") {
                if (!root.pressed && !steppedInput.pressed) root.animateKeyboardHandle(1);
                root.value = root.snappedValue(root.value);
            }
        }
    }
    Connections {
        target: rangeControl.first
        function onMoved() {
            if (!rangeControl.first.pressed) root.animateKeyboardHandle(2);
            rangeControl.first.value = root.snappedValue(rangeControl.first.value);
        }
    }
    Connections {
        target: rangeControl.second
        function onMoved() {
            if (!rangeControl.second.pressed) root.animateKeyboardHandle(3);
            rangeControl.second.value = root.snappedValue(rangeControl.second.value);
        }
    }
    property string insetIcon: ""
    property real insetIconSize: Units.dp(size === 4 ? 32 : 24)
    property real insetIconPadding: Units.dp(8)
    property bool insetIconOnActiveTrack: true
    property bool insetIconSticky: true
    property real insetIconSwitchDistance: insetIconSize + 2 * insetIconPadding
    readonly property bool insetIconUsesActiveTrack: insetIconSticky
        ? inactiveTrack.width < Math.max(insetIconSwitchDistance, insetIconSize + 2 * insetIconPadding)
        : insetIconOnActiveTrack
    property color insetIconColor: insetIconUsesActiveTrack ? Theme.onPrimary : Theme.onSecondaryContainer
    property real insetIconRotation: -rotation

    implicitHeight: handleHeight
    leftPadding: 0
    rightPadding: 0
    topPadding: 0
    bottomPadding: 0

    readonly property real trackHeight: Units.dp(Shared.tokens.components.slider.trackHeight[size] ?? 40)
    readonly property real handleHeight: Units.dp(Shared.tokens.components.slider.handleHeight[size] ?? 52)
    readonly property real trackRadius: Units.dp(Shared.tokens.components.slider.trackRadius[size] ?? 12)
    readonly property real handleTrackRadius: Units.md.sys.shape.corner.extraSmall
    readonly property real handleGap: Units.dp(6)
    readonly property real centerGap: Units.dp(6)

    background: Item {
        id: trackSurface
        x: root.leftPadding
        y: root.topPadding + (root.availableHeight - height) / 2
        width: root.availableWidth
        height: root.trackHeight
        readonly property real handleStart: root.handle.x - root.leftPadding
        readonly property real handleEnd: handleStart + root.handle.width
        readonly property real lowerStart: Math.min(rangeControl.first.handle.x, rangeControl.second.handle.x)
        readonly property real upperEnd: Math.max(rangeControl.first.handle.x + rangeControl.first.handle.width, rangeControl.second.handle.x + rangeControl.second.handle.width)
        readonly property real activeStart: root.variant === "range" ? lowerStart + rangeControl.first.handle.width + root.handleGap
            : root.variant === "centered" ? handleStart + root.handle.width / 2 < root.zeroX ? Math.min(root.zeroX - root.centerGap / 2, handleEnd + root.handleGap) : root.zeroX + root.centerGap / 2
            : root.mirrored ? handleEnd + root.handleGap : 0
        readonly property real activeEnd: root.variant === "range" ? upperEnd - rangeControl.second.handle.width - root.handleGap
            : root.variant === "centered" ? handleStart + root.handle.width / 2 > root.zeroX ? Math.max(root.zeroX + root.centerGap / 2, handleStart - root.handleGap) : root.zeroX - root.centerGap / 2
            : root.mirrored ? width : handleStart - root.handleGap

        Rectangle {
            id: activeTrack
            objectName: "beforeTrack"
            x: parent.activeStart
            width: Math.max(0, parent.activeEnd - x)
            height: parent.height
            radius: root.trackRadius
            topLeftRadius: root.variant === "range" || (root.variant === "standard" && root.mirrored)
                || (root.variant === "centered" && trackSurface.handleStart + root.handle.width / 2 < root.zeroX)
                ? root.handleTrackRadius : root.trackRadius
            bottomLeftRadius: topLeftRadius
            topRightRadius: root.variant === "range" || (root.variant === "standard" && !root.mirrored)
                || (root.variant === "centered" && trackSurface.handleStart + root.handle.width / 2 > root.zeroX)
                ? root.handleTrackRadius : root.trackRadius
            bottomRightRadius: topRightRadius
            color: root.enabled ? Theme.primary : Theme.onSurface
            opacity: root.enabled ? 1 : 0.38

        }
        Rectangle {
            id: inactiveTrack
            objectName: "afterTrack"
            x: root.variant === "range" ? parent.upperEnd + root.handleGap
                : root.variant === "centered" ? Math.max(root.zeroX + root.centerGap / 2, parent.handleEnd + root.handleGap)
                : root.mirrored ? 0 : parent.handleEnd + root.handleGap
            width: root.variant === "standard" && root.mirrored
                ? Math.max(0, parent.handleStart - root.handleGap) : Math.max(0, parent.width - x)
            height: parent.height
            radius: root.trackRadius
            topLeftRadius: root.variant !== "standard" || !root.mirrored
                ? (root.variant !== "centered" || trackSurface.handleEnd + root.handleGap >= root.zeroX + root.centerGap / 2
                    ? root.handleTrackRadius : root.trackRadius) : root.trackRadius
            bottomLeftRadius: topLeftRadius
            topRightRadius: root.variant === "standard" && root.mirrored ? root.handleTrackRadius : root.trackRadius
            bottomRightRadius: topRightRadius
            color: root.enabled ? Theme.secondaryContainer : Theme.onSurface
            opacity: root.enabled ? 1 : 0.12

        }
        Rectangle {
            id: leadingInactiveTrack
            objectName: "leadingInactiveTrack"
            visible: root.variant !== "standard"
            x: 0
            width: Math.max(0, root.variant === "range" ? parent.lowerStart - root.handleGap
                : Math.min(root.zeroX - root.centerGap / 2, parent.handleStart - root.handleGap))
            height: parent.height
            radius: root.trackRadius
            topRightRadius: root.variant === "range" || trackSurface.handleStart - root.handleGap <= root.zeroX - root.centerGap / 2
                ? root.handleTrackRadius : root.trackRadius
            bottomRightRadius: topRightRadius
            color: root.enabled ? Theme.secondaryContainer : Theme.onSurface
            opacity: root.enabled ? 1 : 0.12
        }
        function containsMarker(track, markerX) {
            return track.visible && track.width > 0 && markerX >= track.x
                && markerX + Units.dp(4) <= track.x + track.width;
        }
        Rectangle {
            objectName: "startStopperIndicator"
            width: Units.dp(4)
            height: width
            radius: width / 2
            x: root.mirrored ? parent.width - width - Units.dp(4) : Units.dp(4)
            y: (trackSurface.height - height) / 2
            color: parent.containsMarker(activeTrack, x) ? inactiveTrack.color : activeTrack.color
            opacity: parent.containsMarker(activeTrack, x) ? inactiveTrack.opacity : activeTrack.opacity
            visible: !root.hasSteps && (root.stopper === "start" || root.stopper === "both")
                && (parent.containsMarker(activeTrack, x) || parent.containsMarker(inactiveTrack, x) || parent.containsMarker(leadingInactiveTrack, x))
            Accessible.ignored: true
        }
        Rectangle {
            objectName: "stopperIndicator"
            width: Units.dp(4)
            height: width
            radius: width / 2
            x: root.mirrored ? Units.dp(4) : parent.width - width - Units.dp(4)
            y: (trackSurface.height - height) / 2
            color: parent.containsMarker(activeTrack, x) ? inactiveTrack.color : activeTrack.color
            opacity: parent.containsMarker(activeTrack, x) ? inactiveTrack.opacity : activeTrack.opacity
            visible: !root.hasSteps && (root.stopper === "end" || root.stopper === "both")
                && (parent.containsMarker(activeTrack, x) || parent.containsMarker(inactiveTrack, x) || parent.containsMarker(leadingInactiveTrack, x))
            Accessible.ignored: true
        }
        Repeater {
            model: root.steps
            delegate: Rectangle {
                required property int index
                width: Units.dp(4)
                height: width
                radius: width / 2
                readonly property real position: root.steps.length > 1 ? index / (root.steps.length - 1) : 0.5
                x: root.handleCenter(root.mirrored ? 1 - position : position) - width / 2
                y: (trackSurface.height - height) / 2
                color: trackSurface.containsMarker(activeTrack, x) ? inactiveTrack.color : activeTrack.color
                opacity: trackSurface.containsMarker(activeTrack, x) ? inactiveTrack.opacity : activeTrack.opacity
                visible: trackSurface.containsMarker(activeTrack, x) || trackSurface.containsMarker(inactiveTrack, x) || trackSurface.containsMarker(leadingInactiveTrack, x)
                Accessible.ignored: true
                objectName: "stepStopper" + index
            }
        }
        MaterialIcon {
            objectName: "insetIcon"
            readonly property var track: root.insetIconUsesActiveTrack ? activeTrack : inactiveTrack
            x: track.x + ((root.insetIconSticky ? !root.mirrored : root.insetIconUsesActiveTrack !== root.mirrored)
                ? track.width - width - root.insetIconPadding : root.insetIconPadding)
            y: (trackSurface.height - height) / 2
            width: root.insetIconSize
            height: root.insetIconSize
            icon: root.insetIcon
            iconSize: root.insetIconSize
            renderType: Text.QtRendering
            color: root.insetIconColor
            rotation: root.insetIconRotation
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            visible: root.size >= SliderControl.Medium && root.insetIcon.length > 0 && MaterialSymbols.ready && track.width >= root.insetIconSize + 2 * root.insetIconPadding
            Accessible.ignored: true
        }
    }
    handle: Rectangle {
        visible: root.variant !== "range"
        property real animatedCenter: root.handleCenter(root.valuePosition(root.value, root.visualPosition))
        Behavior on animatedCenter {
            enabled: !Motion.reducedMotion && ((root.keyboardMotion || root.animateExternalChanges) && (root.keyboardKeyHeld || (!root.pressed && !steppedInput.pressed)))
            SpringAnimation { damping: Motion.springDefaultSpatialDamping; spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness) }
        }
        x: root.leftPadding + animatedCenter - width / 2
        y: root.topPadding + (root.availableHeight - height) / 2
        width: Units.dp(root.pressed || steppedInput.pressed || root.keyboardHandle === 1 ? 2 : 4)
        // Qt spring units differ from the Material stiffness and damping scale.
        Behavior on width {
            enabled: !Motion.reducedMotion
            SpringAnimation {
                damping: Motion.springFastSpatialDamping
                spring: Motion.qtSpring(Motion.springFastSpatialStiffness)
            }
        }
        height: root.handleHeight
        radius: width / 2
        color: root.enabled ? Theme.primary : Theme.onSurface
        opacity: root.enabled ? 1 : 0.38
        FocusRing { targetRadius: parent.radius; shown: root.visualFocus || steppedInput.visualFocus }
        SliderValueLabel {
            rotation:root.valueLabelRotation
            transformOrigin:Item.Center
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.top
            anchors.bottomMargin: Units.dp(4)
            shown: root.showLabel && (root.pressed || steppedInput.pressed || root.keyboardHandle === 1)
            z: 10
            value: root.value
        }
        Rectangle {
            anchors.fill: parent
            anchors.margins: -Units.dp(3)
            visible: root.visualFocus
            radius: width / 2
            color: "transparent"
            border.width: Units.dp(1)
            border.color: Theme.primary
        }
    }
    Controls.Slider {
        id: steppedInput
        onPressedChanged: if (pressed && !root.keyboardKeyHeld) { root.keyboardMotion = false; root.keyboardHandle = 0; }
        Keys.onPressed: event => root.keyboardPressed(event, 1)
        Keys.onReleased: event => { if (!event.isAutoRepeat) root.keyboardKeyHeld = false; event.accepted = false; }
        anchors.fill: parent
        visible: root.hasSteps && root.variant !== "range"
        enabled: visible && root.steps.length > 1
        from: 0
        to: Math.max(1, root.steps.length - 1)
        value: root.hasSteps ? root.stepIndex(root.value) : 0
        stepSize: 1
        snapMode: Controls.Slider.SnapAlways
        padding: 0
        topPadding: root.topPadding
        background: Item {}
        handle: Item { implicitWidth: Units.dp(4); implicitHeight: root.handleHeight }
        Accessible.name: root.Accessible.name
        onMoved: {
            root.value = root.steps[Math.round(value)];
            root.moved();
        }
    }
    Controls.RangeSlider {
        id: rangeControl
        objectName: "rangeControl"
        Keys.onPressed: event => root.keyboardPressed(event, rangeControl.second.handle.activeFocus ? 3 : 2)
        Keys.onReleased: event => { if (!event.isAutoRepeat) root.keyboardKeyHeld = false; event.accepted = false; }
        anchors.fill: parent
        visible: root.variant === "range"
        enabled: visible
        from: root.from
        to: root.to
        stepSize: root.stepSize
        snapMode: root.snapMode
        first.value: root.from + (root.to - root.from) * 0.25
        second.value: root.from + (root.to - root.from) * 0.75
        padding: 0
        topPadding: root.topPadding
        background: Item {}
        first.handle: Rectangle {
            property real animatedCenter: root.handleCenter(root.valuePosition(rangeControl.first.value, rangeControl.first.visualPosition))
            Behavior on animatedCenter {
                enabled: !Motion.reducedMotion && (root.keyboardMotion && (root.keyboardKeyHeld || (!rangeControl.first.pressed && !rangeControl.second.pressed)))
                SpringAnimation { damping: Motion.springDefaultSpatialDamping; spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness) }
            }
            x: animatedCenter - width / 2
            y: rangeControl.topPadding + (rangeControl.availableHeight - height) / 2
            width: Units.dp(rangeControl.first.pressed || root.keyboardHandle === 2 ? 2 : 4)
            height: root.handleHeight
            radius: width / 2
            color: root.enabled ? Theme.primary : Theme.onSurface
            opacity: root.enabled ? 1 : 0.38
            SliderValueLabel {
            rotation:root.valueLabelRotation
            transformOrigin:Item.Center
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.top
                anchors.bottomMargin: Units.dp(4)
                shown: root.showLabel && (rangeControl.first.pressed || root.keyboardHandle === 2)
                z: 10
                value: rangeControl.first.value
            }
            Behavior on width {
                enabled: !Motion.reducedMotion; SpringAnimation { damping: Motion.springFastSpatialDamping; spring: Motion.qtSpring(Motion.springFastSpatialStiffness) } }
            FocusRing { targetRadius: parent.radius; shown: parent.activeFocus && rangeControl.visualFocus }
        }
        second.handle: Rectangle {
            property real animatedCenter: root.handleCenter(root.valuePosition(rangeControl.second.value, rangeControl.second.visualPosition))
            Behavior on animatedCenter {
                enabled: !Motion.reducedMotion && (root.keyboardMotion && (root.keyboardKeyHeld || (!rangeControl.first.pressed && !rangeControl.second.pressed)))
                SpringAnimation { damping: Motion.springDefaultSpatialDamping; spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness) }
            }
            x: animatedCenter - width / 2
            y: rangeControl.topPadding + (rangeControl.availableHeight - height) / 2
            width: Units.dp(rangeControl.second.pressed || root.keyboardHandle === 3 ? 2 : 4)
            height: root.handleHeight
            radius: width / 2
            color: root.enabled ? Theme.primary : Theme.onSurface
            opacity: root.enabled ? 1 : 0.38
            SliderValueLabel {
            rotation:root.valueLabelRotation
            transformOrigin:Item.Center
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.top
                anchors.bottomMargin: Units.dp(4)
                shown: root.showLabel && (rangeControl.second.pressed || root.keyboardHandle === 3)
                z: 10
                value: rangeControl.second.value
            }
            Behavior on width {
                enabled: !Motion.reducedMotion; SpringAnimation { damping: Motion.springFastSpatialDamping; spring: Motion.qtSpring(Motion.springFastSpatialStiffness) } }
            FocusRing { targetRadius: parent.radius; shown: parent.activeFocus && rangeControl.visualFocus }
        }
    }

}
