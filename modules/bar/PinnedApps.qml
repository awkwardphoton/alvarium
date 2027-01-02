import QtQuick

QtObject {
    // Desktop entry IDs, without the .desktop extension. Order controls the shelf.
    // "a|b" shows the first of them that is installed; an app that isn't is left out.
    property list<string> appIds: [
        "google-chrome|firefox|chromium",
        "kitty",
        "org.alvarium.Files",
        "code-oss"
    ]
}
