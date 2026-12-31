import QtQuick
import "DesignTokens.js" as Shared
pragma Singleton

QtObject {
    id: root

    readonly property FontLoader
    fontLoader: FontLoader {
        source: "assets/fonts/GoogleSansFlex.ttf"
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
            pointSize: Shared.tokens.typography["display-large"].pointSize
            lineHeight: Shared.tokens.typography["display-large"].lineHeight
            weight: Shared.tokens.typography["display-large"].weight
            wght: Shared.tokens.typography["display-large"].wght
            tracking: Shared.tokens.typography["display-large"].tracking
        }

        readonly property QtObject
        medium: TypeStyle {
            family: root.brandFamily
            pointSize: Shared.tokens.typography["display-medium"].pointSize
            lineHeight: Shared.tokens.typography["display-medium"].lineHeight
            weight: Shared.tokens.typography["display-medium"].weight
            wght: Shared.tokens.typography["display-medium"].wght
            tracking: Shared.tokens.typography["display-medium"].tracking
        }

        readonly property QtObject
        small: TypeStyle {
            family: root.brandFamily
            pointSize: Shared.tokens.typography["display-small"].pointSize
            lineHeight: Shared.tokens.typography["display-small"].lineHeight
            weight: Shared.tokens.typography["display-small"].weight
            wght: Shared.tokens.typography["display-small"].wght
            tracking: Shared.tokens.typography["display-small"].tracking
        }

    }

    readonly property QtObject
    headline: QtObject {
        readonly property QtObject
        large: TypeStyle {
            family: root.brandFamily
            pointSize: Shared.tokens.typography["headline-large"].pointSize
            lineHeight: Shared.tokens.typography["headline-large"].lineHeight
            weight: Shared.tokens.typography["headline-large"].weight
            wght: Shared.tokens.typography["headline-large"].wght
            tracking: Shared.tokens.typography["headline-large"].tracking
        }

        readonly property QtObject
        medium: TypeStyle {
            family: root.brandFamily
            pointSize: Shared.tokens.typography["headline-medium"].pointSize
            lineHeight: Shared.tokens.typography["headline-medium"].lineHeight
            weight: Shared.tokens.typography["headline-medium"].weight
            wght: Shared.tokens.typography["headline-medium"].wght
            tracking: Shared.tokens.typography["headline-medium"].tracking
        }

        readonly property QtObject
        small: TypeStyle {
            family: root.brandFamily
            pointSize: Shared.tokens.typography["headline-small"].pointSize
            lineHeight: Shared.tokens.typography["headline-small"].lineHeight
            weight: Shared.tokens.typography["headline-small"].weight
            wght: Shared.tokens.typography["headline-small"].wght
            tracking: Shared.tokens.typography["headline-small"].tracking
        }

    }

    readonly property QtObject
    title: QtObject {
        readonly property QtObject
        large: TypeStyle {
            family: root.brandFamily
            pointSize: Shared.tokens.typography["title-large"].pointSize
            lineHeight: Shared.tokens.typography["title-large"].lineHeight
            weight: Shared.tokens.typography["title-large"].weight
            wght: Shared.tokens.typography["title-large"].wght
            tracking: Shared.tokens.typography["title-large"].tracking
        }

        readonly property QtObject
        medium: TypeStyle {
            family: root.plainFamily
            pointSize: Shared.tokens.typography["title-medium"].pointSize
            lineHeight: Shared.tokens.typography["title-medium"].lineHeight
            weight: Shared.tokens.typography["title-medium"].weight
            wght: Shared.tokens.typography["title-medium"].wght
            tracking: Shared.tokens.typography["title-medium"].tracking
        }

        readonly property QtObject
        small: TypeStyle {
            family: root.plainFamily
            pointSize: Shared.tokens.typography["title-small"].pointSize
            lineHeight: Shared.tokens.typography["title-small"].lineHeight
            weight: Shared.tokens.typography["title-small"].weight
            wght: Shared.tokens.typography["title-small"].wght
            tracking: Shared.tokens.typography["title-small"].tracking
        }

    }

    readonly property QtObject
    body: QtObject {
        readonly property QtObject
        large: TypeStyle {
            family: root.plainFamily
            pointSize: Shared.tokens.typography["body-large"].pointSize
            lineHeight: Shared.tokens.typography["body-large"].lineHeight
            weight: Shared.tokens.typography["body-large"].weight
            wght: Shared.tokens.typography["body-large"].wght
            tracking: Shared.tokens.typography["body-large"].tracking
        }

        readonly property QtObject
        medium: TypeStyle {
            family: root.plainFamily
            pointSize: Shared.tokens.typography["body-medium"].pointSize
            lineHeight: Shared.tokens.typography["body-medium"].lineHeight
            weight: Shared.tokens.typography["body-medium"].weight
            wght: Shared.tokens.typography["body-medium"].wght
            tracking: Shared.tokens.typography["body-medium"].tracking
        }

        readonly property QtObject
        small: TypeStyle {
            family: root.plainFamily
            pointSize: Shared.tokens.typography["body-small"].pointSize
            lineHeight: Shared.tokens.typography["body-small"].lineHeight
            weight: Shared.tokens.typography["body-small"].weight
            wght: Shared.tokens.typography["body-small"].wght
            tracking: Shared.tokens.typography["body-small"].tracking
        }

    }

    readonly property QtObject
    label: QtObject {
        readonly property QtObject
        large: TypeStyle {
            family: root.plainFamily
            pointSize: Shared.tokens.typography["label-large"].pointSize
            lineHeight: Shared.tokens.typography["label-large"].lineHeight
            weight: Shared.tokens.typography["label-large"].weight
            wght: Shared.tokens.typography["label-large"].wght
            tracking: Shared.tokens.typography["label-large"].tracking
        }

        readonly property QtObject
        medium: TypeStyle {
            family: root.plainFamily
            pointSize: Shared.tokens.typography["label-medium"].pointSize
            lineHeight: Shared.tokens.typography["label-medium"].lineHeight
            weight: Shared.tokens.typography["label-medium"].weight
            wght: Shared.tokens.typography["label-medium"].wght
            tracking: Shared.tokens.typography["label-medium"].tracking
        }

        readonly property QtObject
        small: TypeStyle {
            family: root.plainFamily
            pointSize: Shared.tokens.typography["label-small"].pointSize
            lineHeight: Shared.tokens.typography["label-small"].lineHeight
            weight: Shared.tokens.typography["label-small"].weight
            wght: Shared.tokens.typography["label-small"].wght
            tracking: Shared.tokens.typography["label-small"].tracking
        }

    }

    readonly property QtObject
    emphasized: QtObject {
        readonly property QtObject
        display: QtObject {
            readonly property QtObject
            large: TypeStyle {
                family: root.brandFamily
                pointSize: Shared.tokens.typography["emphasized-display-large"].pointSize
                lineHeight: Shared.tokens.typography["emphasized-display-large"].lineHeight
                weight: Shared.tokens.typography["emphasized-display-large"].weight
                wght: Shared.tokens.typography["emphasized-display-large"].wght
                tracking: Shared.tokens.typography["emphasized-display-large"].tracking
            }

            readonly property QtObject
            medium: TypeStyle {
                family: root.brandFamily
                pointSize: Shared.tokens.typography["emphasized-display-medium"].pointSize
                lineHeight: Shared.tokens.typography["emphasized-display-medium"].lineHeight
                weight: Shared.tokens.typography["emphasized-display-medium"].weight
                wght: Shared.tokens.typography["emphasized-display-medium"].wght
                tracking: Shared.tokens.typography["emphasized-display-medium"].tracking
            }

            readonly property QtObject
            small: TypeStyle {
                family: root.brandFamily
                pointSize: Shared.tokens.typography["emphasized-display-small"].pointSize
                lineHeight: Shared.tokens.typography["emphasized-display-small"].lineHeight
                weight: Shared.tokens.typography["emphasized-display-small"].weight
                wght: Shared.tokens.typography["emphasized-display-small"].wght
                tracking: Shared.tokens.typography["emphasized-display-small"].tracking
            }

        }

        readonly property QtObject
        headline: QtObject {
            readonly property QtObject
            large: TypeStyle {
                family: root.brandFamily
                pointSize: Shared.tokens.typography["emphasized-headline-large"].pointSize
                lineHeight: Shared.tokens.typography["emphasized-headline-large"].lineHeight
                weight: Shared.tokens.typography["emphasized-headline-large"].weight
                wght: Shared.tokens.typography["emphasized-headline-large"].wght
                tracking: Shared.tokens.typography["emphasized-headline-large"].tracking
            }

            readonly property QtObject
            medium: TypeStyle {
                family: root.brandFamily
                pointSize: Shared.tokens.typography["emphasized-headline-medium"].pointSize
                lineHeight: Shared.tokens.typography["emphasized-headline-medium"].lineHeight
                weight: Shared.tokens.typography["emphasized-headline-medium"].weight
                wght: Shared.tokens.typography["emphasized-headline-medium"].wght
                tracking: Shared.tokens.typography["emphasized-headline-medium"].tracking
            }

            readonly property QtObject
            small: TypeStyle {
                family: root.brandFamily
                pointSize: Shared.tokens.typography["emphasized-headline-small"].pointSize
                lineHeight: Shared.tokens.typography["emphasized-headline-small"].lineHeight
                weight: Shared.tokens.typography["emphasized-headline-small"].weight
                wght: Shared.tokens.typography["emphasized-headline-small"].wght
                tracking: Shared.tokens.typography["emphasized-headline-small"].tracking
            }

        }

        readonly property QtObject
        title: QtObject {
            readonly property QtObject
            large: TypeStyle {
                family: root.brandFamily
                pointSize: Shared.tokens.typography["emphasized-title-large"].pointSize
                lineHeight: Shared.tokens.typography["emphasized-title-large"].lineHeight
                weight: Shared.tokens.typography["emphasized-title-large"].weight
                wght: Shared.tokens.typography["emphasized-title-large"].wght
                tracking: Shared.tokens.typography["emphasized-title-large"].tracking
            }

            readonly property QtObject
            medium: TypeStyle {
                family: root.plainFamily
                pointSize: Shared.tokens.typography["emphasized-title-medium"].pointSize
                lineHeight: Shared.tokens.typography["emphasized-title-medium"].lineHeight
                weight: Shared.tokens.typography["emphasized-title-medium"].weight
                wght: Shared.tokens.typography["emphasized-title-medium"].wght
                tracking: Shared.tokens.typography["emphasized-title-medium"].tracking
            }

            readonly property QtObject
            small: TypeStyle {
                family: root.plainFamily
                pointSize: Shared.tokens.typography["emphasized-title-small"].pointSize
                lineHeight: Shared.tokens.typography["emphasized-title-small"].lineHeight
                weight: Shared.tokens.typography["emphasized-title-small"].weight
                wght: Shared.tokens.typography["emphasized-title-small"].wght
                tracking: Shared.tokens.typography["emphasized-title-small"].tracking
            }

        }

        readonly property QtObject
        body: QtObject {
            readonly property QtObject
            large: TypeStyle {
                family: root.plainFamily
                pointSize: Shared.tokens.typography["emphasized-body-large"].pointSize
                lineHeight: Shared.tokens.typography["emphasized-body-large"].lineHeight
                weight: Shared.tokens.typography["emphasized-body-large"].weight
                wght: Shared.tokens.typography["emphasized-body-large"].wght
                tracking: Shared.tokens.typography["emphasized-body-large"].tracking
            }

            readonly property QtObject
            medium: TypeStyle {
                family: root.plainFamily
                pointSize: Shared.tokens.typography["emphasized-body-medium"].pointSize
                lineHeight: Shared.tokens.typography["emphasized-body-medium"].lineHeight
                weight: Shared.tokens.typography["emphasized-body-medium"].weight
                wght: Shared.tokens.typography["emphasized-body-medium"].wght
                tracking: Shared.tokens.typography["emphasized-body-medium"].tracking
            }

            readonly property QtObject
            small: TypeStyle {
                family: root.plainFamily
                pointSize: Shared.tokens.typography["emphasized-body-small"].pointSize
                lineHeight: Shared.tokens.typography["emphasized-body-small"].lineHeight
                weight: Shared.tokens.typography["emphasized-body-small"].weight
                wght: Shared.tokens.typography["emphasized-body-small"].wght
                tracking: Shared.tokens.typography["emphasized-body-small"].tracking
            }

        }

        readonly property QtObject
        label: QtObject {
            readonly property QtObject
            large: TypeStyle {
                family: root.plainFamily
                pointSize: Shared.tokens.typography["emphasized-label-large"].pointSize
                lineHeight: Shared.tokens.typography["emphasized-label-large"].lineHeight
                weight: Shared.tokens.typography["emphasized-label-large"].weight
                wght: Shared.tokens.typography["emphasized-label-large"].wght
                tracking: Shared.tokens.typography["emphasized-label-large"].tracking
            }

            readonly property QtObject
            medium: TypeStyle {
                family: root.plainFamily
                pointSize: Shared.tokens.typography["emphasized-label-medium"].pointSize
                lineHeight: Shared.tokens.typography["emphasized-label-medium"].lineHeight
                weight: Shared.tokens.typography["emphasized-label-medium"].weight
                wght: Shared.tokens.typography["emphasized-label-medium"].wght
                tracking: Shared.tokens.typography["emphasized-label-medium"].tracking
            }

            readonly property QtObject
            small: TypeStyle {
                family: root.plainFamily
                pointSize: Shared.tokens.typography["emphasized-label-small"].pointSize
                lineHeight: Shared.tokens.typography["emphasized-label-small"].lineHeight
                weight: Shared.tokens.typography["emphasized-label-small"].weight
                wght: Shared.tokens.typography["emphasized-label-small"].wght
                tracking: Shared.tokens.typography["emphasized-label-small"].tracking
            }

        }

    }

}
