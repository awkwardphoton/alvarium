pragma Singleton
import QtQuick

QtObject {
    property real clockScale:1
    // Pixel clock style: "calligraphy", "flex", "growth", "handwriting", "inflate" or "numOverlap".
    // Styles whose font is missing use Google Sans Flex.
    property string clockFont: "flex"
    property int screensaverDelay: 10000
    // Seconds without input before the screen locks; 0 never locks.
    property int autoLockDelay: 300
    // A public Google Photos share link, a local folder, or both. With neither
    // the screensaver shows a drifting clock.
    property string screensaverAlbum: ""
    property string screensaverFolder: ""
    property int screensaverPhotoDuration: 5000
    // An absolute path, for example "/home/you/Pictures/me.jpg"; set it in
    // Settings or settings.json. Empty uses the default avatar.
    property string userImage: ""
    property string userName: "" // Empty uses the current login name.
    // "circle", or any shape filename from assets/shapes without .svg.
    property string userImageShape: "4-leaf-clover"
    // Milliseconds for one full rotation of a non-circular image mask.
    property int userImageRotationDuration: 150 * Motion.durationExtraLong4
    // Shape filenames from assets/shapes, without .svg.
    property var passwordShapes: ["oval", "triangle", "diamond", "pentagon",
        "very-sunny", "sunny", "4-sided-cookie", "6-sided-cookie",
        "7-sided-cookie", "9-sided-cookie", "4-leaf-clover", "flower", "soft-burst"]
}
