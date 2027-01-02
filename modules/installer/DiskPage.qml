pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// The Alvarium ISO's disk step: pick the disk Alvarium replaces everything on, and
// confirm it. The install medium itself is never listed.
ScrollPage {
    id: root
    property var installer
    readonly property var report: installer.report
    readonly property var disks: report && report.disks ? report.disks : []
    readonly property var chosen: disks.find(disk => disk.path === installer.disk) ?? null

    // The size / gets next to a separate /home, as scripts/alvarium-install-system works it out.
    readonly property real rootBytes: chosen ? Math.max(32 * 1024, Math.min(128 * 1024, Math.floor(chosen.size / 1048576 * 3 / 10))) * 1048576 : 0
    function gigabytes(bytes) { return bytes >= 1e12 ? (bytes / 1e12).toFixed(1) + " TB" : Math.round(bytes / 1e9) + " GB"; }
    function describe(disk) {
        const parts = disk.partitions || [];
        if (!parts.length) return "Empty";
        const named = parts.map(part => part.label || part.fstype).filter(text => text);
        return parts.length + (parts.length === 1 ? " partition" : " partitions") + (named.length ? ": " + named.join(", ") : "");
    }
    function symbol(disk) {
        return disk.removable || disk.transport === "usb" ? "usb" : disk.transport === "nvme" ? "memory" : "hard_drive";
    }

    icon: "hard_drive"
    art: "disk"
    title: "Disk"
    subtitle: "Choose the disk to install Alvarium on. Everything on it is erased: Alvarium takes the whole disk."

    UI.TypeText {
        Layout.fillWidth: true
        visible: !!root.report && root.disks.length === 0
        text: "No disk was found to install on. The disk this installer started from can't be used."
        typescale: Typography.body.large
        color: UI.Theme.error
        wrapMode: Text.Wrap
    }

    UI.SettingsSection {
        Layout.fillWidth: true
        visible: root.disks.length > 0
        Repeater {
            model: root.disks
            RadioRow {
                required property var modelData
                title: (modelData.model || modelData.path) + " · " + root.gigabytes(modelData.size)
                description: modelData.path + " · " + (modelData.bigEnough ? root.describe(modelData)
                    : "Too small: Alvarium needs at least " + root.gigabytes(root.report.minimumDisk))
                enabled: modelData.bigEnough
                opacity: enabled ? 1 : 0.5
                checked: root.installer.disk === modelData.path
                onChosen: if (enabled) { root.installer.disk = modelData.path; root.installer.eraseConfirmed = false; }
            }
        }
    }

    UI.Reveal {
        Layout.fillWidth: true
        Layout.preferredHeight: shown ? implicitHeight : 0
        Behavior on Layout.preferredHeight { NumberAnimation { duration: Motion.durationMedium2; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate } }
        implicitHeight: confirm.implicitHeight
        shown: !!root.chosen
        UI.Card {
            id: confirm
            width: parent.width
            color: UI.Theme.errorContainer
            RowLayout {
                Layout.fillWidth: true
                spacing: Units.dp(12)
                UI.MaterialIcon { Layout.alignment: Qt.AlignTop; icon: "warning"; color: UI.Theme.onErrorContainer }
                UI.TypeText {
                    Layout.fillWidth: true
                    text: root.chosen ? "Everything on " + (root.chosen.model || root.chosen.path) + " (" + root.chosen.path + ") will be erased: "
                        + root.describe(root.chosen).toLowerCase() + ". This can't be undone." : ""
                    typescale: Typography.body.large
                    color: UI.Theme.onErrorContainer
                    wrapMode: Text.Wrap
                }
            }
            OptionRow {
                objectName: "installerEraseConfirm"
                title: "Erase this disk and install Alvarium on it"
                checked: root.installer.eraseConfirmed
                onToggled: on => root.installer.eraseConfirmed = on
            }
        }
    }

    UI.SettingsSection {
        Layout.fillWidth: true
        visible: root.installer.canSeparateHome
        OptionRow {
            objectName: "installerSeparateHome"
            title: "Put /home on its own partition"
            description: "Your files stay apart from the system, so you can reinstall Alvarium later and keep them. / gets "
                + root.gigabytes(root.rootBytes) + " and /home the rest."
            checked: root.installer.separateHome
            onToggled: on => root.installer.separateHome = on
        }
    }

    UI.SettingsSection {
        Layout.fillWidth: true
        visible: !!root.chosen
        OptionRow {
            objectName: "installerEncrypt"
            title: "Encrypt the disk"
            description: "Nobody can read your files without the disk password, even with the disk in another computer. You type it each time the computer starts. Recommended for laptops."
            checked: root.installer.encryptDisk
            onToggled: on => root.installer.encryptDisk = on
        }
        UI.TextField {
            objectName: "installerDiskPassword"
            Layout.fillWidth: true
            visible: root.installer.encryptDisk
            label: "Disk password"
            echoMode: TextInput.Password
            text: root.installer.diskPassword
            error: root.installer.diskPassword.length > 0 && !root.installer.diskPasswordValid
            supportingText: error ? "Use 8 or more plain letters, digits, spaces or symbols, without accents."
                : "If you forget it, your files can't be recovered."
            onTextEdited: root.installer.diskPassword = text
        }
        UI.TextField {
            objectName: "installerDiskPasswordAgain"
            Layout.fillWidth: true
            visible: root.installer.encryptDisk
            label: "Disk password again"
            echoMode: TextInput.Password
            text: root.installer.diskPasswordAgain
            error: root.installer.diskPasswordAgain.length > 0 && root.installer.diskPasswordAgain !== root.installer.diskPassword
            supportingText: error ? "The passwords don't match." : ""
            onTextEdited: root.installer.diskPasswordAgain = text
        }
    }

    UI.TypeText {
        Layout.fillWidth: true
        visible: !!root.report
        text: "The disk gets a 1 GB boot partition and "
            + (root.installer.canSeparateHome && root.installer.separateHome ? "ext4 partitions for / and /home" : "one ext4 partition for everything else")
            + ", booted with " + (root.report && root.report.uefi ? "systemd-boot (UEFI)." : "GRUB (BIOS).")
        typescale: Typography.body.medium
        color: UI.Theme.onSurfaceVariant
        wrapMode: Text.Wrap
    }
}
