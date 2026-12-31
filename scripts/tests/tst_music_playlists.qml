import QtQuick
import QtTest
import "../../modules/music/Playlists.js" as Store
TestCase {
 name: "NebulaPlaylists"
 function test_createAndRename() {
  const result=Store.saveName([],"","  Night drive  ","file:///first.flac","one");
  compare(result.id,"one"); compare(result.values[0].name,"Night drive");
  compare(result.values[0].urls.length,1);
  const changed=Store.saveName(result.values,"one","Day drive","","unused");
  compare(changed.values[0].name,"Day drive"); compare(result.values[0].name,"Night drive");
  compare(Store.saveName([],""," ","","two").values.length,0);
 }
 function test_addRemoveAndDeduplicate() {
  const original=[{id:"one",name:"Music",urls:["a"]}];
  const next=Store.add(original,"one","b");
  compare(next[0].urls.join(","),"a,b"); compare(original[0].urls.join(","),"a");
  compare(Store.add(next,"one","b")[0].urls.length,2);
  compare(Store.remove(next,"one","a")[0].urls.join(","),"b");
 }
 function test_orderAndSerialization() {
  const list=[{id:"one",name:"Music",urls:["a","b","c"]}];
  compare(Store.move(list,"one","c",-1)[0].urls.join(","),"a,c,b");
  compare(Store.move(list,"one","a",-1)[0].urls.join(","),"a,b,c");
  compare(Store.move(list,"one","c",1)[0].urls.join(","),"a,b,c");
  compare(JSON.parse(JSON.stringify(Store.move(list,"one","b",1)))[0].urls.join(","),"a,c,b");
 }
}
