.pragma library
// Transform the queue while retaining the identity of the playing occurrence,
// including when the same URL appears more than once.
function move(items, current, from, to) {
    if(from<0 || from>=items.length || to<0 || to>=items.length) return {items:items,index:current};
    const order=items.map((_,index)=>index);const result=items.slice();
    result.splice(to,0,result.splice(from,1)[0]);order.splice(to,0,order.splice(from,1)[0]);
    return {items:result,index:order.indexOf(current)};
}
function remove(items,current,index) {
    if(index<0 || index>=items.length) return {items:items,index:current,restart:false};
    const result=items.slice();result.splice(index,1);
    return {items:result,index:result.length ? (index<current?current-1:index===current?Math.min(current,result.length-1):current) : -1,restart:index===current};
}
// Fisher-Yates, preserving the library and each duplicate occurrence.
function shuffled(items, random) {
    const result=items.slice();
    const draw=random || Math.random;
    for(let i=result.length-1;i>0;i--) {const j=Math.floor(draw()*(i+1));const swap=result[i];result[i]=result[j];result[j]=swap;}
    return result;
}
