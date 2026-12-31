import ".."
import QtQuick

ExtendedFab {
    id: root

    property string accessibleName: ""

    text: ""
    implicitWidth: implicitHeight
    leftPadding: 0
    rightPadding: 0
    Accessible.name: accessibleName.length ? accessibleName : symbol
}
