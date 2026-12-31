const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const source=fs.readFileSync(require('node:path').join(__dirname,'../../NotificationCenter.qml'),'utf8');
const start=source.indexOf('function publishPopup(notification)');
let open=source.indexOf('{',start), end=open+1, depth=1;
while(depth){if(source[end]==='{')depth++;if(source[end]==='}')depth--;end++;}
const rows=[],sounds=[];
const context=vm.createContext({SystemSounds:{notify:urgent=>sounds.push(urgent)},NotificationUrgency:{Low:0,Normal:1,Critical:2},root:{shadeOpen:false,doNotDisturb:false},popups:{append:n=>rows.push(n)},hidePopup:id=>{const i=rows.findIndex(n=>n.notificationId===id);if(i>=0)rows.splice(i,1);}});
vm.runInContext(source.slice(start,end),context);
context.publishPopup({id:1});assert.equal(rows.length,1);
context.root.doNotDisturb=true;context.publishPopup({id:2});assert.equal(rows.length,1);
context.root.doNotDisturb=false;context.root.shadeOpen=true;context.publishPopup({id:3});assert.equal(rows.length,1);
context.root.shadeOpen=false;context.publishPopup({id:1});assert.equal(rows.length,1);
context.publishPopup({id:4});assert.equal(rows.length,2);
// Every notification outside Do Not Disturb chimes, even with the shade open;
// low urgency quietly, and none when the sender makes its own sound.
assert.deepEqual(sounds,[true,true,true,true]);
sounds.length=0;
context.publishPopup({id:5,urgency:0});context.publishPopup({id:6,urgency:2,hints:{'suppress-sound':true}});
context.root.doNotDisturb=true;context.publishPopup({id:7,urgency:2});
assert.deepEqual(sounds,[false]);
console.log('Notification DND policy tests passed.');
