import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Effects
import QtQuick.Layouts
import "styles"

FocusScope {
 id: root
 width: Units.dp(1280); height: Units.dp(720); focus:true
 property var backend: null
 property var users: null
 property var sessions: null
 property string wallpaper: ""
 property string avatarSource: ""
 property color accent: Theme.primary
 property var keyboardState: typeof keyboard !== "undefined" ? keyboard : null
 property bool revealed: false
 property int sessionIndex: sessions && sessions.lastIndex>=0 ? sessions.lastIndex:0
 property bool busy: false
 property bool cancelWhileBusy: false
 property string authenticationPrompt: "Enter password"
 property bool responseVisible: false
 property real clockScale: 2
 // A Pixel clock style name from ClockFont.qml.
 property string clockStyle: "flex"
 // 0 slides the clock in from below; the lock screen animates it on entry.
 property real entranceProgress: 1
 // Start with the boot intro: the Plymouth splash just handed off to this greeter.
 property bool bootIntro: false
 property bool introPlayed: false
 // Shown at the bottom while the panel is closed, e.g. "Press any key to unlock".
 property string idleHint: ""
 property string idleHintSymbol: ""
 property string avatarShape: "circle"
 // Milliseconds per turn of a shaped avatar while the password is shown; 0 keeps it still.
 property real avatarSpinPeriod: 0
 property var passwordShapes: ["oval","triangle","diamond","pentagon","sunny","4-leaf-clover","flower"]
 signal accountSelected(string account)
 signal cancelRequested()
 // Any key press or click, for idle timers.
 signal activity()
 property string message: ""
 property bool messageIsError: false
 property string loginName: ""
 property string selectedDisplayName: ""
 property string selectedIcon: ""
 property date now: new Date()
 property real revealProgress: revealed ? 1:0
 property real passwordProgress: loginName ? 1:0
 readonly property bool compact: panel.width < Units.dp(640)
 // One account needs no picker: go straight to its password.
 // Shader effects (blur, shadows) need a hardware scene graph; skip them in software rendering.
 readonly property bool effects: GraphicsInfo.api!==GraphicsInfo.Software
 readonly property bool singleAccount: accountReader.count===1
 readonly property string sessionName: sessionReader.count>sessionIndex && sessionIndex>=0 ? sessionReader.objectAt(sessionIndex)?.name || "":""
 Material.theme: Theme.mode === "dark" ? Material.Dark:Material.Light
 Material.accent: Theme.primary
 Material.foreground: Theme.onSurface
 Material.background: Theme.surfaceContainerHigh
 Behavior on revealProgress { NumberAnimation { duration:Motion.duration(Motion.durationMedium4); easing.type:Easing.BezierSpline;easing.bezierCurve:Motion.easingEmphasizedDecelerate } }
 Behavior on passwordProgress {
  enabled:!Motion.reducedMotion
  SpringAnimation { spring:Motion.qtSpring(Motion.springSlowSpatialStiffness); damping:Motion.springSlowSpatialDamping/3; epsilon:0.0001 }
 }
 onMessageChanged: messageIsError=false
 onRevealedChanged: Qt.callLater(autoSelect)
 Component.onCompleted: Qt.callLater(autoSelect)
 function focusPassword() { password.forceActiveFocus(); }
 function reveal() { revealed=true; autoSelect(); if(loginName) password.forceActiveFocus(); else userList.forceActiveFocus(); }
 function autoSelect() {
  if(!revealed || loginName || busy || !singleAccount)return;
  const account=accountReader.objectAt(0);
  if(account)selectUser(account.name,account.realName,account.icon);
 }
 function selectUser(name,displayName,icon) {
  if(busy)return;
  password.clear();password.revealPassword=false;message="";
  selectedDisplayName=displayName || name;selectedIcon=icon || "";loginName=name;
  password.forceActiveFocus();accountSelected(name);
 }
 // Close the panel and forget the typed password.
 function dismiss() {
  if(busy && !cancelWhileBusy)return;
  password.clear();password.revealPassword=false;message="";revealed=false;
  if(!singleAccount)loginName="";
  root.forceActiveFocus();
 }
 function backToUsers() {
  if(busy && !cancelWhileBusy)return;
  cancelRequested();if(cancelWhileBusy)busy=false;password.clear();password.revealPassword=false;message="";loginName="";
  userList.forceActiveFocus();
 }
 function showError(text) {
  message=text;messageIsError=true;
  if(!Motion.reducedMotion)shakeAnimation.restart();
 }
 function submit() {
  if(busy || !loginName || !password.text || sessionIndex<0)return;
  busy=true;message="Signing in…";
  backend.login(loginName,password.text,sessionIndex);
  password.clear();password.revealPassword=false;
 }
 Connections {
  target:root.backend
  function onLoginFailed() { root.busy=false;root.showError("Couldn’t sign in. Please try again.");password.clear();password.forceActiveFocus(); }
  function onLoginSucceeded() { password.clear();root.message="Welcome back"; }
 }
 // Read account and session roles without depending on the delegate tree.
 Instantiator { id:accountReader; model:root.users; delegate:QtObject { required property var model; readonly property string name:model.name || ""; readonly property string realName:model.realName || ""; readonly property string icon:model.icon || "" }
  onObjectAdded: Qt.callLater(root.autoSelect) }
 Instantiator { id:sessionReader; model:root.sessions; delegate:QtObject { required property var model; readonly property string name:model.name || "" } }
 Timer { interval:60000;running:true;repeat:true;onTriggered:root.now=new Date() }
 onActivity: if(introLoader.item)introLoader.item.skip()
 Keys.onPressed:event=>{
  root.activity();
  if(event.key===Qt.Key_Escape && (!root.busy || root.cancelWhileBusy)) {
   if(root.loginName && !root.singleAccount)root.backToUsers();
   else root.dismiss();
   event.accepted=true;
  } else if(!root.revealed) {
   root.reveal();
   // The key that opens the panel is the first character of the password.
   if(root.loginName && event.text.length>0 && event.text>=" " && event.key!==Qt.Key_Space)password.insert(password.cursorPosition,event.text);
   event.accepted=true;
  }
 }
 Rectangle { anchors.fill:parent;color:Theme.surface }
 // Wallpaper and clock form one backdrop that blurs as the panel opens.
 Item {
  anchors.fill:parent
  layer.enabled:root.effects && root.revealProgress>0
  layer.effect:MultiEffect { blurEnabled:true;blurMax:Units.dp(32);blur:0.65*root.revealProgress }
  Image { anchors.fill:parent;source:root.wallpaper;fillMode:Image.PreserveAspectCrop;asynchronous:true }
  Column {
   id:clock
   anchors.centerIn:parent
   anchors.verticalCenterOffset:-Units.dp(24)
   readonly property real entrance:Math.max(0,Math.min(1,root.entranceProgress))
   opacity:entrance*(1-root.revealProgress);visible:opacity>0
   transform:Translate {y:Units.dp(70)*(1-root.entranceProgress)-Units.dp(48)*root.revealProgress}
   LoginClock {id:clockFace;objectName:"loginClock";anchors.horizontalCenter:parent.horizontalCenter;date:root.now;sizeScale:root.clockScale;clockStyle:root.clockStyle;effects:root.effects;onLight:clockTone.light}
   Text { objectName:"loginDate";anchors.horizontalCenter:parent.horizontalCenter;text:Qt.formatDateTime(root.now,"dddd, d MMMM");font:Typography.title.large.font;color:clockFace.ink;topPadding:Spacing.space300
    layer.enabled:root.effects
    layer.effect:MultiEffect { shadowEnabled:true;shadowColor:clockFace.shadowInk;shadowOpacity:clockFace.shadowStrength;shadowBlur:1;blurMax:Units.dp(24);shadowVerticalOffset:Units.dp(2) } }
  }
  // Dark clock ink when the wallpaper behind the clock is light.
  WallpaperTone {
   id:clockTone;objectName:"clockTone"
   source:root.wallpaper;sceneWidth:root.width;sceneHeight:root.height
   region:root.width>0 && root.height>0 ? Qt.rect(clock.x/root.width,clock.y/root.height,clock.width/root.width,clock.height/root.height):Qt.rect(0.3,0.25,0.4,0.5)
  }
 }
 Rectangle { anchors.fill:parent;color:Theme.scrim;opacity:0.085+0.3*root.revealProgress }
 MouseArea { anchors.fill:parent;onClicked:{root.activity();root.reveal();} }
 Row {
  anchors.horizontalCenter:parent.horizontalCenter;anchors.bottom:parent.bottom;anchors.bottomMargin:Spacing.space400
  spacing:Spacing.space100
  opacity:1-root.revealProgress;visible:root.idleHint!=="" && opacity>0
  Text {visible:root.idleHintSymbol!=="";text:root.idleHintSymbol;font.family:symbols.name;font.pixelSize:Units.dp(20);color:"white";anchors.verticalCenter:parent.verticalCenter}
  Text {text:root.idleHint;font:Typography.label.large.font;color:"white";anchors.verticalCenter:parent.verticalCenter}
 }
 RectangularShadow {
  anchors.fill:panel;radius:panel.radius;blur:Units.dp(32);offset.y:Units.dp(8)
  color:Qt.alpha(Theme.shadow,0.4);opacity:panel.opacity;visible:root.effects && panel.visible
  transform:Translate {y:panel.slide}
 }
 Rectangle {
  id:panel
  anchors.centerIn:parent
  width:Math.min(Units.dp(1382),root.width-Units.dp(64))
  height:Math.min(Units.dp(776),root.height-Units.dp(160))
  radius:Units.md.sys.shape.corner.extraLarge
  color:Qt.alpha(Theme.surfaceContainerHigh,0.88)
  border.width:Units.dp(1);border.color:Qt.alpha(Theme.outlineVariant,0.6)
  opacity:root.revealProgress
  visible:opacity>0
  readonly property real slide:Units.dp(70)*(1-root.revealProgress)
  transform:Translate {y:panel.slide}
  MouseArea { anchors.fill:parent }
  ListView {
   id:userList
   anchors.centerIn:parent
   width:Math.min(contentWidth,parent.width-Spacing.space800)
   height:Units.dp(290);orientation:ListView.Horizontal;spacing:Spacing.space500
   clip:true;model:root.users;visible:!root.loginName;enabled:!root.busy
   currentIndex:root.users && root.users.lastIndex>=0 ? root.users.lastIndex:0
   boundsBehavior:Flickable.StopAtBounds
   highlightMoveDuration:Motion.duration(Motion.durationMedium2)
   delegate:AbstractButton {
    id:tile
    required property int index
    required property var model
    width:Math.max(Units.dp(190),nameLabel.implicitWidth+Spacing.space600)+Spacing.space400;height:Units.dp(280)
    objectName:"loginUserTile"
    hoverEnabled:true
    readonly property string accountName:model.name || ""
    readonly property string displayName:model.realName || accountName
    readonly property string accountIcon:model.icon || ""
    Accessible.name:displayName
    onClicked:{userList.currentIndex=index;root.selectUser(accountName,displayName,accountIcon);}
    background:Rectangle {radius:Units.md.sys.shape.corner.extraLarge;color:Qt.alpha(Theme.onSurface,StateLayer.opacityFor(tile.enabled,tile.down,tile.visualFocus || (userList.activeFocus&&userList.currentIndex===tile.index&&userList.count>1),tile.hovered))
     LoginFocusRing {anchors.margins:0;targetRadius:parent.radius;shown:tile.visualFocus || (userList.activeFocus&&userList.currentIndex===tile.index&&userList.count>1)}}
    contentItem:Column {
     topPadding:Spacing.space150
     spacing:Spacing.space300
     UserAvatar {objectName:"loginUserAvatar";anchors.horizontalCenter:parent.horizontalCenter;width:Units.dp(190);height:width;imageSource:tile.accountIcon;displayName:tile.displayName;restShape:root.avatarShape;hoverActive:tile.hovered && !root.loginName}
     Rectangle {
      anchors.horizontalCenter:parent.horizontalCenter
      width:nameLabel.implicitWidth+Spacing.space600;height:Units.dp(56);radius:height/2;color:Theme.surfaceContainerLowest
      Text {id:nameLabel;anchors.centerIn:parent;text:tile.displayName;font:Typography.label.large.font;color:Theme.onSurface}
     }
    }
    Keys.onRightPressed:userList.incrementCurrentIndex()
    Keys.onLeftPressed:userList.decrementCurrentIndex()
   }
   Keys.onReturnPressed:{const tile=itemAtIndex(currentIndex);if(tile)tile.clicked();}
   Keys.onEnterPressed:{const tile=itemAtIndex(currentIndex);if(tile)tile.clicked();}
   Keys.onRightPressed:incrementCurrentIndex()
   Keys.onLeftPressed:decrementCurrentIndex()
  }
  Item {
   anchors.fill:parent
   opacity:Math.max(0,Math.min(1,root.passwordProgress))
   visible:root.loginName!=="" || root.passwordProgress>0.001
   enabled:root.loginName!=="" && !root.busy
   transform:Translate {y:Units.dp(70)*(1-root.passwordProgress)}
   Column {
    id:profile
    width:root.compact ? parent.width-Spacing.space600:parent.width/2
    x:root.compact ? (parent.width-width)/2:0
    y:root.compact ? Spacing.space300:(parent.height-height)/2
    spacing:Spacing.space300
    UserAvatar {objectName:"profileAvatar";anchors.horizontalCenter:parent.horizontalCenter;width:root.compact ? Units.dp(120):Units.dp(190);height:width;imageSource:root.selectedIcon;displayName:root.selectedDisplayName
     restShape:root.avatarShape;activeShape:root.avatarShape;spinning:root.avatarSpinPeriod>0 && root.revealed;spinPeriod:root.avatarSpinPeriod}
    Rectangle {
     anchors.horizontalCenter:parent.horizontalCenter
     width:userLabel.implicitWidth+Spacing.space600;height:Units.dp(52);radius:height/2;color:Theme.surfaceContainerLowest
     Text {id:userLabel;anchors.centerIn:parent;text:root.selectedDisplayName;font:Typography.label.large.font;color:Theme.onSurface}
    }
   }
   Column {
    id:passwordColumn
    width:Math.min(Units.dp(320),parent.width-Spacing.space600)
    x:root.compact ? (parent.width-width)/2:parent.width*0.75-width/2
    y:root.compact ? profile.y+profile.height+Spacing.space300:(parent.height-height)/2
    spacing:Spacing.space300
    Text {width:parent.width;horizontalAlignment:Text.AlignHCenter;wrapMode:Text.Wrap;text:root.authenticationPrompt;font:Typography.title.large.font;color:Theme.onSurface;bottomPadding:Spacing.space100}
    ShapePasswordField {
     id:password
     objectName:"password"
     property bool revealPassword:false
     width:parent.width;height:Units.dp(56)
     font:Typography.body.large.font;textColor:Theme.onSurface
     highlightColor:Theme.primary;highlightTextColor:Theme.onPrimary;dotColor:Theme.primary
     unitScale:Units.scale;passwordShapes:root.passwordShapes
     Keys.onPressed:root.activity()
     leftPadding:Units.dp(20);rightPadding:Units.dp(52)
     echoMode:revealPassword || root.responseVisible ? TextInput.Normal:TextInput.Password
     onEnabledChanged: if (enabled && root.loginName) forceActiveFocus()
     onTextChanged: if (text.length && root.messageIsError) root.message=""
     Accessible.name:root.authenticationPrompt
     onAccepted:root.submit()
     transform:Translate {id:shake}
     background:Rectangle {radius:height/2;color:Theme.surfaceContainerLowest;border.width:Units.dp(2)
      border.color:root.messageIsError ? Theme.error:password.activeFocus ? Theme.primary:Theme.outline}
     LoginIconButton {
      anchors.right:parent.right;anchors.rightMargin:Units.dp(4);anchors.verticalCenter:parent.verticalCenter
      fontFamily:symbols.name;symbol:password.revealPassword ? "visibility_off":"visibility"
      Accessible.name:password.revealPassword ? "Hide password":"Show password"
      onClicked:{password.revealPassword=!password.revealPassword;password.forceActiveFocus();}
     }
    }
    // Status and errors sit directly under the field they refer to.
    Row {
     objectName:"loginMessage"
     anchors.horizontalCenter:parent.horizontalCenter
     spacing:Spacing.space100
     visible:root.message.length>0
     Text {visible:root.messageIsError;text:"error";font.family:symbols.name;font.pixelSize:Units.dp(20);color:Theme.error;anchors.verticalCenter:parent.verticalCenter}
     Text {width:Math.min(implicitWidth,passwordColumn.width-Units.dp(28));wrapMode:Text.Wrap;text:root.message;font:Typography.body.medium.font;color:root.messageIsError ? Theme.error:Theme.onSurfaceVariant;Accessible.role:Accessible.StaticText;anchors.verticalCenter:parent.verticalCenter}
    }
    Row {
     anchors.horizontalCenter:parent.horizontalCenter
     spacing:Spacing.space100
     visible:!!root.keyboardState&&root.keyboardState.capsLock
     Text {text:"keyboard_capslock";font.family:symbols.name;font.pixelSize:Units.dp(20);color:Theme.onSurfaceVariant;anchors.verticalCenter:parent.verticalCenter}
     Text {text:"Caps Lock is on";font:Typography.label.large.font;color:Theme.onSurfaceVariant;anchors.verticalCenter:parent.verticalCenter}
    }
    LoginButton {objectName:"signIn";width:parent.width;text:root.busy ? "Signing in…":"Sign in";enabled:!root.busy&&password.text.length>0&&root.sessionIndex>=0;onClicked:root.submit()}
    AbstractButton {
     id:sessionButton
     objectName:"sessionChoice"
     anchors.horizontalCenter:parent.horizontalCenter
     visible:sessionReader.count>0
     enabled:!root.busy && sessionReader.count>1
     hoverEnabled:true
     implicitHeight:Units.dp(40);implicitWidth:sessionRow.implicitWidth+Spacing.space400
     Accessible.name:"Desktop session: "+root.sessionName
     onClicked:sessionMenu.open()
     background:Rectangle {radius:height/2;color:Qt.alpha(Theme.onSurface,StateLayer.opacityFor(sessionButton.enabled,sessionButton.down,sessionButton.visualFocus,sessionButton.hovered));border.width:Units.dp(1);border.color:Theme.outlineVariant
      LoginFocusRing {targetRadius:parent.radius;shown:sessionButton.visualFocus}}
     contentItem:Item { Row {
      id:sessionRow;anchors.centerIn:parent;spacing:Spacing.space100
      Text {text:"desktop_windows";font.family:symbols.name;font.pixelSize:Units.dp(18);color:Theme.onSurfaceVariant;anchors.verticalCenter:parent.verticalCenter}
      Text {text:root.sessionName;font:Typography.label.large.font;color:Theme.onSurfaceVariant;anchors.verticalCenter:parent.verticalCenter}
      Text {visible:sessionButton.enabled;text:"expand_more";font.family:symbols.name;font.pixelSize:Units.dp(18);color:Theme.onSurfaceVariant;anchors.verticalCenter:parent.verticalCenter}
     } }
     Menu {
      id:sessionMenu
      y:sessionButton.height+Spacing.space50
      x:(sessionButton.width-width)/2
      topPadding:Spacing.space100;bottomPadding:Spacing.space100
      background:Rectangle {implicitWidth:Units.dp(280);radius:Units.md.sys.shape.corner.large;color:Theme.surfaceContainer}
      Instantiator {
       model:root.sessions
       delegate:MenuItem {
        id:sessionItem
        required property int index
        required property var model
        readonly property bool current:index===root.sessionIndex
        text:model.name || ""
        implicitHeight:Units.dp(48)
        leftPadding:Spacing.space200;rightPadding:Spacing.space300
        Accessible.checked:current
        onTriggered:root.sessionIndex=index
        contentItem:Row {
         spacing:Spacing.space150
         Text {width:Units.dp(20);text:sessionItem.current ? "check":"";font.family:symbols.name;font.pixelSize:Units.dp(20);color:Theme.primary;anchors.verticalCenter:parent.verticalCenter}
         Text {text:sessionItem.text;font:Typography.label.large.font;color:sessionItem.current ? Theme.primary:Theme.onSurface;anchors.verticalCenter:parent.verticalCenter}
        }
        background:Rectangle {color:Qt.alpha(Theme.onSurface,StateLayer.opacityFor(sessionItem.enabled,sessionItem.down,sessionItem.visualFocus,sessionItem.highlighted || sessionItem.hovered))}
       }
       onObjectAdded:(index,item)=>sessionMenu.insertItem(index,item)
       onObjectRemoved:(index,item)=>sessionMenu.removeItem(item)
      }
     }
    }
   }
  }
  LoginIconButton {objectName:"back";anchors.left:parent.left;anchors.top:parent.top;anchors.margins:Spacing.space300;fontFamily:symbols.name;symbol:"arrow_back"
   Accessible.name:root.singleAccount ? "Back":"Choose another account"
   visible:!!root.loginName;enabled:!root.busy || root.cancelWhileBusy;onClicked:root.singleAccount ? root.dismiss():root.backToUsers()}
 }
 SequentialAnimation {
  id:shakeAnimation
  NumberAnimation {target:shake;property:"x";to:-Units.dp(10);duration:50}
  NumberAnimation {target:shake;property:"x";to:Units.dp(10);duration:80}
  NumberAnimation {target:shake;property:"x";to:-Units.dp(6);duration:70}
  NumberAnimation {target:shake;property:"x";to:0;duration:60}
 }
 FontLoader {id:symbols;source:"../../assets/fonts/AlvariumSymbols-Filled400.ttf"}
 // Keyboard layout on the left, power actions on the right.
 AbstractButton {
  id:layoutButton
  anchors.left:parent.left;anchors.bottom:parent.bottom;anchors.margins:Spacing.space400
  readonly property var layouts:root.keyboardState && root.keyboardState.layouts ? root.keyboardState.layouts:[]
  readonly property var current:layouts.length ? layouts[Math.max(0,root.keyboardState.currentLayout)]:null
  visible:!!current
  hoverEnabled:true
  implicitHeight:Units.dp(48);implicitWidth:layoutRow.implicitWidth+Spacing.space400
  Accessible.name:"Keyboard layout: "+(current ? current.longName:"")
  ToolTip.visible:hovered && layouts.length>1;ToolTip.text:"Switch keyboard layout";ToolTip.delay:600
  onClicked:if(layouts.length>1)root.keyboardState.currentLayout=(root.keyboardState.currentLayout+1)%layouts.length
  background:Rectangle {radius:height/2;color:Qt.alpha(Theme.surfaceContainerHigh,0.88)
   Rectangle {anchors.fill:parent;radius:parent.radius;color:Theme.onSurface;opacity:StateLayer.opacityFor(layoutButton.enabled,layoutButton.down,layoutButton.visualFocus,layoutButton.hovered)}
   LoginFocusRing {targetRadius:parent.radius;shown:layoutButton.visualFocus}}
  contentItem:Item { Row {
   id:layoutRow;anchors.centerIn:parent;spacing:Spacing.space100
   Text {text:"keyboard";font.family:symbols.name;font.pixelSize:Units.dp(20);color:Theme.onSurfaceVariant;anchors.verticalCenter:parent.verticalCenter}
   Text {text:layoutButton.current ? String(layoutButton.current.shortName).toUpperCase():"";font:Typography.label.large.font;color:Theme.onSurface;anchors.verticalCenter:parent.verticalCenter}
  } }
 }
 Row {
  anchors.right:parent.right;anchors.bottom:parent.bottom;anchors.margins:Spacing.space400
  spacing:Spacing.space150
  LoginIconButton {tonal:true;fontFamily:symbols.name;symbol:"restart_alt";Accessible.name:"Restart";visible:!!root.backend && root.backend.canReboot;enabled:!root.busy;onClicked:{powerDialog.action="restart";powerDialog.open();}}
  LoginIconButton {tonal:true;fontFamily:symbols.name;symbol:"power_settings_new";Accessible.name:"Shut down";visible:!!root.backend && root.backend.canPowerOff;enabled:!root.busy;onClicked:{powerDialog.action="shut down";powerDialog.open();}}
 }
 // Stage 2 of the boot animation, above everything until its shapes have cleared.
 Loader {
  id:introLoader
  anchors.fill:parent
  active:root.bootIntro && !Motion.reducedMotion && !root.introPlayed
  source:"BootIntro.qml"
  onLoaded:item.start()
 }
 Connections { target:introLoader.item;function onFinishedChanged() { if(introLoader.item.finished)root.introPlayed=true; } }
 Binding { when:introLoader.status===Loader.Ready;target:root;property:"entranceProgress";value:introLoader.item ? introLoader.item.entrance:1 }
 Dialog {
  id:powerDialog
  objectName:"powerDialog"
  anchors.centerIn:parent
  property string action:""
  readonly property bool restart:action==="restart"
  modal:true;padding:Spacing.space300;topPadding:Spacing.space300
  background:Rectangle {radius:Units.md.sys.shape.corner.extraLarge;color:Theme.surfaceContainerHigh}
  contentItem:Column {
   width:Units.dp(312);spacing:Spacing.space200
   Text {anchors.horizontalCenter:parent.horizontalCenter;text:powerDialog.restart ? "restart_alt":"power_settings_new";font.family:symbols.name;font.pixelSize:Units.dp(24);color:Theme.secondary}
   Text {width:parent.width;horizontalAlignment:Text.AlignHCenter;text:powerDialog.restart ? "Restart now?":"Shut down now?";font:Typography.headline.small.font;color:Theme.onSurface}
   Text {width:parent.width;horizontalAlignment:Text.AlignHCenter;wrapMode:Text.Wrap;bottomPadding:Spacing.space200
    text:powerDialog.restart ? "The computer will restart.":"The computer will turn off.";font:Typography.body.medium.font;color:Theme.onSurfaceVariant}
   Row {
    anchors.right:parent.right;spacing:Spacing.space100
    LoginButton {text:"Cancel";tonal:true;onClicked:powerDialog.reject()}
    LoginButton {text:powerDialog.restart ? "Restart":"Shut down";onClicked:powerDialog.accept()}
   }
  }
  onAccepted:{if(restart)root.backend.reboot();else root.backend.powerOff();}
 }
}
