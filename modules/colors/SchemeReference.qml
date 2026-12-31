import QtQuick
import "../../components" as UI
import "../.."

Column {
    id: root
    required property var scheme
    required property string name
    signal copied(string value)
    spacing: 16
    UI.TypeText {
        text: root.name + " scheme"
        color: root.scheme.on_surface || "white"
        typescale: Typography.title.large
    }
    Row {
        width: parent.width
        spacing: 6
        Repeater {
            model: ["primary", "secondary", "tertiary", "error"]
            Column {
                required property string modelData
                width: (root.width - 18) / 4
                spacing: 4
                Repeater {
                    model: [modelData, "on_" + modelData, modelData + "_container", "on_" + modelData + "_container"]
                    ColorSwatch {
                        required property string modelData
                        width: parent.width
                        role: modelData
                        scheme: root.scheme
                        foregroundRole: modelData.startsWith("on_") ? modelData.slice(3) : "on_" + modelData
                        onCopied: value => root.copied(value)
                    }
                }
            }
        }
    }
    Row {
        width: parent.width
        spacing: 6
        Repeater {
            model: ["primary", "secondary", "tertiary"]
            Column {
                id: fixedColumn
                required property string modelData
                width: (root.width - 18) / 4
                spacing: 4
                Row {
                    width: parent.width
                    Repeater {
                        model: [fixedColumn.modelData + "_fixed", fixedColumn.modelData + "_fixed_dim"]
                        ColorSwatch {
                            required property string modelData
                            width: fixedColumn.width / 2
                            minimumHeight: 104
                            role: modelData
                            scheme: root.scheme
                            foregroundRole: "on_" + fixedColumn.modelData + "_fixed"
                            onCopied: value => root.copied(value)
                        }
                    }
                }
                Repeater {
                    model: ["on_" + fixedColumn.modelData + "_fixed", "on_" + fixedColumn.modelData + "_fixed_variant"]
                    ColorSwatch {
                        required property string modelData
                        width: parent.width
                        role: modelData
                        scheme: root.scheme
                        foregroundRole: fixedColumn.modelData + "_fixed"
                        onCopied: value => root.copied(value)
                    }
                }
            }
        }
    }
    Row {
        width: parent.width
        spacing: 24
        Column {
            width: (root.width - 24) * 0.75
            spacing: 4
            Repeater {
                model: [
                    ["surface_dim", "surface", "surface_bright"],
                    ["surface_container_lowest", "surface_container_low", "surface_container", "surface_container_high", "surface_container_highest"],
                    ["on_surface", "on_surface_variant", "outline", "outline_variant"],
                    ["background", "surface_variant", "surface_tint"]
                ]
                Row {
                    id: surfaceRow
                    required property var modelData
                    width: parent.width
                    Repeater {
                        model: surfaceRow.modelData
                        ColorSwatch {
                            required property string modelData
                            width: surfaceRow.width / surfaceRow.modelData.length
                            minimumHeight: 104
                            role: modelData
                            scheme: root.scheme
                            foregroundRole: modelData.startsWith("on_") ? "surface" : modelData === "surface_tint" ? "on_primary" : (modelData.startsWith("surface") || modelData === "background" ? "on_surface" : "")
                            onCopied: value => root.copied(value)
                        }
                    }
                }
            }
        }
        Column {
            width: (root.width - 24) * 0.25
            spacing: 4
            Repeater {
                model: ["inverse_surface", "inverse_on_surface", "inverse_primary", "scrim", "shadow"]
                ColorSwatch {
                    required property string modelData
                    width: parent.width
                    role: modelData
                    scheme: root.scheme
                    foregroundRole: modelData === "inverse_surface" ? "inverse_on_surface" : modelData === "inverse_on_surface" || modelData === "inverse_primary" ? "inverse_surface" : ""
                    onCopied: value => root.copied(value)
                }
            }
        }
    }
}
