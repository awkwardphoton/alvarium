.pragma library
function clone(values) { return JSON.parse(JSON.stringify(values)); }
function saveName(values, id, name, songUrl, newId) {
    const next = clone(values);
    name = name.trim();
    if (!name) return {values: next, id: ""};
    if (id) {
        const entry = next.find(item => item.id === id);
        if (!entry) return {values: next, id: ""};
        entry.name = name;
    } else {
        id = newId;
        next.push({id: id, name: name, urls: songUrl ? [songUrl] : []});
    }
    return {values: next, id: id};
}
function add(values, id, url) {
    const next = clone(values), entry = next.find(item => item.id === id);
    if (entry && !entry.urls.includes(url)) entry.urls.push(url);
    return next;
}
function remove(values, id, url) {
    const next = clone(values), entry = next.find(item => item.id === id);
    if (entry) entry.urls = entry.urls.filter(item => item !== url);
    return next;
}
function move(values, id, url, offset) {
    const next = clone(values), entry = next.find(item => item.id === id);
    if (!entry) return next;
    const index = entry.urls.indexOf(url), target = index + offset;
    if (index < 0 || target < 0 || target >= entry.urls.length) return next;
    const previous = entry.urls[target]; entry.urls[target] = url; entry.urls[index] = previous;
    return next;
}
