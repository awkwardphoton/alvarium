import QtQuick
import ".."

Item {
    id: root
    property string style: "linear" // linear, circular
    property string behaviour: "determinate" // determinate, indeterminate
    property real thickness: Units.dp(4) // Units.dp(4), Units.dp(8)
    property string shape: "flat" // flat, wavy
    readonly property bool linearDeterminate: style === "linear" && behaviour === "determinate"
    property real from: 0
    property real to: 1
    property real value: 0
    property real stepSize: Math.abs(to - from) / 100
    readonly property real minimumValue: Math.min(from, to)
    readonly property real maximumValue: Math.max(from, to)
    readonly property bool interactiveSeek: enabled && seek && linearDeterminate
    function requestSeek(next) {
        if (interactiveSeek) seekRequested(Math.max(minimumValue, Math.min(maximumValue, next)));
    }
    function adjustSeek(direction, page = false) {
        requestSeek(value + direction * stepSize * (page ? 10 : 1));
    }
    activeFocusOnTab: interactiveSeek || activeFocus
    onInteractiveSeekChanged: if (!interactiveSeek) focus = false
    Keys.onPressed: event => {
        if (!interactiveSeek) { event.accepted = false; return; }
        const direction = to >= from ? 1 : -1;
        switch (event.key) {
        case Qt.Key_Right: adjustSeek(direction); break;
        case Qt.Key_Left: adjustSeek(-direction); break;
        case Qt.Key_Up: adjustSeek(1); break;
        case Qt.Key_Down: adjustSeek(-1); break;
        case Qt.Key_PageUp: adjustSeek(1, true); break;
        case Qt.Key_PageDown: adjustSeek(-1, true); break;
        case Qt.Key_Home: requestSeek(from); break;
        case Qt.Key_End: requestSeek(to); break;
        default: event.accepted = false; return;
        }
        event.accepted = true;
    }
    property bool motionEnabled: true
    property bool animateProgress: true
    property bool progressReady: false
    Component.onCompleted: progressReady = true
    property bool stop: true
    property bool seek: false
    signal seekRequested(real requestedValue)
    readonly property bool seekingDrag: seekInput.pressed && seekInput.dragging
    readonly property real thumbSize: trackHeight + Units.dp(8)
    property real thumbWidth: thumbSize
    property real thumbHeight: thumbSize
    readonly property real thumbCenter: Math.min(width / 2, thumbWidth / 2)
        + displayedPosition * Math.max(0, width - thumbWidth)
    property real gap: Units.dp(4)
    property real wavelength: Units.dp(style === "circular" ? 15 : 40)
    readonly property real circularWaveAmplitude: 1.6 * Units.scale
    property color progressColor: Theme.primary
    property color trackColor: Theme.secondaryContainer
    property color stopColor: Theme.primary
    property color thumbColor: Theme.primary
    property real stopSize: Units.dp(4)
    readonly property real position: to === from ? 0 : Math.max(0, Math.min(1, (value - from) / (to - from)))
    property real displayedPosition: position
    onPositionChanged: updateDisplay()
    onAnimateProgressChanged: if (progressReady) updateDisplay()
    onSeekingDragChanged: if (progressReady && seekingDrag) updateDisplay()
    onSeekChanged: if (progressReady) updateDisplay()
    function updateDisplay() {
        if (!progressReady) return;
        seekMotion.stop();
        standardMotion.stop();
        if (!animateProgress || Motion.reducedMotion || !visible || seekingDrag) {
            displayedPosition = position;
            return;
        }
        const motion = seek ? seekMotion : standardMotion;
        motion.from = displayedPosition;
        motion.to = position;
        motion.start();
    }
    Connections {
        target: Motion
        function onReducedMotionChanged() {
            root.updateDisplay();
            indeterminateCanvas.requestPaint();
            circular.requestPaint();
        }
    }
    SpringAnimation {
        id: seekMotion
        target: root
        property: "displayedPosition"
        spring: Motion.qtSpring(Motion.springFastSpatialStiffness)
        damping: Motion.springFastSpatialDamping
        epsilon: 0.0001
    }
    NumberAnimation {
        id: standardMotion
        target: root
        property: "displayedPosition"
        duration: Motion.durationMedium1
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.easingStandard
    }
    readonly property real trackHeight: thickness
    readonly property real containerHeight: trackHeight + Units.dp(6)
    // Total peak-to-trough height, including the rounded stroke, fits the container.
    readonly property real amplitude: Math.max(0, (containerHeight - trackHeight) / 2)
    readonly property real playedWidth: Math.max(0, seek ? thumbCenter : width * displayedPosition)
    readonly property bool linearIndeterminate: style === "linear" && behaviour === "indeterminate"
    property real beamTravel: 0
    property real beamEntry: 1
    property real circularTravel: 0
    readonly property real beamWidth: width * (0.125 + 0.375 * Math.sin(Math.PI * beamTravel)) * beamEntry
    readonly property real beamStart: width * (0.0625 + beamTravel)
        - width * (0.125 + 0.375 * Math.sin(Math.PI * beamTravel)) / 2
    property real phase: 0
    implicitWidth: style === "circular"
        ? (shape === "wavy"
            ? (trackHeight === Units.dp(8) ? Units.dp(52) : Units.dp(48))
            : (trackHeight === Units.dp(8) ? Units.dp(44) : Units.dp(40))) : 0
    implicitHeight: style === "circular" ? implicitWidth : containerHeight
    Accessible.role: seek && linearDeterminate ? Accessible.Slider : Accessible.ProgressBar
    Accessible.focusable: interactiveSeek
    Accessible.onIncreaseAction: adjustSeek(1)
    Accessible.onDecreaseAction: adjustSeek(-1)
    Accessible.name: "Progress"
    Accessible.description: behaviour === "indeterminate" ? "In progress" : Math.round(position * 100) + "%"

    Rectangle {
        objectName: "focusRing"
        // Item has no visualFocus; show the ring for keyboard focus only.
        visible: root.interactiveSeek && root.activeFocus && [Qt.TabFocusReason, Qt.BacktabFocusReason, Qt.ShortcutFocusReason].includes(root.focusReason)
        x: root.thumbCenter - width / 2
        y: (root.height - height) / 2
        width: root.thumbWidth + Units.dp(8)
        height: root.thumbHeight + Units.dp(8)
        radius: Math.min(width, height) / 2
        color: "transparent"
        border.width: Units.dp(3)
        border.color: Theme.secondary
        z: 3
    }

    MouseArea {
        id: seekInput
        objectName: "seekInput"
        z: 2
        anchors.centerIn: parent
        width: parent.width
        height: Math.max(parent.height, root.thumbHeight, Units.dp(32))
        enabled: root.enabled && root.seek && root.linearDeterminate
        preventStealing: true
        property bool dragging: false
        property real pressX: 0
        property real grabOffset: 0
        function request(x) {
            const span = Math.max(0, root.width - root.thumbWidth);
            const position = span > 0 ? Math.max(0, Math.min(1, (x - grabOffset - root.thumbWidth / 2) / span)) : 0;
            root.seekRequested(root.from + position * (root.to - root.from));
        }
        onPressed: mouse => {
            root.forceActiveFocus(Qt.MouseFocusReason);
            pressX = mouse.x;
            dragging = Math.abs(mouse.x - root.thumbCenter) <= root.thumbWidth / 2;
            grabOffset = dragging ? mouse.x - root.thumbCenter : 0;
            request(mouse.x);
        }
        onPositionChanged: mouse => {
            if (!pressed || mouse.x === pressX) return;
            dragging = true;
            request(mouse.x);
        }
        onReleased: dragging = false
        onCanceled: dragging = false
    }

    Rectangle {
        objectName: "inactiveTrack"
        visible: root.linearDeterminate
        anchors.verticalCenter: parent.verticalCenter
        x: root.displayedPosition > 0 ? Math.min(root.width, root.playedWidth + (root.seek ? root.thumbWidth / 2 : 0) + root.gap) : 0
        width: Math.max(0, root.width - x)
        height: root.trackHeight
        radius: height / 2
        color: root.trackColor
    }
    Rectangle {
        objectName: "activeTrack"
        anchors.verticalCenter: parent.verticalCenter
        width: root.playedWidth
        height: root.trackHeight
        radius: height / 2
        color: root.progressColor
        visible: root.linearDeterminate && root.shape === "flat" && width > 0
    }
    Canvas {
        id: wave
        objectName: "wave"
        anchors.verticalCenter: parent.verticalCenter
        width: root.width
        height: root.containerHeight
        visible: root.linearDeterminate && root.shape === "wavy"
        Connections {
            target: root
            function onPhaseChanged() { wave.requestPaint(); }
            function onPlayedWidthChanged() { wave.requestPaint(); }
            function onProgressColorChanged() { wave.requestPaint(); }
            function onTrackHeightChanged() { wave.requestPaint(); }
            function onAmplitudeChanged() { wave.requestPaint(); }
            function onSeekChanged() { wave.requestPaint(); }
            function onWavelengthChanged() { wave.requestPaint(); }
        }
        onVisibleChanged: if (visible) requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            if (root.playedWidth <= 0) return;
            ctx.fillStyle = root.progressColor;
            ctx.strokeStyle = root.progressColor;
            ctx.lineWidth = root.trackHeight;
            ctx.lineCap = "round";
            if (root.playedWidth < root.trackHeight) {
                ctx.beginPath();
                ctx.arc(root.playedWidth / 2, height / 2, root.playedWidth / 2, 0, Math.PI * 2);
                ctx.fill();
                return;
            }
            const start = root.trackHeight / 2;
            const end = root.seek ? root.playedWidth : root.playedWidth - root.trackHeight / 2;
            const wavelength = Math.max(1, root.wavelength);
            function waveY(x) {
                const taper = root.seek ? Math.min(1, Math.max(0, (end - x) / root.thumbSize)) : 1;
                return height / 2 + Math.sin(x / wavelength * Math.PI * 2 - root.phase) * root.amplitude * taper;
            }
            ctx.beginPath();
            for (let x = start; x < end; x += 0.5) {
                const y = waveY(x);
                if (x === start) ctx.moveTo(x, y);
                else ctx.lineTo(x, y);
            }
            if (end <= start) ctx.moveTo(start, height / 2);
            ctx.lineTo(end, waveY(end));
            ctx.stroke();
        }
    }
    Canvas {
        id: indeterminateCanvas
        objectName: "indeterminateLinear"
        anchors.fill: parent
        visible: root.linearIndeterminate
        Connections {
            target: root
            function onBeamTravelChanged() { indeterminateCanvas.requestPaint(); }
            function onBeamEntryChanged() { indeterminateCanvas.requestPaint(); }
            function onPhaseChanged() { indeterminateCanvas.requestPaint(); }
            function onProgressColorChanged() { indeterminateCanvas.requestPaint(); }
            function onTrackColorChanged() { indeterminateCanvas.requestPaint(); }
            function onTrackHeightChanged() { indeterminateCanvas.requestPaint(); }
            function onShapeChanged() { indeterminateCanvas.requestPaint(); }
            function onGapChanged() { indeterminateCanvas.requestPaint(); }
            function onWavelengthChanged() { indeterminateCanvas.requestPaint(); }
        }
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onVisibleChanged: if (visible) requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            ctx.lineWidth = root.trackHeight;
            ctx.lineCap = "round";
            function segment(travel) {
                const length = width * (0.125 + 0.375 * Math.sin(Math.PI * travel));
                const x = width * (0.0625 + travel) - length / 2;
                return {start: Math.max(0, x), end: Math.min(width, x + length * root.beamEntry)};
            }
            const segments = Motion.reducedMotion ? [{start: width * 0.25, end: width * 0.75}] : [segment(root.beamTravel)];
            segments.sort((a, b) => a.start - b.start);
            // Merge overlapping indicators so no inactive track shows through them.
            const merged = [];
            for (const s of segments) {
                if (s.end <= s.start) continue;
                const previous = merged[merged.length - 1];
                if (previous && s.start <= previous.end) previous.end = Math.max(previous.end, s.end);
                else merged.push({start: s.start, end: s.end});
            }
            function draw(begin, end, wavy) {
                const stroke = Math.min(root.trackHeight, end - begin);
                if (stroke <= 0) return;
                ctx.lineWidth = stroke;
                const start = begin + stroke / 2;
                const finish = end - stroke / 2;
                if (finish <= start) {
                    const y = height / 2 + (wavy ? Math.sin(start / Math.max(1, root.wavelength) * Math.PI * 2 - root.phase) * root.amplitude : 0);
                    ctx.fillStyle = ctx.strokeStyle;
                    ctx.beginPath();
                    ctx.arc(start, y, stroke / 2, 0, Math.PI * 2);
                    ctx.fill();
                    return;
                }
                const count = Math.max(1, Math.ceil((finish - start) / 0.5));
                ctx.beginPath();
                for (let i = 0; i <= count; ++i) {
                    const x = start + (finish - start) * i / count;
                    const y = height / 2 + (wavy ? Math.sin(x / Math.max(1, root.wavelength) * Math.PI * 2 - root.phase) * root.amplitude : 0);
                    if (i === 0) ctx.moveTo(x, y);
                    else ctx.lineTo(x, y);
                }
                ctx.stroke();
            }
            ctx.strokeStyle = root.trackColor;
            let cursor = 0;
            for (const s of merged) {
                // Close the gap continuously as the last visible part exits.
                const edgeGap = root.gap * Math.min(1, (s.end - s.start) / root.trackHeight);
                draw(cursor, Math.max(cursor, s.start - edgeGap), false);
                cursor = Math.min(width, s.end + edgeGap);
            }
            draw(cursor, width, false);
            ctx.strokeStyle = root.progressColor;
            for (const s of merged) draw(s.start, s.end, root.shape === "wavy");
        }
    }
    SequentialAnimation on beamTravel {
        loops: Animation.Infinite
        running: root.linearIndeterminate && root.visible
        paused: running && (!root.motionEnabled || Motion.reducedMotion)
        PropertyAction { target: root; property: "beamTravel"; value: 0 }
        PropertyAction { target: root; property: "beamEntry"; value: 0 }
        NumberAnimation {
            target: root
            property: "beamEntry"
            from: 0
            to: 1
            duration: Motion.durationMedium1
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingStandard
        }
        NumberAnimation {
            from: 0
            to: 1
            duration: 2 * Motion.durationExtraLong4
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingLegacyInOut
        }
        PauseAnimation {
            duration: Motion.durationExtraLong4
        }
    }
    NumberAnimation on circularTravel {
        from: 0
        to: 1
        duration: 2 * Motion.durationExtraLong4
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.easingLinear
        loops: Animation.Infinite
        running: root.style === "circular" && root.behaviour === "indeterminate" && root.visible
        paused: running && (!root.motionEnabled || Motion.reducedMotion)
    }
    Canvas {
        id: circular
        objectName: "circularIndicator"
        anchors.fill: parent
        visible: root.style === "circular"
        Connections {
            target: root
            function onDisplayedPositionChanged() { circular.requestPaint(); }
            function onCircularTravelChanged() { circular.requestPaint(); }
            function onBehaviourChanged() { circular.requestPaint(); }
            function onTrackHeightChanged() { circular.requestPaint(); }
            function onProgressColorChanged() { circular.requestPaint(); }
            function onTrackColorChanged() { circular.requestPaint(); }
            function onGapChanged() { circular.requestPaint(); }
            function onShapeChanged() { circular.requestPaint(); }
            function onPhaseChanged() { circular.requestPaint(); }
            function onWavelengthChanged() { circular.requestPaint(); }
        }
        onVisibleChanged: if (visible) requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            const waveAmplitude = root.shape === "wavy" ? root.circularWaveAmplitude : 0;
            const radius = (Math.min(width, height) - root.trackHeight) / 2 - waveAmplitude;
            if (radius <= 0) return;
            // Add the rounded caps' width so the visible opening is 4dp.
            const opening = 2 * Math.asin(Math.min(1, (root.gap + root.trackHeight) / (2 * radius)));
            const start = -Math.PI / 2;
            const sweep = Math.PI * 2 - opening;
            if (sweep <= 0) return;
            ctx.lineWidth = root.trackHeight;
            ctx.lineCap = "round";
            function drawArc(begin, end, wavy) {
                if (end <= begin) return;
                ctx.beginPath();
                if (!wavy || waveAmplitude === 0) {
                    ctx.arc(width / 2, height / 2, radius, begin, end);
                } else {
                    const length = (end - begin) * radius;
                    const wavelength = Math.max(1, root.wavelength);
                    const count = Math.max(1, Math.ceil((end - begin) * radius / 0.5));
                    for (let i = 0; i <= count; ++i) {
                        const angle = begin + (end - begin) * i / count;
                        const distance = (angle - begin) * radius;
                        // Keep the opening's endpoints fixed while the wave moves.
                        const taper = Math.min(1, distance / waveAmplitude, (length - distance) / waveAmplitude);
                        const r = radius + waveAmplitude * Math.sin(distance / wavelength * Math.PI * 2 - root.phase) * taper;
                        const x = width / 2 + Math.cos(angle) * r;
                        const y = height / 2 + Math.sin(angle) * r;
                        if (i === 0) ctx.moveTo(x, y);
                        else ctx.lineTo(x, y);
                    }
                }
                ctx.stroke();
            }
            if (root.behaviour === "indeterminate") {
                // Cosine growth joins smoothly at the loop boundary.
                const fraction = Motion.reducedMotion ? 0.25 : 0.3125 - 0.1875 * Math.cos(Math.PI * 2 * root.circularTravel);
                const begin = start + (Motion.reducedMotion ? 0 : Math.PI * 2 * root.circularTravel);
                const end = begin + Math.PI * 2 * fraction;
                ctx.strokeStyle = root.trackColor;
                drawArc(end + opening, begin + Math.PI * 2 - opening, false);
                ctx.strokeStyle = root.progressColor;
                drawArc(begin, end, true);
            } else {
                const activeEnd = start + sweep * root.displayedPosition;
                const inactiveStart = root.displayedPosition > 0 ? activeEnd + opening : start;
                ctx.strokeStyle = root.trackColor;
                drawArc(inactiveStart, start + sweep, false);
                if (root.displayedPosition > 0) {
                    ctx.strokeStyle = root.progressColor;
                    drawArc(start, activeEnd, true);
                }
            }
        }
    }
    NumberAnimation on phase {
        from: 0
        to: Math.PI * 2
        duration: 4 * (root.behaviour === "determinate"
            ? Motion.durationExtraLong4 : Motion.durationExtraLong2)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.easingLinear
        loops: Animation.Infinite
        running: root.shape === "wavy" && root.motionEnabled && root.visible && !Motion.reducedMotion
    }
    Rectangle {
        objectName: "stopIndicator"
        anchors.verticalCenter: parent.verticalCenter
        x: Math.max(0, root.width - Units.dp(2) - width)
        width: root.stopSize
        height: width
        radius: width / 2
        color: root.stopColor
        visible: root.linearDeterminate && root.stop && root.width >= width + Units.dp(2)
    }
    Rectangle {
        objectName: "seekThumb"
        visible: root.linearDeterminate && root.seek
        anchors.verticalCenter: parent.verticalCenter
        x: root.thumbCenter - width / 2
        width: root.thumbWidth
        height: root.thumbHeight
        radius: Math.min(width, height) / 2
        color: root.thumbColor
    }
}
