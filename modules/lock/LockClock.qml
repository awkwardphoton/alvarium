import QtQuick
import "../login" as Login
import "../.."

// The shared clock with the shell's clock size and style settings, for the settings preview.
Login.LoginClock {
    sizeScale: LockScreenStyle.clockScale
    clockStyle: LockScreenStyle.clockFont
    clockFont: Typography.display.large.font
}
