# Alvarium hyprbars

Source: hyprwm/hyprland-plugins commit 7644cecdb947060682891a0db2a0cdc5c0b9e704.
Built for Hyprland 0.56.2, using the matching hyprpm headers. Upstream BSD license is retained in LICENSE.

Local changes add `plugin:hyprbars:bar_rounding` (-1 inherits window rounding), independent top-only title-bar rounding, and the Lua capability marker `hl.plugin.hyprbars.has_custom_rounding`.
The radius is clipped to half the bar height; the extended rounded rectangle is clipped to the bar footprint so its bottom edge stays square.

The current 16px setting in ../titlebars.lua matches Units.large at scale 1. Hyprland cannot directly import QML singleton values.

After a Hyprland update, rebuild against matching headers and a compatible upstream revision. scripts/load-titlebars falls back to the managed hyprbars build if the custom binary cannot load; the standard build omits independent rounding.
Do not overwrite a loaded shared library: compile to a different filename, unload the old plugin, then replace and reload it.
