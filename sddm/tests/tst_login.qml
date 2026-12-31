import QtQuick
import QtTest
import ".."
Item {
 id:surface
 width:1280;height:720
 QtObject {
  id:mock
  property bool canReboot:true
  property bool canPowerOff:true
  property string submittedUser:""
  property int submittedSession:-1
  signal loginFailed()
  signal loginSucceeded()
  function login(user,password,session) { submittedUser=user;submittedSession=session; }
  function reboot() {}
  function powerOff() {}
 }
 ListModel {id:people;property int lastIndex:0;ListElement {name:"jordan";realName:"Jordan";icon:""} ListElement {name:"riley";realName:"Riley";icon:""}}
 ListModel {id:desktops;property int lastIndex:0;ListElement {name:"Hyprland"}}
 ListModel {id:solo;property int lastIndex:0;ListElement {name:"jordan";realName:"Jordan";icon:""}}
 Main {id:greeter;anchors.fill:parent;backend:mock;users:people;sessions:desktops;wallpaper:"";avatarSource:""}
 TestCase {
  name:"AlvariumSddmLogin"
  when:windowShown
  function find(item,name) {if(item.objectName===name)return item;for(let child of item.children||[]) {const result=find(child,name);if(result)return result;}return null;}
  function init() { greeter.busy=false;greeter.backToUsers();surface.width=1280;surface.height=720;wait(0); }
  function test_selection_and_authentication() {
   greeter.reveal();compare(greeter.loginName,"");
   greeter.selectUser("jordan","Jordan","");compare(greeter.loginName,"jordan");
   const field=find(greeter,"password");verify(field!==null);
   field.text="dummy";field.revealPassword=true;
   greeter.backToUsers();compare(field.text,"");compare(field.revealPassword,false);
   greeter.selectUser("riley","Riley","");field.text="dummy";greeter.submit();
   compare(mock.submittedUser,"riley");compare(mock.submittedSession,0);compare(field.text,"");verify(greeter.busy);
   greeter.backToUsers();compare(greeter.loginName,"riley");
   mock.loginFailed();compare(greeter.busy,false);verify(greeter.message.length>0);
   greeter.backToUsers();compare(greeter.loginName,"");compare(greeter.message,"");
  }
  function test_visual_capture() {
   surface.width=1920;surface.height=1080;
   greeter.reveal();greeter.selectUser("jordan","Jordan","");wait(1400);
   let saved=false;
   verify(greeter.grabToImage(result=>{saved=result.saveToFile("/tmp/alvarium-sddm-password.png");}));
   tryVerify(()=>saved,3000);
  }
  function test_avatar_hover() {
   people.setProperty(0,"icon",Qt.resolvedUrl("../../assets/avatars/owl.png").toString());
   greeter.reveal();wait(500);
   const tile=find(greeter,"loginUserTile"),avatar=find(greeter,"loginUserAvatar");
   verify(tile!==null);verify(avatar!==null);
   mouseMove(tile,tile.width/2,80);tryVerify(()=>avatar.hoverActive);
   tryVerify(()=>avatar.morph>0.98,2500);
   tryVerify(()=>avatar.imageReady,3000);
   let saved=false;verify(greeter.grabToImage(result=>{saved=result.saveToFile("/tmp/alvarium-avatar-hover.png");}));tryVerify(()=>saved,3000);
   const rotation=avatar.angle;wait(120);verify(avatar.angle>rotation);
   mouseMove(tile,tile.width/2,245);verify(avatar.hoverActive);
   mouseMove(greeter,5,5);tryVerify(()=>!avatar.hoverActive);
   tryVerify(()=>avatar.morph<0.01,2500);
   mouseMove(tile,tile.width/2,80);mouseClick(tile,tile.width/2,80);
   verify(greeter.loginName.length>0);verify(!avatar.hoverActive);
  }
  function test_cancel_while_waiting() {
   greeter.cancelWhileBusy=true;greeter.selectUser("jordan","Jordan","");greeter.busy=true;
   greeter.backToUsers();compare(greeter.busy,false);compare(greeter.loginName,"");
   greeter.cancelWhileBusy=false;
  }
  function test_single_account_skips_picker() {
   greeter.users=solo;greeter.revealed=false;greeter.reveal();
   tryVerify(()=>greeter.loginName==="jordan");verify(greeter.singleAccount);
   const field=find(greeter,"password");field.text="dummy";greeter.submit();compare(mock.submittedUser,"jordan");
   mock.loginFailed();verify(greeter.messageIsError);compare(greeter.loginName,"jordan");
   field.text="x";compare(greeter.message,"");verify(!greeter.messageIsError);
   field.text="";greeter.users=people;greeter.backToUsers();verify(!greeter.singleAccount);
  }
  function test_first_key_starts_password() {
   greeter.users=solo;greeter.dismiss();verify(!greeter.revealed);greeter.forceActiveFocus();
   keyClick(Qt.Key_H);
   verify(greeter.revealed);
   const field=find(greeter,"password");compare(field.text,"h");
   keyClick(Qt.Key_Escape);verify(!greeter.revealed);compare(field.text,"");
   greeter.users=people;greeter.backToUsers();
  }
  function test_responsive_layout() {
   greeter.selectUser("jordan","Jordan","");
   surface.width=600;surface.height=800;wait(0);verify(greeter.compact);
   surface.width=1280;surface.height=720;wait(0);verify(!greeter.compact);
  }
 }
}
