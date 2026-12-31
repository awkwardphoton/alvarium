pragma Singleton
import QtQuick
import Quickshell

// Countdown timers shared by every timers widget. Each has an id, its length
// in seconds, and either the time it ends (running) or the seconds it had left
// (paused). They survive a shell reload; when one ends it rings and notifies.
Scope {
    id: root
    PersistentProperties {
        id: saved
        reloadableId: "alvariumTimers"
        property string timersJson: "[]"
    }
    readonly property var timers: JSON.parse(saved.timersJson)
    property date now: new Date()
    readonly property int maxTimers: 4
    // The Alvarium sound played when a timer ends; tests clear it.
    property string sound: "timer-complete"

    function save(list) { saved.timersJson = JSON.stringify(list); }
    function remaining(timer) {
        return timer.endsAt ? Math.max(0, Math.ceil((timer.endsAt - now.getTime()) / 1000)) : timer.left ?? 0;
    }
    // "5m", "1h 30m" or "45s" for a length in seconds.
    function label(seconds) {
        const hours = Math.floor(seconds / 3600), minutes = Math.floor(seconds % 3600 / 60), rest = seconds % 60;
        return [hours ? hours + "h" : "", minutes ? minutes + "m" : "", rest || !(hours || minutes) ? rest + "s" : ""].filter(part => part).join(" ");
    }
    // "4:32" or "1:04:32" for the time left.
    function clock(seconds) {
        const hours = Math.floor(seconds / 3600), minutes = Math.floor(seconds % 3600 / 60), rest = String(seconds % 60).padStart(2, "0");
        return hours ? hours + ":" + String(minutes).padStart(2, "0") + ":" + rest : minutes + ":" + rest;
    }
    function start(seconds) {
        if (seconds <= 0 || timers.length >= maxTimers) return false;
        now = new Date();
        save(timers.concat([{id: now.getTime() + "-" + Math.floor(Math.random() * 1000), length: seconds, endsAt: now.getTime() + seconds * 1000}]));
        if (sound && SystemSounds.controls) SystemSounds.play("timer-start");
        return true;
    }
    function toggle(id) {
        now = new Date();
        save(timers.map(timer => timer.id !== id ? timer
            : timer.endsAt ? {id: timer.id, length: timer.length, left: remaining(timer)}
            : {id: timer.id, length: timer.length, endsAt: now.getTime() + timer.left * 1000}));
    }
    function cancel(id) { save(timers.filter(timer => timer.id !== id)); }

    // Rings and notifies for each timer that has run out, then lets it go.
    function check() {
        now = new Date();
        const done = timers.filter(timer => timer.endsAt && timer.endsAt <= now.getTime());
        if (!done.length) return;
        save(timers.filter(timer => !done.includes(timer)));
        for (const timer of done) {
            // The timer rings itself, so the notification stays quiet.
            Quickshell.execDetached(["notify-send", "--app-name=Timers", "--icon=alarm", "--urgency=critical", "--hint=boolean:suppress-sound:true", "Time's up", label(timer.length) + " timer"]);
            if (sound) SystemSounds.play(sound);
        }
    }
    Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: root.timers.length > 0
        onTriggered: root.check()
    }
}
