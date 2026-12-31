const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const vm=require('node:vm');
const source=fs.readFileSync(path.join(__dirname,'../../modules/bar/NotificationShade.qml'),'utf8');
function body(name){
 const start=source.indexOf('{',source.indexOf('function '+name+'()'));
 let depth=1,end=start+1;
 for(;depth;end++){if(source[end]==='{')depth++;if(source[end]==='}')depth--;}
 return source.slice(start+1,end-1);
}
const timer=()=>({running:false,start(){this.running=true},stop(){this.running=false},restart(){this.running=true}});
const ids=[3,1,2], starts=[];
const notificationModel={get count(){return ids.length},get(index){return {notificationId:ids[index]}}};
const context=vm.createContext({clearAllQueue:[],notificationModel,
 history:{itemAtIndex(index){const id=ids[index];return id===2?null:{notification:{id},dismiss(){starts.push(id)}}}},
 NotificationCenter:{notifications:[{id:2,dismiss(){starts.push(2)}}]},
 clearAllCascade:timer(),clearAllFinish:timer()});
Object.defineProperty(context,'clearingAll',{get(){return context.clearAllQueue.length>0 || context.clearAllCascade.running || context.clearAllFinish.running}});
vm.runInContext('function clearAll(){'+body('clearAll')+'}\nfunction dismissNext(){'+body('dismissNext')+'}',context);
context.clearAll();
assert.deepEqual(starts,[3]);
assert.equal(context.clearAllCascade.running,true);
context.clearAll();
assert.deepEqual(starts,[3]);
context.dismissNext(); // Advance the timer while the first wipe's row still exists.
assert.deepEqual(starts,[3,1]);
ids.shift(); // A completed wipe can remove its row independently of the timer.
ids.push(4); // Notifications arriving mid-cascade must survive.
context.dismissNext();
assert.deepEqual(starts,[3,1,2]);
assert.equal(context.clearAllQueue.length,0);
assert.equal(context.clearAllCascade.running,false);
assert.equal(context.clearAllFinish.running,true);
vm.runInContext('function finishClearAll(){'+body('finishClearAll')+'}',context);
const recovered=[];
context.NotificationCenter.notifications=[
 {id:1,dismiss(){recovered.push(1)}}, // Its delegate vanished before completion.
 {id:4,dismiss(){recovered.push(4)}} // Arrived after Clear all began.
];
context.finishClearAll();
assert.deepEqual(recovered,[1]);
assert.equal(context.clearAllPending.length,0);
assert.match(source,/id: clearAllCascade\s+interval: Motion.durationShort4/);
console.log('Clear all cascade tests passed.');
