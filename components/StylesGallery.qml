pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import ".."
import "../ColorRoles.js" as Roles
import "../modules/bar" as Bar

ColumnLayout {
    id: root
    spacing: Spacing.space300
    readonly property var typeNames: ["display-large","display-medium","display-small","headline-large","headline-medium","headline-small","title-large","title-medium","title-small","body-large","body-medium","body-small","label-large","label-medium","label-small"]
    readonly property var corners: ["none","extraSmall","small","medium","large","largeIncreased","extraLarge","extraLargeIncreased","extraExtraLarge","full"]
    property bool motionTarget: false

    TypeText { text: "Color roles"; typescale: Typography.headline.small }
    TypeText { Layout.fillWidth:true; text:"Theme roles update with the shell. Ratios show each on-color against its paired fill; 3:1 is the role-pair minimum, 4.5:1 is the normal-text AA threshold."; wrapMode:Text.WordWrap; color:Theme.onSurfaceVariant }
    GridLayout {
        Layout.fillWidth:true
        columns: root.width >= Units.dp(700) ? 4 : 2
        rowSpacing:Spacing.space100; columnSpacing:Spacing.space100
        Repeater {
            model: Roles.pairs(Colors.scheme)
            delegate: Rectangle {
                required property var modelData
                Layout.fillWidth:true; Layout.preferredHeight:Units.dp(88)
                radius:Units.md.sys.shape.corner.medium
                color:Colors.scheme[modelData.background]
                Column {
                    anchors.fill:parent; anchors.margins:Spacing.space200; spacing:Spacing.space50
                    TypeText { text:modelData.background; typescale:Typography.label.large; color:Colors.scheme[modelData.foreground] }
                    TypeText { text:modelData.ratio.toFixed(2)+":1 · "+modelData.foreground; typescale:Typography.label.small; color:Colors.scheme[modelData.foreground] }
                }
            }
        }
    }
    TypeText { text:"Shape and spacing"; typescale:Typography.headline.small }
    Card {
        Layout.fillWidth:true
        Flow {
            Layout.fillWidth:true;  spacing:Spacing.space200
            Repeater {
                model:root.corners
                delegate:Column {
                    required property string modelData
                    spacing:Spacing.space100
                    Rectangle { width:Units.dp(88);height:Units.dp(64);radius:parent.modelData==="full" ? Units.fullRadius(width,height) : Units.md.sys.shape.corner[parent.modelData];color:Theme.primaryContainer }
                    TypeText { text:parent.modelData; typescale:Typography.label.small }
                }
            }
        }
        Flow {
            Layout.fillWidth:true;spacing:Spacing.space200
            Repeater {
                model:["extraSmallTop","largeTop","largeStart","largeEnd","extraLargeTop"]
                delegate:Column {
                    required property string modelData
                    spacing:Spacing.space100
                    Rectangle {
                        width:Units.dp(88);height:Units.dp(64);color:Theme.tertiaryContainer
                        readonly property var corners: ShapeStyle.corners(parent.modelData,width,height)
                        topLeftRadius:corners.topLeft;topRightRadius:corners.topRight
                        bottomLeftRadius:corners.bottomLeft;bottomRightRadius:corners.bottomRight
                    }
                    TypeText {text:parent.modelData;typescale:Typography.label.small}
                }
            }
        }
        TypeText { text:"Nested corners: inner radius = max(0, outer radius − padding)."; Layout.fillWidth:true; wrapMode:Text.WordWrap }
        Flow {
            Layout.fillWidth:true;  spacing:Spacing.space200
            Repeater {
                model:[2,4,6,8,10,16,24,32,40,48,56,64,72]
                delegate:Column {
                    required property int modelData
                    spacing:Spacing.space100
                    Rectangle {width:Units.dp(parent.modelData);height:Units.dp(8);color:Theme.primary}
                    TypeText {text:parent.modelData+"dp";typescale:Typography.label.small}
                }
            }
        }
    }
    TypeText { text:"Typography"; typescale:Typography.headline.small }
    TypeText { Layout.fillWidth:true; text:"Google Sans Flex is Alvarium’s brand and plain typeface. Each specimen applies the token’s line height as well as size, weight, tracking and variable axes."; wrapMode:Text.WordWrap; color:Theme.onSurfaceVariant }
    Card {
        Layout.fillWidth:true
        Repeater {
            model:root.typeNames
            delegate:ColumnLayout {
                required property string modelData
                Layout.fillWidth:true; spacing:Spacing.space50
                TypeText {text:parent.modelData;typescale:Typography.label.small;color:Theme.onSurfaceVariant}
                Flow {
                    Layout.fillWidth:true;spacing:Spacing.space300
                    TypeText {text:"Alvarium Aa";typescale:Typography.md.sys.typescale[parent.parent.modelData]}
                    TypeText {text:"Alvarium Aa";typescale:Typography.md.sys.typescale.emphasized[parent.parent.modelData]}
                }
            }
        }
    }
    TypeText {text:"Elevation";typescale:Typography.headline.small}
    TypeText {Layout.fillWidth:true;text:"Levels describe stacking and shadow geometry. Surface container roles provide tonal hierarchy; no surface-tint overlay is applied.";wrapMode:Text.WordWrap;color:Theme.onSurfaceVariant}
    Flow {
        Layout.fillWidth:true;spacing:Spacing.space300
        Repeater {
            model:6
            delegate:Rectangle {
                required property int index
                width:Units.dp(132);height:Units.dp(88);radius:Units.md.sys.shape.corner.medium;color:ElevationStyle.container(index)
                Bar.SurfaceElevation {anchors.fill:parent;z:-1;level:parent.index;radius:parent.radius}
                TypeText {anchors.centerIn:parent;text:"Level "+parent.index+" · "+ElevationStyle.height(parent.index)/Units.scale+"dp";typescale:Typography.label.large}
            }
        }
    }
    TypeText {text:"Icons and interaction states";typescale:Typography.headline.small}
    Card {
        Layout.fillWidth:true
        Flow {
            Layout.fillWidth:true;spacing:Spacing.space300
            Repeater {
                model:[20,24,40,48]
                delegate:MaterialIcon {required property int modelData;icon:"favorite";iconSize:Units.dp(modelData);opticalSize:modelData;color:Theme.primary}
            }
        }
        TypeText {Layout.fillWidth:true;text:"Material Symbols Outlined · filled 1 · weight 400 · grade 0 · optical size 24 by default. Hover 8% · focus/press 10% · drag 16% · disabled content 38% / container 12%.";wrapMode:Text.WordWrap}
    }
    TypeText {text:"Motion";typescale:Typography.headline.small}
    Card {
        Layout.fillWidth:true
        RowLayout {
            Layout.fillWidth:true
            Button {text:"Replay";onClicked:root.motionTarget=!root.motionTarget}
            Switch {text:"Reduce motion";checked:Motion.reducedMotion;onToggled:Motion.reducedMotion=checked}
        }
        TypeText {Layout.fillWidth:true;text:"Standard spatial spring (existing default) and expressive spatial spring. Effects use critically damped motion; direct dragging stays attached to input.";wrapMode:Text.WordWrap}
        Repeater {
            model:[{name:"Standard",spring:Motion.standard.defaultSpatial},{name:"Expressive",spring:Motion.expressive.defaultSpatial}]
            delegate:ColumnLayout {
                required property var modelData
                Layout.fillWidth:true
                TypeText {text:parent.modelData.name+" · ζ="+parent.modelData.spring.damping+" · k="+parent.modelData.spring.stiffness;typescale:Typography.label.medium}
                Item {
                    Layout.fillWidth:true;implicitHeight:Units.dp(48)
                    Rectangle {
                        width:Units.dp(40);height:width;radius:Units.fullRadius(width,height);color:Theme.primary
                        x:root.motionTarget ? Math.max(0,parent.width-width) : 0
                        Behavior on x {enabled:!Motion.reducedMotion;SpringAnimation {spring:Motion.qtSpring(modelData.spring.stiffness);damping:modelData.spring.damping}}
                    }
                }
            }
        }
    }
}
