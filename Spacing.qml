import QtQuick
import "DesignTokens.js" as Shared
pragma Singleton

QtObject {
    readonly property real space0: space(0)
    readonly property real space25: space(25)
    readonly property real space50: space(50)
    readonly property real space75: space(75)
    readonly property real space100: space(100)
    readonly property real space125: space(125)
    readonly property real space150: space(150)
    readonly property real space200: space(200)
    readonly property real space250: space(250)
    readonly property real space300: space(300)
    readonly property real space400: space(400)
    readonly property real space500: space(500)
    readonly property real space600: space(600)
    readonly property real space700: space(700)
    readonly property real space800: space(800)
    readonly property real space900: space(900)
    readonly property var md: ({
        "sys": {
            "measurement": {
                "space0": space0,
                "space25": space25,
                "space50": space50,
                "space75": space75,
                "space100": space100,
                "space125": space125,
                "space200": space200,
                "space300": space300,
                "space400": space400,
                "space500": space500,
                "space600": space600,
                "space700": space700,
                "space800": space800,
                "space900": space900
            }
        }
    })
    readonly property real compact: space100
    readonly property real content: space200
    readonly property real section: space300

    // Material space100 = 8dp. Names are percentages of that base unit.
    function space(percent) {
        return Units.dp(Shared.tokens.spacing.base * percent / 100);
    }

}
