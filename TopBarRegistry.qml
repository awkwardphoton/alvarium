pragma Singleton
import QtQuick

QtObject {
    property var bars: ({})
    function registerBar(name, item) {
        const next = Object.assign({}, bars);
        next[name] = {item: item, home: item.parent};
        bars = next;
    }
    function unregisterBar(name, item) {
        if (bars[name]?.item !== item) return;
        const next = Object.assign({}, bars);
        delete next[name];
        bars = next;
    }
}
