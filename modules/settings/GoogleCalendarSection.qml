import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// Settings › User › Google Calendar: paste each calendar's secret iCal address
// so its events show in Up next and the bar's calendar. CalendarEvents keeps
// the addresses through scripts/calendar-secret (keyring, else a private file)
// and downloads them with scripts/calendar-sync.
SettingsSection {
    id: root
    readonly property var google: CalendarEvents.google
    readonly property int feeds: google.feeds ?? 0

    function ago(ms) {
        if (!ms) return "not yet";
        const minutes = Math.round((Date.now() - ms) / 60000);
        return minutes < 1 ? "just now" : minutes < 60 ? minutes + " min ago"
            : Math.round(minutes / 60) + (Math.round(minutes / 60) === 1 ? " hour ago" : " hours ago");
    }

    UI.TypeText { text: "Google Calendar"; color: UI.Theme.onSurface; typescale: Typography.title.medium }
    UI.TypeText {
        objectName: "googleCalendarStatus"
        Layout.fillWidth: true
        text: CalendarEvents.syncing ? "Syncing…"
            : root.feeds === 0 ? "Show your Google events in Up next and the calendar. In Google Calendar on the web, open Settings, choose a calendar, then copy “Secret address in iCal format” from Integrate calendar."
            : root.google.error ? root.google.error
            : (root.feeds === 1 ? "1 calendar" : root.feeds + " calendars") + " · synced " + root.ago(root.google.synced)
        typescale: Typography.body.medium
        color: root.google.error && !CalendarEvents.syncing ? UI.Theme.error : UI.Theme.onSurfaceVariant
        wrapMode: Text.Wrap
    }
    SettingsRow {
        title: "Secret address"
        description: (root.feeds ? "Saving replaces the addresses already set. " : "")
            + "For several calendars, paste their addresses separated by spaces. "
            + (CalendarEvents.secretBackend === "keyring" ? "Kept in your keyring." : "Kept in a private file in ~/.local/state/alvarium.")
        SettingsField {
            id: address
            objectName: "googleCalendarAddress"
            implicitWidth: Units.dp(260)
            label: "https://calendar.google.com/…/basic.ics"
            echoMode: TextInput.Password
            Accessible.name: "Google Calendar secret address"
            onAccepted: save.clicked()
        }
    }
    RowLayout {
        spacing: Units.dp(8)
        SettingsButton {
            id: save
            text: "Save"
            enabled: /(https|webcal):\/\//i.test(address.text)
            onClicked: if (CalendarEvents.setGoogleFeeds(address.text)) address.text = ""
        }
        SettingsButton {
            visible: root.feeds > 0
            enabled: !CalendarEvents.syncing
            text: "Sync now"
            onClicked: CalendarEvents.sync()
        }
        SettingsButton {
            visible: root.feeds > 0
            text: "Remove"
            onClicked: CalendarEvents.clearGoogleFeeds()
        }
        SettingsButton {
            text: "Open Google Calendar"
            onClicked: Qt.openUrlExternally("https://calendar.google.com/calendar/r/settings")
        }
    }
}
