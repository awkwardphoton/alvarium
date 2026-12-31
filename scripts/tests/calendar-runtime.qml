import QtQuick
import Quickshell
import "modules/bar" as Bar
import "components" as UI
ShellRoot {
    Bar.CalendarPopup {id:popup}
    FloatingWindow {
        visible:false
        UI.CalendarCard {id:card;today:new Date(2024,1,29)}
        UI.CalendarCard {id:badged;today:new Date(2024,1,29);eventCounts:({"2024-02-05":1,"2024-02-14":3})}
    }
    function badges(item, found) {
        for (const child of item.children) {
            if (child.objectName === "dayEventBadge") found.push(child);
            badges(child, found);
        }
        return found;
    }
    Timer {interval:300;running:true;onTriggered:{
        card.goToday();card.moveDay(1);
        const leap=card.selectedDate.getMonth()===2 && card.selectedDate.getDate()===1;
        card.displayedYear=2025;card.displayedMonth=11;card.shiftMonth(1);
        console.log(leap && card.displayedYear===2026 && card.displayedMonth===0 ? "CALENDAR_DATES_PASS" : "CALENDAR_DATES_FAIL");
        const shown=badges(badged, []).filter(badge => badge.liveCount > 0);
        console.log(shown.length === 2 && shown.every(badge => badge.variant === "small")
            ? "CALENDAR_BADGES_PASS" : "CALENDAR_BADGES_FAIL");
        popup.open();
    }}
    Timer {interval:1800;running:true;onTriggered:{console.log(popup.visible ? "CALENDAR_OPEN_PASS" : "CALENDAR_OPEN_FAIL");popup.close();}}
    Timer {interval:2300;running:true;onTriggered:{console.log(!popup.visible ? "CALENDAR_CLOSE_PASS" : "CALENDAR_CLOSE_FAIL");Qt.quit();}}
}
