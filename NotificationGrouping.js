.pragma library

// Keep groups contiguous, ordered by their newest notification.
function orderedRecords(notifications, receivedTimes) {
    const groups = new Map();
    const newestFirst = notifications.slice().sort((a, b) =>
        (receivedTimes[b.id] || 0) - (receivedTimes[a.id] || 0) || b.id - a.id);
    for (const notification of newestFirst) {
        const desktopEntry = (notification.desktopEntry || "").trim().toLowerCase().replace(/\.desktop$/, "");
        const appName = (notification.appName || "").trim();
        const key = desktopEntry ? "desktop:" + desktopEntry : "name:" + appName.toLowerCase();
        if (!groups.has(key)) groups.set(key, []);
        groups.get(key).push({notificationId: notification.id,
            notificationObject: notification, groupKey: key,
            groupName: appName || desktopEntry || "Notifications"});
    }
    return Array.from(groups.values()).reduce((records, group) => {
        group.forEach((record, index) => {
            record.firstInGroup = index === 0;
            record.lastInGroup = index === group.length - 1;
        });
        return records.concat(group);
    }, []);
}
