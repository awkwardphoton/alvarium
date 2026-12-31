.import "BaselineSchemes.js" as Baseline
// Semantic palette validation and diagnostics, shared by all palette sources.
var required = Object.keys(Baseline.schemes.light);
function validatePalette(palette) {
    for (var mode of ["light", "dark"]) {
        var scheme = palette && palette.schemes && palette.schemes[mode];
        if (!scheme) throw new Error("Missing " + mode + " scheme");
        for (var role of required)
            if (!/^#[0-9a-fA-F]{6}$/.test(scheme[role] || "")) throw new Error("Invalid " + mode + " role: " + role);
    }
    return palette;
}
function luminance(color) {
    var value = String(color).replace("#", "");
    if (!/^[0-9a-fA-F]{6}$/.test(value)) return NaN;
    var channels = [0, 2, 4].map(function(offset) {
        var c = parseInt(value.slice(offset, offset + 2), 16) / 255;
        return c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4);
    });
    return channels[0] * 0.2126 + channels[1] * 0.7152 + channels[2] * 0.0722;
}
function contrast(foreground, background) {
    var a = luminance(foreground), b = luminance(background);
    return (Math.max(a, b) + 0.05) / (Math.min(a, b) + 0.05);
}
function pairs(scheme) {
    var backgrounds = ["primary", "primary_container", "secondary", "secondary_container", "tertiary", "tertiary_container", "error", "error_container", "surface", "surface_container_lowest", "surface_container_low", "surface_container", "surface_container_high", "surface_container_highest", "inverse_surface"];
    return backgrounds.map(function(background) {
        var foreground = background === "inverse_surface" ? "inverse_on_surface" : background.indexOf("surface") === 0 ? "on_surface" : "on_" + background;
        return {background: background, foreground: foreground, ratio: contrast(scheme[foreground], scheme[background])};
    });
}
function diagnostics(scheme) {
    // Report both thresholds: Material pair minimum and normal-sized text AA.
    return pairs(scheme).filter(function(pair) { return pair.ratio < 4.5; });
}
