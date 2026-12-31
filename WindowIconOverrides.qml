pragma Singleton
import QtQuick
import Qt.labs.folderlistmodel

QtObject {
    id: root
    property FolderListModel localIcons: FolderListModel {
        folder: Qt.resolvedUrl("assets/icons/")
        nameFilters: ["*.svg"]
        showDirs: false
        showDotAndDotDot: false
    }
    readonly property var customIcons: {
        const files = {};
        const count = localIcons.count;
        for (let i = 0; i < count; ++i) {
            const name = String(localIcons.get(i, "fileName")).replace(/\.svg$/i, "");
            files[normalizeAppId(name)] = String(localIcons.get(i, "fileUrl"));
        }
        return files;
    }

    function notificationIcon(desktopId, summary) {
        if (desktopId === "alvarium-capture" && summary === "Screenshot saved")
            return Qt.resolvedUrl("assets/icons/system/camera.svg").toString();
        return "";
    }

    function customIcon(appId, desktopId, iconName) {
        // Explicit shell asset paths also use the custom SVG scaling and tint.
        const suppliedSource = iconSource(String(iconName || ""));
        if (suppliedSource && suppliedSource.toString().startsWith(Qt.resolvedUrl("assets/icons/").toString()))
            return suppliedSource.toString();
        for (const id of [appId, desktopId, iconName]) {
            const match = customIcons[normalizeAppId(id)];
            if (match) return match;
        }
        return "";
    }

    property real iconFillRatio: 0.70
    property color defaultBackgroundColor: Colors.iconBackground
    // Active window background: "circle" or a filename from assets/shapes without .svg.
    // Apps and categories can also override activeShape individually.
    property string activeShape: "sunny"
    // Tint custom SVG icons; set false globally or as recolorSvg in an override to preserve colors.
    property bool recolorSvgIcons: true
    property color svgIconColor: Colors.iconForeground
    // App/category overrides may set iconColor and recolorSvg.
    // Desktop entry categories, e.g. TerminalEmulator, WebBrowser, or Development.
    // Matching categories merge in the order below; later categories win.
    // App overrides then take precedence, field by field.
    property var categories: ({
         "TerminalEmulator": {
             icon: "terminal"
         },
        // "WebBrowser": { backgroundColor: "#8000f" }
    })

    // Keys are window app IDs (or desktop entry IDs as a fallback).
    // Each field is optional; omitted fields keep the default appearance.
    // Icons fit this fraction of the background diameter, preserving aspect ratio.
    // backgroundColor: any QML color, including "transparent".
    // icon: optional theme icon name (also used for matching local SVG filenames). 
    property var apps: ({
        "firefox": {
            backgroundColor: "#8000fff"
        },
       

    })

    function normalizeAppId(id) {
        return String(id || "").toLowerCase().replace(/\.desktop$/, "");
    }

    function appOverride(id) {
        if (Object.prototype.hasOwnProperty.call(apps, id)) return apps[id];
        const normalized = normalizeAppId(id);
        const key = Object.keys(apps).find(key => normalizeAppId(key) === normalized);
        return key === undefined ? {} : apps[key];
    }

    function forApp(appId, desktopId, appCategories) {
        const result = {};
        const matches = Array.from(appCategories ?? []);
        for (const category of Object.keys(categories)) {
            if (matches.includes(category)) Object.assign(result, categories[category]);
        }
        Object.assign(result, appOverride(desktopId), appOverride(appId));
        return result;
    }

    function iconSource(icon) {
        if (icon.startsWith("/")) return "file://" + icon;
        if (/^[a-z][a-z0-9+.-]*:/i.test(icon)) return icon;
        if (icon.includes("/")) return Qt.resolvedUrl(icon);
        return "";
    }
}
