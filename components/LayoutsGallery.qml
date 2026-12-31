pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import ".."
import "." as UI

ColumnLayout {
    id:root
    spacing:Spacing.space300
    property bool rtl:false
    property bool rulers:false
    property int exampleWidth:1000
    TypeText { text:"Adaptive layouts";typescale:Typography.headline.medium }
    TypeText { Layout.fillWidth:true;text:"Resize the specimens to explore window breakpoints, persistent panes, reading order and supporting content. Width classes describe the app window, not the monitor.";wrapMode:Text.WordWrap }
    Flow {
        Layout.fillWidth:true;spacing:Spacing.space100
        Repeater {
            model:[400,700,1000,1400,1800]
            delegate:Button { required property int modelData;text:String(modelData)+"dp";onClicked:root.exampleWidth=modelData }
        }
        Button { text:root.rtl?"RTL":"LTR";onClicked:root.rtl=!root.rtl }
        Button { text:root.rulers?"Hide rulers":"Show rulers";onClicked:root.rulers=!root.rulers }
    }
    TypeText { text:LayoutTokens.widthClass(Units.dp(root.exampleWidth))+" · "+root.exampleWidth+"dp specimen (scaled to fit)";typescale:Typography.label.large }
    TypeText { text:"List–detail";typescale:Typography.title.large }
    Item {
        Layout.fillWidth:true;Layout.preferredHeight:Units.dp(340)*Math.min(1,width/Units.dp(root.exampleWidth))
        ListDetailScaffold {
            id:listExample
            width:Units.dp(root.exampleWidth);height:Units.dp(340);scale:Math.min(1,parent.width/width);transformOrigin:Item.TopLeft
            resizable:true;listPaneWidth:Units.dp(360);listTitle:"Library";detailTitle:"Selected item"
            mirrored:root.rtl
            listContent:LayoutPane {
                anchors.fill:parent
                Column {
                    anchors.fill:parent;spacing:Spacing.space100
                    Repeater { model:3;delegate:Button { required property int index;text:"Item "+(index+1);onClicked: { detailLabel.text=text;listExample.showDetail(); } } }
                }
            }
            detailContent:LayoutPane { anchors.fill:parent;color:Theme.secondaryContainer;TypeText { id:detailLabel;anchors.centerIn:parent;text:"Select an item";typescale:Typography.title.medium } }
        }
    }
    TypeText { text:"Supporting pane";typescale:Typography.title.large }
    Item {
        Layout.fillWidth:true;Layout.preferredHeight:Units.dp(420)*Math.min(1,width/Units.dp(root.exampleWidth))
        SupportingPaneScaffold {
            width:Units.dp(root.exampleWidth);height:Units.dp(420);scale:Math.min(1,parent.width/width);transformOrigin:Item.TopLeft;mirrored:root.rtl
            LayoutRulers { anchors.fill:parent;visible:root.rulers;z:3 }
            extraVisible:true
            mainContent:LayoutPane { anchors.fill:parent;TypeText { anchors.centerIn:parent;text:"Primary content";typescale:Typography.title.large } }
            supportingContent:LayoutPane { anchors.fill:parent;color:Theme.secondaryContainer;TypeText { anchors.centerIn:parent;text:"Related content";typescale:Typography.title.medium } }
            extraContent:LayoutPane { anchors.fill:parent;color:Theme.tertiaryContainer;TypeText { anchors.centerIn:parent;text:"Optional third pane";typescale:Typography.title.medium } }
        }
    }
    TypeText { text:"Feed";typescale:Typography.title.large }
    FeedLayout {
        Layout.fillWidth:true;mirrored:root.rtl
        Repeater {
            model:6
            delegate:LayoutPane {
                required property int index
                Layout.fillWidth:true;Layout.preferredHeight:Units.dp(120)
                TypeText { anchors.centerIn:parent;text:"Card "+(parent.parent.index+1);typescale:Typography.title.medium }
            }
        }
    }

    TypeText { text:"Window regions";typescale:Typography.title.large }
    LayoutScaffold {
        Layout.fillWidth:true;Layout.preferredHeight:Units.dp(240);mirrored:root.rtl
        topBar:Component { AppBar { title:"Top bar";leadingIcon:"menu" } }
        leadingRail:Component { Rectangle { implicitWidth:Units.dp(80);color:Theme.secondaryContainer;TypeText { anchors.centerIn:parent;text:"Rail";typescale:Typography.label.large } } }
        LayoutPane { anchors.fill:parent;TypeText { anchors.centerIn:parent;text:"Flexible pane / content ruler";typescale:Typography.title.medium } }
    }
}
