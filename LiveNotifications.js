.pragma library

// What a live notification may contain, and how its fields are read. Kept apart
// from LiveNotifications.qml so it can be tested without the shell.

var ID = /^[A-Za-z0-9][A-Za-z0-9._:-]{0,63}$/;
var MAX_ACTIONS = 3;
var MAX_CHIP = 12;

function text(value) { return value === undefined || value === null ? "" : String(value).trim(); }
function command(value) {
    return Array.isArray(value) && value.length > 0 && value.every(part => typeof part === "string") ? value.slice() : [];
}

// null: no bar. {value: 0..1, or -1 for indeterminate; segments: shares of the
// bar adding up to 1; tracker: the symbol riding the bar}.
function progress(raw) {
    if (raw === undefined || raw === null || raw === false) return null;
    if (typeof raw === "number") raw = {value: raw};
    if (typeof raw !== "object" || Array.isArray(raw)) return undefined;
    const lengths = raw.segments === undefined ? [] : raw.segments;
    if (!Array.isArray(lengths) || !lengths.every(length => typeof length === "number" && length > 0 && isFinite(length))) return undefined;
    const total = lengths.reduce((sum, length) => sum + length, 0);
    const max = raw.max === undefined ? (total || 1) : raw.max;
    if (typeof max !== "number" || !(max > 0)) return undefined;
    const known = raw.value !== undefined && raw.value !== null;
    if (known && (typeof raw.value !== "number" || !isFinite(raw.value))) return undefined;
    return {value: known ? Math.max(0, Math.min(1, raw.value / max)) : -1,
        segments: lengths.map(length => length / total), tracker: text(raw.tracker)};
}

function parse(json) {
    let data;
    try { data = JSON.parse(json || "{}"); } catch (error) { return {error: "not JSON: " + error.message}; }
    if (!data || typeof data !== "object" || Array.isArray(data)) return {error: "expected a JSON object"};
    return {data: data};
}

// The record the shell draws, or {error}.
function record(id, data, now) {
    if (!ID.test(id)) return {error: "bad id (letters, digits and . _ : -, at most 64)"};
    if (!text(data.title)) return {error: "title is required"};
    const bar = progress(data.progress);
    if (bar === undefined) return {error: "progress must be a number from 0 to 1, or {value, max, segments, tracker}"};
    if (data.actions !== undefined && !Array.isArray(data.actions)) return {error: "actions must be a list"};
    const actions = (data.actions || []).slice(0, MAX_ACTIONS).map(action => ({label: text(action && action.label), command: command(action && action.command)}));
    if (!actions.every(action => action.label && action.command.length)) return {error: "each action needs a label and a command (a list of strings)"};
    return {record: {id: id, app: text(data.app) || "Alvarium", icon: text(data.icon) || "notifications_active",
        title: text(data.title), text: text(data.text), chip: text(data.chip).slice(0, MAX_CHIP), progress: bar, actions: actions,
        command: command(data.command), timeout: Math.max(0, Number(data.timeout) || 0),
        state: "live", dismissed: false, startedAt: now}};
}

// The few characters beside the icon in the top bar.
function chipText(record) {
    if (record.state === "failed") return "Failed";
    if (record.state === "done") return "Done";
    if (record.chip) return record.chip;
    return record.progress && record.progress.value >= 0 ? percent(record) : "";
}
function percent(record) { return record.progress && record.progress.value >= 0 ? Math.floor(record.progress.value * 100 + 1e-6) + "%" : ""; }

// Where each segment sits in a bar `width` wide, and how much of it is filled.
function layout(segments, value, width, gap) {
    const shares = segments.length ? segments : [1];
    const room = Math.max(0, width - gap * (shares.length - 1));
    let x = 0, start = 0;
    return shares.map(share => {
        const part = {x: x, width: room * share, filled: Math.max(0, Math.min(1, (value - start) / share))};
        x += part.width + gap;
        start += share;
        return part;
    });
}
// The x of the end of the filled part.
function head(segments, value, width, gap) {
    let x = 0;
    for (const part of layout(segments, value, width, gap)) if (part.filled > 0) x = part.x + part.width * part.filled;
    return x;
}
