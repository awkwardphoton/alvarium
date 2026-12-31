# Alvarium CSS

A dependency-free CSS framework built from Alvarium's shared `design-system/tokens.json`
and QML component patterns. Includes light/dark palettes, typography, expressive
controls, surfaces, settings rows, responsive panes and spacing utilities.

## Use

Copy `dist/` and `assets/` together, preserving their relative paths:

```html
<link rel="stylesheet" href="alvarium-web/dist/fonts.css">
<link rel="stylesheet" href="alvarium-web/dist/alvarium.css">
<body class="sx">
  <main class="sx-container sx-py-400 sx-stack">
    <h1 class="sx-headline-large">Your workspace</h1>
    <section class="sx-card sx-p-300">
      <p class="sx-body-large">Built with Alvarium.</p>
      <button class="sx-button">Get started</button>
    </section>
  </main>
</body>
```

CSS works without JavaScript. Tokens are global custom properties; the base reset
is scoped to `.sx`. Component and utility classes use the `sx-` prefix. Fonts are
optional; system fonts provide a fallback. Use semantic HTML and label every input.
Do not use an ARIA role to replace native button or input behavior.

## Foundations

- `--sx-primary` / `--sx-on-primary`, `--sx-surface` / `--sx-on-surface` and
  corresponding container roles always travel in foreground/background pairs.
- `sx-display-large`, `sx-headline-small`, `sx-title-medium`, `sx-body-large`,
  `sx-label-large`, etc. expose every typography role from the token file.
- `sx-stack`, `sx-row`, `sx-cluster`, `sx-spacer`, `sx-grid`, `sx-card-grid` and
  `sx-container` compose layouts. Set `--sx-columns` on `sx-grid` (default 3).
- `sx-sidebar-layout` uses the 320px list pane and collapses below 840px.
  Grids collapse below 600px. These thresholds come from the canonical tokens.
- Spacing: `sx-gap-200`, `sx-p-300`, `sx-px-200`, `sx-py-400`, `sx-m-0`,
  `sx-mt-200`, `sx-mb-200`. Scale values: 0, 25, 50, 75, 100, 125, 150,
  200, 250, 300, 400, 500, 600, 700, 800, 900. `100` is the base 8px unit.
- Corners: `sx-rounded-small`, `sx-rounded-extra-large`, `sx-rounded-full`.
- Surface helpers: `sx-surface`, `sx-surface-low`, `sx-surface-high`,
  `sx-primary-container`, `sx-secondary-container`, `sx-error-container`.

Theme follows the OS. Set `data-sx-theme="light"` or `"dark"` on the root or a
subtree to override it. Override `--sx-*` properties on a container for branding.

## Components

Buttons use `sx-button` or `sx-icon-button`, with `data-variant="tonal|outlined|text|elevated"`,
`data-size="xs|s|m|l|xl"`, and optional `data-shape="square"`.
Use native `disabled`, `aria-pressed` for toggle state, and `aria-label` for icon-only buttons.

Cards use `sx-card` with `data-variant="outlined|elevated"`. Other CSS families:
`sx-chip`, `sx-check`, `sx-radio`, `sx-switch`, `sx-field`, `sx-search`,
`sx-list`, `sx-tabs`, `sx-dialog`, `sx-sheet`, `sx-menu`, `sx-toolbar`,
`sx-nav-drawer`, `sx-nav-rail`, `sx-nav-bar`, `sx-table`, `sx-carousel`.
See the runnable showcase for markup and the settings/dashboard templates in
`templates/` for complete pages. Reduced-motion and forced-color rules are included.

## Optional interactions

```js
import { init, setTheme, notify } from './dist/alvarium.js';
const dispose = init();
setTheme('dark'); // light, dark, auto
// dispose() removes delegated listeners when unmounting.
```

`init()` enhances `data-sx-toggle`, `data-sx-dialog="dialog-id"`,
`data-sx-close`, `data-sx-menu="menu-id"`, and semantic tabs with matching
`aria-controls` and panel IDs. Native dialog Escape behavior is preserved.
The module also registers `<alvarium-slider>`, `<alvarium-progress>` and `<alvarium-loading>`;
these custom elements require JavaScript. Native form controls remain usable without it.

## Develop

```sh
cd alvarium-web
npm run build
npm run check
npm test
npm run showcase
# Open http://127.0.0.1:4173/showcase/
```

Edit `src/alvarium.css` for components and `../design-system/tokens.json` for tokens.
Never edit generated `dist/` files. The build also updates QML token adapters.
No npm dependencies or bundler are required. Use modern browsers with `color-mix`,
`:has`, native dialogs and CSS custom properties. Font license notices are bundled
in `assets/fonts/`; review them when redistributing the fonts.
