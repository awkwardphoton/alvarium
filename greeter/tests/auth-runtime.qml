import QtQuick
import QtTest
import Quickshell.Services.Greetd
import "greeter" as Greeter
import Quickshell
import QtQuick.Controls as Controls
Scope {
 Controls.ApplicationWindow { visible:true;width:400;height:300
 QtObject {
  id:service
  property bool available:true
  property int state:GreetdState.Inactive
  property string user:""
  property int creates:0
  property int responses:0
  property int cancels:0
  property int launches:0
  property var launchedCommand:[]
  signal authMessage(string message,bool error,bool responseRequired,bool echoResponse)
  signal authFailure(string message)
  signal error(string error)
  signal readyToLaunch()
  function createSession(name) {user=name;creates++;state=GreetdState.Authenticating;}
  function respond(value) {responses++;}
  function cancelSession() {cancels++;state=GreetdState.Inactive;}
  function launch(command,environment) {launches++;launchedCommand=command;state=GreetdState.Launching;}
 }
 Greeter.AuthController {id:controller;service:service;command:["/usr/bin/dbus-run-session","--","/usr/bin/start-hyprland"];environment:["XDG_SESSION_TYPE=wayland"]}
 SignalSpy {id:promptSpy;target:controller;signalName:"prompt"}
 SignalSpy {id:failureSpy;target:controller;signalName:"failed"}
 Timer {interval:100;running:true;onTriggered:tests.run()}
 TestCase {
  id:tests
  name:"AlvariumGreetdController"
  when:false
  function run() {
   init();test_prompts_and_launch();
   init();test_cancel_and_switch();
   init();test_failure_and_retry();
   init();test_unavailable_or_missing_session();
   console.log("ALVARIUM_GREETD_AUTH_PASS");Qt.quit();
  }
  function init() {
   controller.active=false;controller.canceling=false;controller.awaitingResponse=false;controller.launching=false;controller.pendingUser="";
   service.state=GreetdState.Inactive;service.available=true;service.creates=0;service.responses=0;service.cancels=0;service.launches=0;
   controller.command=["/usr/bin/dbus-run-session","--","/usr/bin/start-hyprland"];
   promptSpy.clear();failureSpy.clear();
  }
  function test_prompts_and_launch() {
   controller.begin("jordan");compare(service.user,"jordan");compare(service.responses,0);
   service.authMessage("Password:",false,true,false);compare(promptSpy.count,1);verify(controller.awaitingResponse);
   controller.respond("dummy");compare(service.responses,1);verify(!controller.awaitingResponse);
   controller.respond("duplicate");compare(service.responses,1);
   service.authMessage("Verification code:",false,true,true);compare(promptSpy.count,2);
   compare(promptSpy.signalArguments[1][1],true);controller.respond("dummy-code");compare(service.responses,2);
   service.state=GreetdState.ReadyToLaunch;service.readyToLaunch();compare(service.launches,1);verify(controller.launching);
   service.readyToLaunch();compare(service.launches,1);
  }
  function test_cancel_and_switch() {
   controller.begin("jordan");controller.begin("riley");compare(service.cancels,1);compare(service.user,"riley");compare(service.creates,2);
   controller.cancel();verify(!controller.active);compare(service.state,GreetdState.Inactive);
   service.authMessage("late prompt",false,true,false);compare(promptSpy.count,0);
   service.readyToLaunch();compare(service.launches,0);
  }
  function test_failure_and_retry() {
   controller.begin("jordan");service.state=GreetdState.Inactive;service.authFailure("Wrong password");
   compare(failureSpy.count,1);compare(failureSpy.signalArguments[0][1],true);verify(!controller.active);
   controller.begin("jordan");compare(service.creates,2);service.error("Connection failed");
   compare(failureSpy.count,2);compare(failureSpy.signalArguments[1][1],false);
  }
  function test_unavailable_or_missing_session() {
   service.available=false;controller.begin("jordan");compare(service.creates,0);compare(failureSpy.count,1);
   service.available=true;controller.command=[];controller.begin("jordan");service.state=GreetdState.ReadyToLaunch;service.readyToLaunch();
   compare(service.launches,0);verify(!controller.active);
  }
 }
}

}
