pragma Singleton
import QtQuick

QtObject {
    signal menuRequested(string screenName)
    signal lockRequested()
    signal suspendRequested()
}
