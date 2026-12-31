import QtQuick
import Quickshell.Hyprland
import Quickshell.Io

QtObject {
    function focus(window) {
        const rawAddress = window.HyprlandToplevel.address;
        if (!/^(0x)?[0-9a-f]+$/i.test(rawAddress) || focusProcess.running) return;
        const address = rawAddress.toLowerCase().startsWith("0x") ? rawAddress : "0x" + rawAddress;
        const request = 'local previous = hl.get_config("cursor.no_warps"); '
            + 'hl.config({cursor = {no_warps = true}}); '
            + 'local ok, err = pcall(function() hl.dispatch(hl.dsp.focus({window = "address:' + address + '"})) end); '
            + 'hl.config({cursor = {no_warps = previous}}); '
            + 'if not ok then error(err) end';
        focusProcess.exec(["hyprctl", "eval", request]);
    }

    property Process process: Process { id: focusProcess }

}
