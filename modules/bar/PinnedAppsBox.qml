pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "../.."

Row {
    id: root
    property var activateApp: entry => entry.execute()
    property var runningAppIds: []
    property string activeAppId: ""
    readonly property var applications: {
        const applications = DesktopEntries.applications.values;
        return Array.from(pins.appIds)
            .map(ids => ids.split("|").map(id => applications.find(entry => entry.id === id || entry.id === `${id}.desktop`))
                .find(entry => !!entry))
            .filter(entry => !!entry);
    }
    spacing: Units.pinnedAppSpacing

    PinnedApps { id: pins }

    Repeater {
        model: root.applications

        delegate: AppLauncher {
            required property var modelData
            entry: modelData
            activateAction: () => { if (modelData) root.activateApp(modelData); }
            running: !!modelData && root.runningAppIds.includes(modelData.id)
            active: !!modelData && root.activeAppId === modelData.id
        }
    }
}
