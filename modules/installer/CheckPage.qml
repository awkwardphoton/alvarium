pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI
import "../bar" as Bar

// What is already on this computer, and which packages to install.
Item {
    id: root
    property var installer
    readonly property var backend: installer.backend
    readonly property var report: installer.report
    readonly property var groups: [
        {id: "core", title: "Needed", note: "Alvarium doesn't start without these."},
        {id: "recommended", title: "Recommended", note: "Features hide or fall back without them."},
        {id: "optional", title: "Optional", note: ""}
    ]
    readonly property var missingCore: report ? report.packages.filter(item => item.group === "core" && !item.installed) : []

    ColumnLayout {
        anchors.centerIn: parent
        visible: !root.report
        spacing: Units.dp(16)
        UI.LoadingIndicator {
            Layout.alignment: Qt.AlignHCenter
            running: root.backend.checking
            visible: root.backend.checking
            size: Units.dp(48)
        }
        UI.TypeText {
            Layout.alignment: Qt.AlignHCenter
            text: root.backend.checkError || "Checking this computer…"
            color: root.backend.checkError ? UI.Theme.error : UI.Theme.onSurfaceVariant
            typescale: Typography.body.large
        }
        UI.Button {
            Layout.alignment: Qt.AlignHCenter
            visible: root.backend.checkError.length > 0
            variant: "tonal"
            symbol: "refresh"
            text: "Check again"
            onClicked: root.backend.refresh()
        }
    }

    ScrollPage {
        anchors.fill: parent
        visible: !!root.report
        opacity: root.report ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Motion.durationMedium2; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingDefaultEffects } }

        icon: "fact_check"
        art: "review"
        title: "This computer"
        subtitle: root.missingCore.length === 0
            ? "Everything Alvarium needs is installed. Ticked packages below will be added."
            : root.missingCore.length + " needed " + (root.missingCore.length === 1 ? "package is" : "packages are") + " missing. Ticked packages will be installed with pacman."
        UI.Card {
            Layout.fillWidth: true
            visible: !!root.report && !root.report.pacman
            color: UI.Theme.errorContainer
            UI.TypeText {
                Layout.fillWidth: true
                text: "pacman isn't available, so packages can't be installed from here. Install the missing ones with your package manager, then press Check again."
                color: UI.Theme.onErrorContainer
                wrapMode: Text.Wrap
            }
        }
        Repeater {
            model: root.groups
            UI.SettingsSection {
                id: section
                required property var modelData
                readonly property var items: root.report ? root.report.packages.filter(item => item.group === modelData.id) : []
                Layout.fillWidth: true
                UI.SettingsRow { title: section.modelData.title; description: section.modelData.note }
                Repeater {
                    model: section.items
                    PackageRow {
                        required property var modelData
                        item: modelData
                        canInstall: !!root.report && root.report.pacman
                        checked: !!root.installer.packageChoices[modelData.name]
                        onToggled: on => root.installer.packageChoices = root.installer.toggled(root.installer.packageChoices, modelData.name, on)
                    }
                }
            }
        }
        UI.Button {
            variant: "text"
            symbol: "refresh"
            text: "Check again"
            onClicked: root.backend.refresh()
        }
    }
}
