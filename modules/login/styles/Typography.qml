import QtQuick
pragma Singleton

QtObject {
    id: root

    readonly property FontLoader
    fontLoader: FontLoader {
        source: "../../../assets/fonts/GoogleSansFlex.ttf"
    }

    readonly property string fontFamily: fontLoader.status === FontLoader.Ready ? fontLoader.name : "Google Sans Flex"
    property string brandFamily: fontFamily
    property string plainFamily: fontFamily
    // Script height is configurable independently of font size. Latin uses the base scale.
    property string languageHeight: /^(my|te)/.test(Qt.locale().name) ? "large" : /^(en|fr|de|es|it|pt|ru|el|he|nl|pl|sv|da|fi|tr)/.test(Qt.locale().name) ? "small" : "medium"
    readonly property real languageHeightScale: languageHeight === "extraLarge" ? 2 : languageHeight === "large" ? 1.3 : languageHeight === "medium" ? 1.07 : 1
    readonly property QtObject
    md: QtObject {
        readonly property QtObject
        sys: QtObject {
            readonly property var typescale: Object.freeze({
                "display-large": root.display.large,
                "display-medium": root.display.medium,
                "display-small": root.display.small,
                "headline-large": root.headline.large,
                "headline-medium": root.headline.medium,
                "headline-small": root.headline.small,
                "title-large": root.title.large,
                "title-medium": root.title.medium,
                "title-small": root.title.small,
                "body-large": root.body.large,
                "body-medium": root.body.medium,
                "body-small": root.body.small,
                "label-large": root.label.large,
                "label-medium": root.label.medium,
                "label-small": root.label.small,
                "emphasized": Object.freeze({
                    "display-large": root.emphasized.display.large,
                    "display-medium": root.emphasized.display.medium,
                    "display-small": root.emphasized.display.small,
                    "headline-large": root.emphasized.headline.large,
                    "headline-medium": root.emphasized.headline.medium,
                    "headline-small": root.emphasized.headline.small,
                    "title-large": root.emphasized.title.large,
                    "title-medium": root.emphasized.title.medium,
                    "title-small": root.emphasized.title.small,
                    "body-large": root.emphasized.body.large,
                    "body-medium": root.emphasized.body.medium,
                    "body-small": root.emphasized.body.small,
                    "label-large": root.emphasized.label.large,
                    "label-medium": root.emphasized.label.medium,
                    "label-small": root.emphasized.label.small
                })
            })
        }

    }

    readonly property QtObject
    display: QtObject {
        readonly property QtObject
        large: TypeStyle {
            family: root.brandFamily
            pointSize: 57
            lineHeight: 64
            weight: 400
            wght: 400
            tracking: -0.25
        }

        readonly property QtObject
        medium: TypeStyle {
            family: root.brandFamily
            pointSize: 45
            lineHeight: 52
            weight: 400
            wght: 400
            tracking: 0
        }

        readonly property QtObject
        small: TypeStyle {
            family: root.brandFamily
            pointSize: 36
            lineHeight: 44
            weight: 400
            wght: 400
            tracking: 0
        }

    }

    readonly property QtObject
    headline: QtObject {
        readonly property QtObject
        large: TypeStyle {
            family: root.brandFamily
            pointSize: 32
            lineHeight: 40
            weight: 400
            wght: 400
            tracking: 0
        }

        readonly property QtObject
        medium: TypeStyle {
            family: root.brandFamily
            pointSize: 28
            lineHeight: 36
            weight: 400
            wght: 400
            tracking: 0
        }

        readonly property QtObject
        small: TypeStyle {
            family: root.brandFamily
            pointSize: 24
            lineHeight: 32
            weight: 400
            wght: 400
            tracking: 0
        }

    }

    readonly property QtObject
    title: QtObject {
        readonly property QtObject
        large: TypeStyle {
            family: root.brandFamily
            pointSize: 22
            lineHeight: 28
            weight: 400
            wght: 400
            tracking: 0
        }

        readonly property QtObject
        medium: TypeStyle {
            family: root.plainFamily
            pointSize: 16
            lineHeight: 24
            weight: 500
            wght: 500
            tracking: 0.15
        }

        readonly property QtObject
        small: TypeStyle {
            family: root.plainFamily
            pointSize: 14
            lineHeight: 20
            weight: 500
            wght: 500
            tracking: 0.1
        }

    }

    readonly property QtObject
    body: QtObject {
        readonly property QtObject
        large: TypeStyle {
            family: root.plainFamily
            pointSize: 16
            lineHeight: 24
            weight: 400
            wght: 400
            tracking: 0.5
        }

        readonly property QtObject
        medium: TypeStyle {
            family: root.plainFamily
            pointSize: 14
            lineHeight: 20
            weight: 400
            wght: 400
            tracking: 0.25
        }

        readonly property QtObject
        small: TypeStyle {
            family: root.plainFamily
            pointSize: 12
            lineHeight: 16
            weight: 400
            wght: 400
            tracking: 0.4
        }

    }

    readonly property QtObject
    label: QtObject {
        readonly property QtObject
        large: TypeStyle {
            family: root.plainFamily
            pointSize: 14
            lineHeight: 20
            weight: 500
            wght: 500
            tracking: 0.1
        }

        readonly property QtObject
        medium: TypeStyle {
            family: root.plainFamily
            pointSize: 12
            lineHeight: 16
            weight: 500
            wght: 500
            tracking: 0.5
        }

        readonly property QtObject
        small: TypeStyle {
            family: root.plainFamily
            pointSize: 11
            lineHeight: 16
            weight: 500
            wght: 500
            tracking: 0.5
        }

    }

    readonly property QtObject
    emphasized: QtObject {
        readonly property QtObject
        display: QtObject {
            readonly property QtObject
            large: TypeStyle {
                family: root.brandFamily
                pointSize: 57
                lineHeight: 64
                weight: 500
                wght: 500
                tracking: -0.25
            }

            readonly property QtObject
            medium: TypeStyle {
                family: root.brandFamily
                pointSize: 45
                lineHeight: 52
                weight: 500
                wght: 500
                tracking: 0
            }

            readonly property QtObject
            small: TypeStyle {
                family: root.brandFamily
                pointSize: 36
                lineHeight: 44
                weight: 500
                wght: 500
                tracking: 0
            }

        }

        readonly property QtObject
        headline: QtObject {
            readonly property QtObject
            large: TypeStyle {
                family: root.brandFamily
                pointSize: 32
                lineHeight: 40
                weight: 500
                wght: 500
                tracking: 0
            }

            readonly property QtObject
            medium: TypeStyle {
                family: root.brandFamily
                pointSize: 28
                lineHeight: 36
                weight: 500
                wght: 500
                tracking: 0
            }

            readonly property QtObject
            small: TypeStyle {
                family: root.brandFamily
                pointSize: 24
                lineHeight: 32
                weight: 500
                wght: 500
                tracking: 0
            }

        }

        readonly property QtObject
        title: QtObject {
            readonly property QtObject
            large: TypeStyle {
                family: root.brandFamily
                pointSize: 22
                lineHeight: 28
                weight: 500
                wght: 500
                tracking: 0
            }

            readonly property QtObject
            medium: TypeStyle {
                family: root.plainFamily
                pointSize: 16
                lineHeight: 24
                weight: 700
                wght: 600
                tracking: 0.15
            }

            readonly property QtObject
            small: TypeStyle {
                family: root.plainFamily
                pointSize: 14
                lineHeight: 20
                weight: 700
                wght: 600
                tracking: 0.1
            }

        }

        readonly property QtObject
        body: QtObject {
            readonly property QtObject
            large: TypeStyle {
                family: root.plainFamily
                pointSize: 16
                lineHeight: 24
                weight: 500
                wght: 500
                tracking: 0.5
            }

            readonly property QtObject
            medium: TypeStyle {
                family: root.plainFamily
                pointSize: 14
                lineHeight: 20
                weight: 500
                wght: 500
                tracking: 0.25
            }

            readonly property QtObject
            small: TypeStyle {
                family: root.plainFamily
                pointSize: 12
                lineHeight: 16
                weight: 500
                wght: 500
                tracking: 0.4
            }

        }

        readonly property QtObject
        label: QtObject {
            readonly property QtObject
            large: TypeStyle {
                family: root.plainFamily
                pointSize: 14
                lineHeight: 20
                weight: 700
                wght: 600
                tracking: 0.1
            }

            readonly property QtObject
            medium: TypeStyle {
                family: root.plainFamily
                pointSize: 12
                lineHeight: 16
                weight: 700
                wght: 600
                tracking: 0.5
            }

            readonly property QtObject
            small: TypeStyle {
                family: root.plainFamily
                pointSize: 11
                lineHeight: 16
                weight: 700
                wght: 600
                tracking: 0.5
            }

        }

    }

}
