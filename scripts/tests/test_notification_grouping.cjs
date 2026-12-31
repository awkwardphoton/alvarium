const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const context = vm.createContext({});
vm.runInContext(fs.readFileSync(path.join(__dirname, '../../NotificationGrouping.js'), 'utf8').replace(/^\.pragma library\s*/, ''), context);
const order = (notifications, times) => JSON.parse(JSON.stringify(context.orderedRecords(notifications, times)));
const items = [
    {id: 1, appName: 'Mail', desktopEntry: 'mail.desktop'},
    {id: 2, appName: 'Chat', desktopEntry: 'chat'},
    {id: 3, appName: 'Mail', desktopEntry: 'MAIL'},
    {id: 4, appName: 'Other', desktopEntry: 'other'}
];
const result = order(items, {1: 100, 2: 300, 3: 200, 4: 50});
assert.deepEqual(result.map(r => r.notificationId), [2, 3, 1, 4]);
assert.equal(result[1].groupKey, result[2].groupKey);
assert.deepEqual(result.map(r => [r.firstInGroup, r.lastInGroup]),
    [[true, true], [true, false], [false, true], [true, true]]);
const three = order(items.concat({id: 9, appName: 'Mail', desktopEntry: 'mail'}), {1: 100, 3: 200, 9: 500});
assert.deepEqual(three.filter(r => r.groupKey === 'desktop:mail').map(r => [r.firstInGroup, r.lastInGroup]),
    [[true, false], [false, false], [false, true]]);
const remaining = order(items.filter(n => n.id !== 3), {1: 100, 2: 300, 4: 50});
assert.deepEqual(remaining.find(r => r.notificationId === 1).firstInGroup, true);
assert.deepEqual(remaining.find(r => r.notificationId === 1).lastInGroup, true);
assert.deepEqual(order(items, {1: 400, 2: 300, 3: 200, 4: 50}).map(r => r.notificationId), [1, 3, 2, 4]);
assert.deepEqual(order(items.filter(n => n.id !== 2), {1: 100, 3: 200, 4: 50}).map(r => r.notificationId), [3, 1, 4]);
assert.deepEqual(order([], {}), []);
const fallback = order([{id: 5, appName: ' Player '}, {id: 6, appName: 'player'}], {});
assert.equal(fallback[0].groupKey, fallback[1].groupKey);
assert.equal(fallback[0].notificationId, 6);
assert.notEqual(order([{id: 7, appName: 'Same', desktopEntry: 'one'}, {id: 8, appName: 'Same', desktopEntry: 'two'}], {})[0].groupKey,
    order([{id: 7, appName: 'Same', desktopEntry: 'one'}, {id: 8, appName: 'Same', desktopEntry: 'two'}], {})[1].groupKey);
assert.deepEqual(items.map(n => n.id), [1, 2, 3, 4]);
console.log('Notification grouping tests passed.');
