pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."
ColumnLayout {
    id:root
    property var picker:null
    property int year:2026
    property int month:0
    spacing:0
    function focusDate(date) { for(let i=0;i<42;i++){const item=cells.itemAt(i);if(item && picker.serial(item.dateValue)===picker.serial(date)){item.forceActiveFocus();return;}} }
    TypeText { Layout.fillWidth:true;Layout.preferredHeight:Units.dp(40);text:Qt.formatDate(new Date(root.year,root.month,1),"MMMM yyyy");typescale: Typography.title.small;color:Theme.onSurface;verticalAlignment:Text.AlignVCenter }
    GridLayout {
        Layout.fillWidth:true;columns:7;rowSpacing:0;columnSpacing:0
        Repeater {id:cells;model:42
            delegate:Controls.AbstractButton {
                id:day;required property int index
                readonly property date dateValue:new Date(root.year,root.month,1-((new Date(root.year,root.month,1).getDay()-root.picker.firstDayOfWeek+7)%7)+index)
                readonly property bool inMonth:dateValue.getMonth()===root.month
                readonly property bool selected:root.picker.serial(dateValue)===root.picker.serial(root.picker.draftDate) || root.picker.serial(dateValue)===root.picker.serial(root.picker.draftEnd)
                readonly property bool inRange:root.picker.serial(dateValue)>root.picker.serial(root.picker.draftDate) && root.picker.serial(dateValue)<root.picker.serial(root.picker.draftEnd)
                Layout.fillWidth:true;Layout.preferredHeight:Units.dp(48)
                enabled:inMonth && root.picker.allowed(dateValue);opacity:inMonth ? 1 : 0;hoverEnabled:true
                Accessible.name:Qt.formatDate(dateValue,"dddd, MMMM d, yyyy");Accessible.selected:selected
                onClicked:root.picker.choose(dateValue)
                Keys.onPressed:event=>{const delta=event.key===Qt.Key_Right ? 1 : event.key===Qt.Key_Left ? -1 : event.key===Qt.Key_Down ? 7 : event.key===Qt.Key_Up ? -7 : 0;if(delta){const next=new Date(dateValue.getFullYear(),dateValue.getMonth(),dateValue.getDate()+delta);if(next.getMonth()===root.month)root.focusDate(next);else root.picker.focusRangeDate(next);event.accepted=true;}}
                background:Rectangle {color:day.inRange ? Theme.secondaryContainer : "transparent";Rectangle {anchors.centerIn:parent;width:Units.dp(40);height:width;radius:width/2;color:day.selected ? Theme.primary : (day.down || day.hovered || day.visualFocus ? Theme.secondaryContainer : "transparent");border.width:root.picker.serial(day.dateValue)===root.picker.serial(new Date()) ? Units.dp(1) : 0;border.color:Theme.primary
                    FocusRing {targetRadius:parent.radius;shown:day.visualFocus}}}
                contentItem:TypeText {text:day.dateValue.getDate();typescale: Typography.body.large;color:day.selected ? Theme.onPrimary : day.inRange ? Theme.onSecondaryContainer : Theme.onSurface;opacity:day.enabled ? 1 : 0.38;horizontalAlignment:Text.AlignHCenter;verticalAlignment:Text.AlignVCenter}
            }
        }
    }
}
