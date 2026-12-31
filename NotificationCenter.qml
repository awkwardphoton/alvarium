pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import "NotificationGrouping.js" as NotificationGrouping

Scope {
    id: root
    // Only shell.qml enables the desktop service. Standalone apps may read
    // preferences without registering a competing notification server.
    property bool enabled:false
    property bool shadeOpen: false
    property bool doNotDisturb: false
    onDoNotDisturbChanged: if(doNotDisturb) popups.clear()
    readonly property var notifications: root.enabled && serverLoader.item ? serverLoader.item.trackedNotifications.values : []
    property alias historyModel: history
    property alias popupModel: popups
    property bool ready: false
    PersistentProperties {
        id: timestamps
        reloadableId: "alvariumNotificationTimestamps"
        property string receivedTimesJson: "{}"
    }
    readonly property var receivedTimes: JSON.parse(timestamps.receivedTimesJson)
    SystemClock { id: clock; precision: SystemClock.Seconds }
    readonly property double now: { const date=clock.date; return date instanceof Date ? date.getTime() : Date.now(); }
    Component.onCompleted: ready = true
    function rememberTime(id) {
        const times = Object.assign({}, receivedTimes);
        times[id] = Date.now();
        timestamps.receivedTimesJson = JSON.stringify(times);
    }
    function hidePopup(id) {
        for (let i = popups.count - 1; i >= 0; --i)
            if (popups.get(i).notificationId === id) popups.remove(i);
    }
    function publishPopup(notification) {
        hidePopup(notification.id);
        if (root.doNotDisturb) return;
        if (!root.shadeOpen)
            popups.append({notificationId: notification.id, notificationObject: notification});
        // Senders that make their own sound ask for silence with suppress-sound.
        if (!notification.hints?.["suppress-sound"])
            SystemSounds.notify(notification.urgency !== NotificationUrgency.Low);
    }
    function clearAll() {
        // Dismissal changes the live collection. Snapshot IDs, then look up
        // each remaining notification before invoking its service action.
        const ids = notifications.map(notification => notification.id);
        for (const id of ids) {
            const notification = notifications.find(candidate => candidate.id === id);
            if (notification) notification.dismiss();
        }
    }
    function syncHistory() {
        const records = NotificationGrouping.orderedRecords(notifications, receivedTimes);
        for (let target = 0; target < records.length; ++target) {
            const record = records[target];
            let existing = -1;
            for (let index = target; index < history.count; ++index) {
                if (history.get(index).notificationId === record.notificationId) {
                    existing = index;
                    break;
                }
            }
            if (existing < 0) history.insert(target, record);
            else {
                if (existing !== target) history.move(existing, target, 1);
                history.set(target, record);
            }
        }
    }
    function groupLabel(key) {
        let name = "Notifications";
        let count = 0;
        for (let index = 0; index < history.count; ++index) {
            const record = history.get(index);
            if (record.groupKey === key) {
                if (count === 0) name = record.groupName;
                ++count;
            }
        }
        return name + " · " + count;
    }
    onNotificationsChanged: {
        const ids = notifications.map(n => n.id);
        for (let i = history.count - 1; i >= 0; --i)
            if (!ids.includes(history.get(i).notificationId)) history.remove(i);
        syncHistory();
        if (ready) {
            const times = {};
            for (const id of ids)
                if (receivedTimes[id] !== undefined) times[id] = receivedTimes[id];
            timestamps.receivedTimesJson = JSON.stringify(times);
        }
        for (let i = popups.count - 1; i >= 0; --i)
            if (!ids.includes(popups.get(i).notificationId)) popups.remove(i);
    }
    ListModel { id: history; dynamicRoles: true }
    ListModel { id: popups; dynamicRoles: true }
    LazyLoader {
        id:serverLoader
        active:root.enabled
        NotificationServer {
            keepOnReload:true
            bodySupported:true
            bodyMarkupSupported:false
            actionsSupported:true
            imageSupported:true
            onNotification:notification=>{
                notification.tracked=true;
                if(root.receivedTimes[notification.id]===undefined)root.rememberTime(notification.id);
                root.syncHistory();
                if(!notification.lastGeneration)root.publishPopup(notification);
            }
            Component.onCompleted:{
                for(const notification of trackedNotifications.values)
                    if(root.receivedTimes[notification.id]===undefined)root.rememberTime(notification.id);
            }
        }
    }
}
