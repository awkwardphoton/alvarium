pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// One monitor in Settings > Display: resolution, refresh rate, scale and
// rotation. Every change is asked of the parent with changeRequested, which
// applies it and asks the person to keep it.
UI.SettingsSection {
    id: root
    required property var monitor
    property bool busy: false
    signal changeRequested(var settings)
    objectName: "displayMonitorCard"

    // Scales Hyprland takes without adjusting: whole logical pixels.
    readonly property var scaleSteps: [1, 1.25, 1.5, 1.6, 2, 2.5, 3, 4]
    function validScales(width, height) {
        const whole = value => Math.abs(value - Math.round(value)) < 1e-6;
        return scaleSteps.filter(scale => whole(width / scale) && whole(height / scale));
    }
    function recommendedScale(width, height) {
        const choices = validScales(width, height);
        const physical = monitor.physicalWidth || 0;
        // A TV is read from across the room: make it look like 1080p.
        let target = physical >= 800 ? width / 1920 : physical > 0 ? (width / (physical / 25.4)) / 110 : 1;
        target = Math.max(1, target);
        return choices.reduce((best, scale) => Math.abs(scale - target) < Math.abs(best - target) ? scale : best, choices[0] ?? 1);
    }
    function percent(scale) { return Math.round(scale * 100) + "%"; }
    function nearest(list, value) {
        return list.reduce((best, item) => Math.abs(item - value) < Math.abs(best - value) ? item : best, list[0]);
    }

    readonly property var resolutions: {
        const seen = {}, result = [];
        for (const mode of monitor.modes) {
            const key = mode.width + "x" + mode.height;
            if (seen[key]) continue;
            seen[key] = true;
            result.push({width: mode.width, height: mode.height, preferred: mode.preferred});
        }
        // Any mode the monitor calls its own goes first.
        return result.sort((a, b) => (b.preferred - a.preferred) || (b.width * b.height - a.width * a.height));
    }
    readonly property int resolutionIndex: Math.max(0, resolutions.findIndex(item => item.width === currentWidth && item.height === currentHeight))
    // Rotated monitors report rotated sizes; modes are always landscape.
    readonly property bool sideways: monitor.transform % 2 === 1
    readonly property int currentWidth: sideways ? monitor.height : monitor.width
    readonly property int currentHeight: sideways ? monitor.width : monitor.height
    readonly property var rates: monitor.modes.filter(mode => mode.width === currentWidth && mode.height === currentHeight)
                                              .map(mode => mode.refresh).sort((a, b) => b - a)
    readonly property var scales: validScales(currentWidth, currentHeight)
    readonly property real recommended: recommendedScale(currentWidth, currentHeight)
    readonly property bool atNative: currentWidth === monitor.nativeWidth && currentHeight === monitor.nativeHeight
    readonly property string looksLike: Math.round(monitor.width / monitor.scale) + " × " + Math.round(monitor.height / monitor.scale)

    function request(changes) {
        changeRequested(Object.assign({
            name: monitor.name,
            mode: currentWidth + "x" + currentHeight + "@" + monitor.refresh.toFixed(2),
            scale: monitor.scale,
            transform: monitor.transform
        }, changes));
    }
    function chooseResolution(index) {
        const choice = resolutions[index];
        if (!choice || (choice.width === currentWidth && choice.height === currentHeight)) return;
        const choiceRates = monitor.modes.filter(mode => mode.width === choice.width && mode.height === choice.height).map(mode => mode.refresh);
        const refresh = nearest(choiceRates, monitor.refresh);
        // Keep things the same size on screen: 1080p at 100% becomes 4K at 200%.
        const allowed = validScales(choice.width, choice.height);
        const scale = nearest(allowed, monitor.scale * choice.width / currentWidth);
        request({mode: choice.width + "x" + choice.height + "@" + refresh.toFixed(2), scale: scale});
    }

    Layout.fillWidth: true
    opacity: busy ? 0.6 : 1
    Behavior on opacity {
        NumberAnimation {
            readonly property var fade: Motion.fallback("fast", "effects", Motion.scheme)
            duration: fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: fade.curve
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Spacing.space300
        UI.MaterialIcon {
            icon: root.monitor.tv ? "tv" : "desktop_windows"
            iconSize: Units.dp(32)
            color: UI.Theme.primary
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Spacing.space50
            UI.TypeText {
                Layout.fillWidth: true
                text: root.monitor.title
                typescale: Typography.title.large
                color: UI.Theme.onSurface
                elide: Text.ElideRight
            }
            UI.TypeText {
                Layout.fillWidth: true
                text: [root.monitor.name, root.monitor.diagonalInches ? root.monitor.diagonalInches + "″" : "",
                       "looks like " + root.looksLike].filter(part => part).join(" · ")
                typescale: Typography.body.small
                color: UI.Theme.onSurfaceVariant
                elide: Text.ElideRight
            }
        }
    }
    UI.SettingsRow {
        title: "Resolution"
        description: root.atNative ? "The screen's own resolution: the sharpest picture."
            : "Not the screen's own " + root.monitor.nativeWidth + " × " + root.monitor.nativeHeight + ", so the picture is softer."
        UI.ComboBox {
            objectName: "displayResolution"
            Accessible.name: "Resolution"
            enabled: !root.busy
            model: root.resolutions.map(item => item.width + " × " + item.height + (item.preferred ? " (recommended)" : ""))
            currentIndex: root.resolutionIndex
            onActivated: index => root.chooseResolution(index)
        }
    }
    UI.SettingsRow {
        title: "Scale"
        description: "Makes everything bigger or smaller. " + (root.monitor.tv ? "TVs are easiest to read at the recommended size." : "Text stays sharp at every size.")
        UI.ComboBox {
            objectName: "displayScale"
            Accessible.name: "Scale"
            enabled: !root.busy
            implicitWidth: Units.dp(260)
            model: root.scales.map(scale => root.percent(scale) + " · " + Math.round(root.currentWidth / scale) + " × " + Math.round(root.currentHeight / scale)
                                            + (scale === root.recommended ? " (recommended)" : ""))
            currentIndex: Math.max(0, root.scales.indexOf(root.nearest(root.scales, root.monitor.scale)))
            onActivated: index => { if (root.scales[index] !== root.monitor.scale) root.request({scale: root.scales[index]}); }
        }
    }
    UI.SettingsRow {
        title: "Refresh rate"
        description: "How many times a second the picture updates. Higher is smoother."
        UI.ComboBox {
            objectName: "displayRefresh"
            Accessible.name: "Refresh rate"
            enabled: !root.busy && root.rates.length > 1
            model: root.rates.map(rate => (Number.isInteger(rate) ? rate : rate.toFixed(2)) + " Hz")
            currentIndex: Math.max(0, root.rates.indexOf(root.nearest(root.rates, root.monitor.refresh)))
            onActivated: index => {
                const rate = root.rates[index];
                if (Math.abs(rate - root.monitor.refresh) > 0.005)
                    root.request({mode: root.currentWidth + "x" + root.currentHeight + "@" + rate.toFixed(2)});
            }
        }
    }
    UI.SettingsRow {
        title: "Orientation"
        description: "Turn the picture to match how the screen is mounted."
        UI.ComboBox {
            objectName: "displayRotation"
            Accessible.name: "Orientation"
            enabled: !root.busy
            model: ["Landscape", "Portrait", "Landscape (flipped)", "Portrait (flipped)"]
            currentIndex: Math.max(0, Math.min(3, root.monitor.transform))
            onActivated: index => { if (index !== root.monitor.transform) root.request({transform: index}); }
        }
    }
    UI.Button {
        objectName: "displayRecommended"
        visible: !root.atNative || root.monitor.scale !== root.recommendedScale(root.monitor.nativeWidth, root.monitor.nativeHeight)
        enabled: !root.busy
        variant: "tonal"
        symbol: "auto_fix_high"
        text: "Use recommended settings"
        onClicked: {
            const width = root.monitor.nativeWidth, height = root.monitor.nativeHeight;
            const mode = root.monitor.modes.find(item => item.preferred) ?? root.monitor.modes[0];
            root.changeRequested({name: root.monitor.name, mode: mode.mode, scale: root.recommendedScale(width, height), transform: root.monitor.transform});
        }
    }
}
