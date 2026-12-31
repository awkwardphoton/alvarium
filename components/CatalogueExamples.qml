pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."
import "." as UI
ColumnLayout {
    id:root
    property string page:""
    readonly property var pages:["checkbox","radio","datetime","dialogs","sheets","snackbar","tabs","toolbars","iconbuttons","fabs","splitbuttons","segmentedbuttons","navigationbar","navigationdrawer"]
    spacing:Units.dp(24)
    visible:pages.includes(page) || ["chips","textfields","lists","menus","sliders","cards"].includes(page)
    onPageChanged:feedback="Try the controls. Changes stay in this specimen."
    property string feedback:"Try the controls. Changes stay in this specimen."
    TypeText { Layout.fillWidth:true; text:root.feedback; typescale: Typography.body.medium; color:Theme.onSurfaceVariant; wrapMode:Text.Wrap }
    UI.Card { visible:root.page==="cards";Layout.fillWidth:true;label:"Interactive cards"
        RowLayout {spacing:Units.dp(8);Repeater {model:["elevated","filled","outlined"];UI.Card {required property string modelData;Layout.preferredWidth:Units.dp(200);Layout.preferredHeight:Units.dp(96);variant:modelData;interactive:true;label:modelData;onClicked:root.feedback="Activated "+modelData+" card"}}}
    }
    UI.Card { visible:root.page==="sliders";Layout.fillWidth:true;label:"Vertical orientation"
        RowLayout {spacing:Units.dp(40);Repeater {model:5;UI.Sliders {required property int index;size:index;orientation:Qt.Vertical;Layout.preferredHeight:Units.dp(240);value:0.6;insetIcon:index>=2 ? "volume_up" : "";showLabel:true;stopper:"both"}}}
    }
    UI.Card { visible:root.page==="lists";Layout.fillWidth:true;label:"Expansion and swipe actions"
        UI.Lists {Layout.fillWidth:true;UI.ListItem {text:"Expandable item";trailingIcon:expanded ? "expand_less" : "expand_more";expandedContent:TypeText {text:"Additional information";color:Theme.onSurfaceVariant;typescale: Typography.body.medium}} UI.ListItem {text:"Swipe this item";supportingText:"Swipe horizontally to emit an action";swipeEnabled:true;onSwiped:direction=>root.feedback="Swiped "+direction}}
    }
    UI.Card {visible:root.page==="menus";Layout.fillWidth:true;label:"Baseline menu compatibility"
        UI.Button {text:"Baseline menu";onClicked:baselineMenu.popup();UI.Menu {id:baselineMenu;variant:"baseline";UI.MenuItem {text:"Copy";leadingIcon:"content_copy"} UI.MenuItem {text:"Paste";leadingIcon:"content_paste"}}}
    }
    UI.Card { visible:root.page==="checkbox"; Layout.fillWidth:true; label:"Checkboxes select one or more items"
        RowLayout { spacing:Units.dp(24); UI.Checkbox {text:"Unchecked"} UI.Checkbox {text:"Checked";checked:true} UI.Checkbox {text:"Mixed";tristate:true;checkState:Qt.PartiallyChecked} }
        RowLayout { UI.Checkbox {text:"Error";error:true;checked:true} UI.Checkbox {text:"Disabled";enabled:false} UI.Checkbox {text:"Disabled checked";checked:true;enabled:false} }
    }
    UI.Card { visible:root.page==="radio"; Layout.fillWidth:true; label:"Radio buttons choose one option from a set"
        RowLayout { UI.RadioButton {text:"First";checked:true} UI.RadioButton {text:"Second"} UI.RadioButton {text:"Unavailable";enabled:false} }
    }
    UI.Card { visible:root.page==="datetime"; Layout.fillWidth:true; label:"Date pickers"
        TypeText { text:"Calendar, range, keyboard input and docked selection"; color:Theme.onSurfaceVariant; typescale: Typography.body.medium }
        Flow { Layout.fillWidth:true; spacing:Units.dp(8)
            UI.Button {text:"Calendar";onClicked:{calendar.variant="modal";calendar.view="days";calendar.range=false;calendar.open();}}
            UI.Button {text:"Date range";onClicked:{calendar.variant="modal";calendar.view="days";calendar.range=true;calendar.open();}}
            UI.Button {text:"Date input";onClicked:{calendar.variant="input";calendar.view="input";calendar.range=false;calendar.open();}}
            UI.Button {id:dockedAnchor;text:"Docked calendar";onClicked:{calendar.variant="docked";calendar.view="days";calendar.range=false;calendar.anchorItem=dockedAnchor;calendar.open();}}
        }
        UI.DatePicker {id:calendar;onAccepted:(start,end)=>root.feedback=Qt.formatDate(start,"yyyy-MM-dd")+(range ? " – "+Qt.formatDate(end,"yyyy-MM-dd") : "")}
    }
    UI.Card { visible:root.page==="datetime"; Layout.fillWidth:true; label:"Time pickers"
        Flow { Layout.fillWidth:true; spacing:Units.dp(8)
            UI.Button {text:"12-hour clock";onClicked:{clock.use24Hour=false;clock.mode="dial";clock.orientation=Qt.Vertical;clock.open();}}
            UI.Button {text:"24-hour clock";onClicked:{clock.use24Hour=true;clock.mode="dial";clock.orientation=Qt.Vertical;clock.open();}}
            UI.Button {text:"Keyboard input";onClicked:{clock.mode="input";clock.open();}}
            UI.Button {text:"Horizontal clock";onClicked:{clock.mode="dial";clock.orientation=Qt.Horizontal;clock.open();}}
        }
        UI.TimePicker {id:clock;onAccepted:(hour,minute)=>root.feedback=String(hour).padStart(2,"0")+":"+String(minute).padStart(2,"0")}
    }
    UI.Card { visible:root.page==="dialogs"; Layout.fillWidth:true; label:"Dialogs focus attention on a decision"
        RowLayout { UI.Button {text:"Basic dialog";onClicked:{basic.fullScreen=false;basic.open();}} UI.Button {text:"Full-screen dialog";onClicked:{basic.fullScreen=true;basic.open();}} }
        UI.Dialog { id:basic;title:"Save changes?";symbol:"save";supportingText:"This is a reusable modal dialog, with standard title, content and action spacing.";acceptText:"Save";onAccepted:root.feedback="Changes saved in the specimen";onRejected:root.feedback="Cancelled"; UI.TextField {Layout.fillWidth:true;label:"Name";text:"Example"} }
    }
    UI.Card { visible:root.page==="sheets"; Layout.fillWidth:true; label:"Sheets contain supplementary content"
        Flow { Layout.fillWidth:true; spacing:Units.dp(8); UI.Button {text:"Modal bottom sheet";onClicked:{bottom.modal=true;bottom.open();}} UI.Button {text:"Standard bottom sheet";onClicked:{bottom.modal=false;bottom.open();}} UI.Button {text:"Side sheet";onClicked:side.open()} }
        UI.BottomSheet {id:bottom; TypeText {text:"Bottom sheet";typescale: Typography.headline.small;color:Theme.onSurface} TypeText {Layout.fillWidth:true;text:"Drag the handle down, click outside or press Escape to dismiss.";wrapMode:Text.Wrap;typescale: Typography.body.medium;color:Theme.onSurfaceVariant} UI.Button {text:"Done";onClicked:bottom.close()} }
        UI.SideSheet {id:side;title:"Details"; UI.Lists {Layout.fillWidth:true;UI.ListItem {text:"Supplementary content";supportingText:"A sheet keeps the main task in context";leadingIcon:"info"}} }
    }
    UI.Card { visible:root.page==="snackbar"; Layout.fillWidth:true; label:"Snackbars show brief process updates"
        Flow {Layout.fillWidth:true;spacing:Units.dp(8); UI.Button {text:"Message";onClicked:snackbar.show("Changes saved")} UI.Button {text:"With action";onClicked:snackbar.show("Item moved to bin","Undo")} UI.Button {text:"Queue messages";onClicked:{snackbar.show("First queued message");snackbar.show("Second queued message","Open");}}}
        UI.Snackbar {id:snackbar;showClose:true;onActionTriggered:root.feedback="Snackbar action invoked"}
    }
    UI.Card { visible:root.page==="tabs"; Layout.fillWidth:true; label:"Tabs organize related content"
        UI.Tabs {Layout.fillWidth:true;tabs:[{text:"Overview",icon:"home"},{text:"Saved",icon:"favorite",badgeCount:8},{text:"Offline",icon:"cloud_off",enabled:false}];onActivated:index=>root.feedback="Primary tab "+(index+1)}
        UI.Tabs {Layout.fillWidth:true;variant:"secondary";tabs:[{text:"All"},{text:"Recent"},{text:"Shared"}];onActivated:index=>root.feedback="Secondary tab "+(index+1)}
        UI.Tabs {Layout.fillWidth:true;scrollable:true;tabs:[{text:"Scrollable one"},{text:"Scrollable two"},{text:"Scrollable three"},{text:"Scrollable four"},{text:"Scrollable five"}]}
    }
    UI.Card { visible:root.page==="toolbars"; Layout.fillWidth:true; label:"Toolbars group frequent actions"
        UI.Toolbar {Layout.fillWidth:true; UI.IconButton {symbol:"undo";variant:"standard"} UI.IconButton {symbol:"redo";variant:"standard"} UI.IconButton {symbol:"format_bold";variant:"standard";checkable:true} UI.IconButton {symbol:"format_italic";variant:"standard";checkable:true} }
        RowLayout {spacing:Units.dp(24)
            UI.Toolbar {variant:"floating";colorStyle:"vibrant";UI.IconButton {symbol:"edit";variant:"standard"} UI.IconButton {symbol:"brush";variant:"standard"} UI.IconButton {symbol:"palette";variant:"standard"} }
            UI.Toolbar {variant:"floating";orientation:Qt.Vertical;UI.IconButton {symbol:"crop";variant:"standard"} UI.IconButton {symbol:"rotate_right";variant:"standard"} }
        }
    }
    RowLayout {visible:root.page==="toolbars";Layout.alignment:Qt.AlignHCenter;spacing:Units.dp(8)
        UI.Toolbar {variant:"floating";UI.IconButton {symbol:"photo_camera";variant:"standard"} UI.IconButton {symbol:"image";variant:"standard"} UI.IconButton {symbol:"mic";variant:"standard"}}
        UI.FloatingActionButton {symbol:"add";accessibleName:"Add media"}
    }
    UI.Card { visible:root.page==="iconbuttons"; Layout.fillWidth:true; label:"Icon buttons · five sizes, four colors, three widths"
        Flickable {
            id:iconScroll
            Layout.fillWidth:true;Layout.minimumWidth:0
            Layout.preferredHeight:iconRows.implicitHeight+Units.dp(8)
            clip:true;contentWidth:iconRows.implicitWidth;contentHeight:height
            boundsBehavior:Flickable.StopAtBounds
            ColumnLayout {id:iconRows;spacing:Units.dp(8)
                Repeater {model:["standard","filled","tonal","outlined"]
                    delegate:RowLayout {id:styleRow;required property string modelData;spacing:Units.dp(16)
                        TypeText {text:styleRow.modelData;typescale: Typography.label.large;color:Theme.onSurface;Layout.preferredWidth:Units.dp(80)}
                        Repeater {model:5;UI.IconButton {required property int index;size:index;variant:styleRow.modelData;symbol:"favorite";checkable:true;accessibleName:"Favorite"}}
                    }
                }
            }
            UI.ScrollBar {flickable:iconScroll;orientation:"horizontal";anchors.bottom:parent.bottom}
        }

        RowLayout {UI.IconButton {symbol:"more_vert";widthStyle:"narrow"} UI.IconButton {symbol:"more_vert"} UI.IconButton {symbol:"more_vert";widthStyle:"wide"} UI.IconButton {symbol:"favorite";enabled:false} }
    }
    UI.Card {visible:root.page==="fabs";Layout.fillWidth:true;label:"Floating action buttons"
        RowLayout {spacing:Units.dp(24);Repeater {model:3;UI.FloatingActionButton {required property int index;size:index;symbol:"edit";accessibleName:"Compose"}}}
        RowLayout {spacing:Units.dp(16);Repeater {model:["primaryContainer","secondaryContainer","tertiaryContainer","primary","secondary","tertiary"];UI.FloatingActionButton {required property string modelData;colorStyle:modelData;symbol:"add";accessibleName:"Add"}}}
    }
    UI.Card {visible:root.page==="splitbuttons";Layout.fillWidth:true;label:"Split buttons offer related actions"
        Repeater {model:4;UI.SplitButton {required property int index;text:"Save";variant:["filled","tonal","outlined","elevated"][index];actions:[{text:"Save as…"},{text:"Save a copy"},{text:"Export"}];onClicked:root.feedback="Save action";onActionTriggered:index=>root.feedback="Related action "+index}}
    }
    UI.Card {visible:root.page==="segmentedbuttons";Layout.fillWidth:true;label:"Segmented buttons · baseline compatibility"
        TypeText {Layout.fillWidth:true;text:"Material Expressive recommends connected button groups for new interfaces.";wrapMode:Text.Wrap;typescale: Typography.body.medium;color:Theme.onSurfaceVariant}
        UI.SegmentedButton {Layout.fillWidth:true;segments:[{text:"Day"},{text:"Week"},{text:"Month"}]}
        UI.SegmentedButton {Layout.fillWidth:true;multiSelect:true;selectionRequired:false;segments:[{text:"Bold",icon:"format_bold"},{text:"Italic",icon:"format_italic"},{text:"Underline",icon:"format_underlined"}]}
    }
    UI.Card {visible:root.page==="navigationbar";Layout.fillWidth:true;label:"Flexible navigation bars"
        UI.NavigationBar {Layout.fillWidth:true;destinations:[{text:"Home",icon:"home"},{text:"Library",icon:"library_music",badgeCount:8},{text:"Saved",icon:"favorite"}];onActivated:(index,item)=>root.feedback=item.text}
        UI.NavigationBar {Layout.fillWidth:true;itemLayout:"horizontal";destinations:[{text:"Home",icon:"home"},{text:"Library",icon:"library_music"},{text:"Saved",icon:"favorite"}]}
    }
    UI.Card {visible:root.page==="navigationdrawer";Layout.fillWidth:true;label:"Navigation drawers"
        UI.NavigationDrawer {Layout.preferredHeight:Units.dp(300);title:"Mail";destinations:[{text:"Inbox",icon:"inbox",badge:"24"},{text:"Sent",icon:"send"},{text:"Drafts",icon:"drafts"}]}
        UI.Button {text:"Open modal drawer";onClicked:modalDrawer.open()}
        UI.ModalNavigationDrawer {id:modalDrawer;title:"Mail";destinations:[{text:"Inbox",icon:"inbox"},{text:"Sent",icon:"send"},{text:"Drafts",icon:"drafts"}]}
    }
    UI.Card {visible:root.page==="chips";Layout.fillWidth:true;label:"Assist, filter, input and suggestion chips"
        Flow {Layout.fillWidth:true;spacing:Units.dp(8);UI.Chip {text:"Assist";symbol:"event"} UI.Chip {text:"Filter";variant:"filter"} UI.Chip {text:"Selected";variant:"filter";checked:true} UI.Chip {id:inputChip;text:"Recipient";variant:"input";onRemoved:{visible=false;root.feedback="Input chip removed";}} UI.Chip {text:"Suggestion";variant:"suggestion"} UI.Chip {text:"Elevated";elevated:true} UI.Chip {text:"Disabled";enabled:false} }
    }
    UI.Card {visible:root.page==="textfields";Layout.fillWidth:true;label:"Filled and outlined fields"
        UI.TextField {Layout.fillWidth:true;variant:"filled";label:"Filled field";supportingText:"Supporting text";leadingIcon:"person"}
        UI.TextField {Layout.fillWidth:true;label:"Outlined field";maximumCharacters:40;supportingText:"Includes a character counter"}
        UI.TextField {Layout.fillWidth:true;label:"Invalid field";text:"Invalid value";error:true;supportingText:"Explain how to correct the value"}
    }
}
