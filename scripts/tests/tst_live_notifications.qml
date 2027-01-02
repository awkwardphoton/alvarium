import QtQuick
import QtTest
import "../../LiveNotifications.js" as Live

// How live notification fields are read; needs neither the shell nor a desktop.
TestCase {
    name: "LiveNotifications"
    function read(data) { return Live.record("x", data, 1); }

    function test_needs_a_title_and_a_sane_id() {
        verify(read({}).error);
        verify(Live.record("../x", {title: "A"}, 1).error);
        verify(Live.record("", {title: "A"}, 1).error);
        compare(read({title: " A "}).record.title, "A");
    }
    function test_rejects_what_is_not_an_object() {
        for (const json of ["[]", "3", "null", "{oops"]) verify(Live.parse(json).error, json);
        compare(Live.parse("").data, {});
    }
    function test_progress() {
        compare(read({title: "A"}).record.progress, null);
        compare(read({title: "A", progress: 0.25}).record.progress.value, 0.25);
        compare(read({title: "A", progress: 7}).record.progress.value, 1);
        compare(read({title: "A", progress: {}}).record.progress.value, -1);
        compare(read({title: "A", progress: {value: 5, max: 20}}).record.progress.value, 0.25);
        // Segments set the scale when max doesn't.
        const bar = read({title: "A", progress: {value: 2, segments: [3, 1]}}).record.progress;
        compare(bar.value, 0.5);
        compare(bar.segments, [0.75, 0.25]);
        for (const bad of ["half", {value: "1"}, {segments: [1, 0]}, {segments: 3}, {value: 1, max: 0}, []])
            verify(read({title: "A", progress: bad}).error, JSON.stringify(bad));
    }
    function test_actions_need_a_command() {
        verify(read({title: "A", actions: [{label: "Go"}]}).error);
        verify(read({title: "A", actions: [{label: "Go", command: "rm"}]}).error);
        compare(read({title: "A", actions: [{label: "Go", command: ["true"]}]}).record.actions.length, 1);
    }
    function test_chip() {
        compare(Live.chipText(read({title: "A", progress: 0.999}).record), "99%");
        compare(Live.chipText(read({title: "A", progress: 0.5, chip: "14:20"}).record), "14:20");
        compare(Live.chipText(read({title: "A", progress: {}}).record), "");
        compare(Live.chipText({state: "failed", chip: "x"}), "Failed");
    }
    function test_layout_fills_segments_in_turn() {
        const parts = Live.layout([0.5, 0.5], 0.75, 104, 4);
        compare(parts.map(part => part.x), [0, 54]);
        compare(parts.map(part => part.filled), [1, 0.5]);
        compare(Live.head([0.5, 0.5], 0.75, 104, 4), 79);
        compare(Live.head([], 0, 100, 4), 0);
    }
}
