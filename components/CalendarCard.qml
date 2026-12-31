pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."

Card {
    id:root
    variant:"elevated"
    baseElevation:ElevationStyle.floatingSurfaceLevel
    property date today:new Date()
    property date selectedDate:today
    property int displayedYear:today.getFullYear()
    property int displayedMonth:today.getMonth()
    // Events per day as {"YYYY-MM-DD": count}: a small badge marks days with any.
    property var eventCounts:({})
    function dayKey(date) { return Qt.formatDate(date,"yyyy-MM-dd"); }
    readonly property int firstDay:Qt.locale().firstDayOfWeek%7
    radius:Units.md.sys.shape.corner.extraLarge
    color:Theme.surfaceContainer
    function sameDay(a,b) { return a.getFullYear()===b.getFullYear() && a.getMonth()===b.getMonth() && a.getDate()===b.getDate(); }
    function shiftMonth(amount) { const d=new Date(displayedYear,displayedMonth+amount,1); displayedYear=d.getFullYear(); displayedMonth=d.getMonth(); }
    function selectDate(date) { selectedDate=date; displayedYear=date.getFullYear(); displayedMonth=date.getMonth(); }
    function goToday() { selectDate(today); }
    function moveDay(amount) { selectDate(new Date(selectedDate.getFullYear(),selectedDate.getMonth(),selectedDate.getDate()+amount)); }
    Keys.onLeftPressed:moveDay(Qt.application.layoutDirection===Qt.RightToLeft ? 1 : -1)
    Keys.onRightPressed:moveDay(Qt.application.layoutDirection===Qt.RightToLeft ? -1 : 1)
    Keys.onUpPressed:moveDay(-7)
    Keys.onDownPressed:moveDay(7)
    Keys.onPressed:event=>{if(event.key===Qt.Key_Home){goToday();event.accepted=true;}}
    TypeText {
        Layout.fillWidth:true
        text:Qt.formatDate(root.selectedDate,"dddd, d MMMM")
        typescale:Typography.title.large
        color:Theme.onSurface
        wrapMode:Text.Wrap
    }
    RowLayout {
        Layout.fillWidth:true
        TypeText { Layout.fillWidth:true; text:Qt.locale().standaloneMonthName(root.displayedMonth,Locale.LongFormat)+" "+root.displayedYear; typescale:Typography.title.medium }
        AppBarIconButton { symbol:"chevron_left"; accessibleName:"Previous month"; onClicked:root.shiftMonth(-1) }
        AppBarIconButton { symbol:"chevron_right"; accessibleName:"Next month"; onClicked:root.shiftMonth(1) }
    }
    GridLayout {
        Layout.fillWidth:true
        columns:7
        columnSpacing:0; rowSpacing:0
        Repeater {
            model:7
            TypeText {
                required property int index
                Layout.fillWidth:true; Layout.preferredWidth:1; Layout.preferredHeight:Units.dp(32)
                text:Qt.locale().standaloneDayName((index+root.firstDay)%7,Locale.NarrowFormat)
                horizontalAlignment:Text.AlignHCenter; verticalAlignment:Text.AlignVCenter
                typescale:Typography.label.medium; color:Theme.onSurfaceVariant
            }
        }
        Repeater {
            model:42
            Controls.AbstractButton {
                id:day
                required property int index
                readonly property date dateValue:new Date(root.displayedYear,root.displayedMonth,1-((new Date(root.displayedYear,root.displayedMonth,1).getDay()-root.firstDay+7)%7)+index)
                readonly property bool selected:root.sameDay(dateValue,root.selectedDate)
                readonly property bool isToday:root.sameDay(dateValue,root.today)
                readonly property int events:root.eventCounts[root.dayKey(dateValue)] ?? 0
                Layout.fillWidth:true; Layout.preferredWidth:1; Layout.preferredHeight:Units.dp(44)
                Accessible.name:Qt.formatDate(dateValue,"dddd, d MMMM yyyy")+(events ? ", "+events+(events===1 ? " event" : " events") : "")
                Accessible.role:Accessible.Button
                Accessible.onPressAction:clicked()
                onClicked:root.selectDate(dateValue)
                background:Item {
                    Rectangle {
                        id:dayCircle
                        anchors.centerIn:parent
                        width:Math.min(parent.width,parent.height)-Units.dp(4); height:width; radius:width/2
                        color:day.selected ? Theme.primary : "transparent"
                        border.width:day.isToday && !day.selected ? Units.dp(1) : 0
                        border.color:Theme.primary
                        Rectangle { anchors.fill:parent; radius:parent.radius; color:day.selected ? Theme.onPrimary : Theme.onSurface; opacity:StateLayer.opacityFor(true,day.down,day.visualFocus,day.hovered) }
                        FocusRing { targetRadius:parent.radius; shown:day.visualFocus }
                    }
                    Badge {
                        objectName:"dayEventBadge"
                        target:dayCircle
                        readonly property int liveCount:day.events
                        variant:"small"
                        Accessible.ignored:true
                        opacity:liveCount>0 ? 1 : 0
                        visible:opacity>0
                        scale:liveCount>0 ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration:Motion.duration(Motion.durationShort3); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingFastEffects } }
                        Behavior on scale { enabled:!Motion.reducedMotion; SpringAnimation { spring:Motion.qtSpring(Motion.springFastSpatialStiffness); damping:Motion.springFastSpatialDamping; epsilon:0.001 } }
                    }
                }
                contentItem:TypeText {
                    text:day.dateValue.getDate(); typescale:Typography.body.medium
                    horizontalAlignment:Text.AlignHCenter; verticalAlignment:Text.AlignVCenter
                    color:day.selected ? Theme.onPrimary : day.dateValue.getMonth()===root.displayedMonth ? Theme.onSurface : Theme.onSurfaceVariant
                }
            }
        }
    }
    Button { Layout.alignment:Qt.AlignRight; variant:"text"; text:"Today"; onClicked:root.goToday() }
}
