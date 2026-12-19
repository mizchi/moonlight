# Moonlight

Moonlight is a lightweight diagram editor built with MoonBit and Luna.
It saves shapes, labels, and arrow connections in a single SVG file that
you can reopen and edit.

**[Open the editor on GitHub Pages](https://mizchi.github.io/moonlight/)** ·
[Live examples](#live-examples) · [Embed](#embed-the-editor) ·
[Node.js](#draw-from-nodejs) · [Development](#development)

[![Moonlight with the purple Draw ellipse selected, its two connected arrows highlighted, and the style panel open](docs/images/editor.png)](https://mizchi.github.io/moonlight/)

## Try it

1. In the sample diagram, drag the purple **Draw** ellipse. Both arrows stay attached.
2. Double-click the ellipse to edit its label. Use the side panel to change the fill or stroke.
3. Press `Ctrl+Shift+C` to copy the SVG markup or `Ctrl+S` to download `moonlight.svg`.

To connect two shapes, press `5` to insert an arrow. Drag each endpoint to an
anchor on a shape. Press `V` to return to selection mode.

| Action | Shortcut |
| --- | --- |
| Insert a rectangle, circle, or ellipse at the pointer | `1`, `2`, `3` |
| Insert a line, arrow, or text | `4`, `5`, `6` |
| Select or toggle freehand drawing | `V`, `P` |
| Move or resize the selection | Arrow keys, `Shift` + arrow keys |
| Undo or redo | `Ctrl+Z`, `Ctrl+Shift+Z` |
| Duplicate or delete the selection | `Ctrl+D`, `Delete` |
| Import SVG from the clipboard in the full editor | `Ctrl+Shift+V` |

On macOS, use `Cmd` in place of `Ctrl`. Click inside an embedded editor to
give it keyboard focus. See the [keyboard and mouse guide](https://mizchi.github.io/moonlight/docs/help.html)
for more controls.

## Live examples

| Demo | What to try |
| --- | --- |
| [Embedded editor](https://mizchi.github.io/moonlight/examples/embed.html) | Edit a drawing and inspect the exported SVG below the canvas. |
| [Web Component](https://mizchi.github.io/moonlight/examples/webcomponent.html) | Click **Edit** to load an editor inside a custom HTML element. |
| [Preview](https://mizchi.github.io/moonlight/examples/preview.html) | Click a thumbnail to edit the drawing in a modal. |
| [JavaScript API](https://mizchi.github.io/moonlight/examples/api-demo.html) | Select shapes and watch the event log update. |
| [Freehand drawing](https://mizchi.github.io/moonlight/examples/free_draw.html) | Draw a stroke and inspect the fitted Bézier curves and their control points. |

[![Freehand drawing demo showing a looping red Bézier curve with green control handles](docs/images/free-draw.png)](https://mizchi.github.io/moonlight/examples/free_draw.html)

## Embed the editor

Paste this into an HTML page. The Web Component shows the SVG immediately
and loads the editor when you click **Edit**.

```html
<moonlight-editor width="480" height="180" style="max-width: 480px">
  <template>
    <svg viewBox="0 0 480 180">
      <rect x="40" y="60" width="120" height="60" fill="#f5f3ff" stroke="#6d28d9" />
      <circle cx="380" cy="90" r="40" fill="#ecfdf5" stroke="#047857" />
    </svg>
  </template>
</moonlight-editor>
<script defer src="https://mizchi.github.io/moonlight/moonlight-editor.component.js"></script>
```

Omit the `<template>` for a blank canvas. Use `theme="dark"` for a dark
background, `readonly` to prevent edits, or `trigger="hover"` to load the
editor on pointer entry.

Get the element with `document.querySelector('moonlight-editor')`.
Call `element.exportSvg()` to read the drawing. Run `await element.startEditing()`
before calling `element.importSvg(svg)` or `element.clear()`.

For direct JavaScript integration, `createEditor(container, options)` from
`@mizchi/moonlight` returns an [EditorHandle](js/api.d.ts). Its `importSvg`
method returns `false` and keeps the current drawing if it cannot import
any shapes. See the [API demo source](examples/api-demo.html) for selection,
focus, and change events.

## Draw from Node.js

After [building the project](#development), run this as an ES module from
the repository root. It draws an arrow from **Start** to **End** without a browser.

```js
import { writeFileSync } from 'node:fs';
import { createScene } from '@mizchi/moonlight/headless';

const scene = createScene({ width: 480, height: 180 });
scene.apply(`
  rect box 40 60 120 60
  label box Start
  circle dot 380 90 40
  label dot End
  arrow link 160 90 340 90
  join link start box right
  join link end dot left
`);
writeFileSync('diagram.svg', scene.toSvg());
```

`label` attaches text to a shape and `join` attaches an endpoint to an anchor.
Run `node bin/moonlight.js describe diagram.svg` to inspect both connections.
The [headless guide](docs/headless.md) covers the drawing commands, SVG
import, and PNG export. The [AI drawing evaluation](eval/ai-draw/README.md)
uses the same commands.

## Development

Install [MoonBit](https://www.moonbitlang.com/), Node.js 24+, and pnpm 12.
The exact pnpm version is in [package.json](package.json).

```sh
git clone https://github.com/mizchi/moonlight.git
cd moonlight
moon update
pnpm install --frozen-lockfile
pnpm dev
```

Open [localhost:5173](http://localhost:5173/). Vite watches the MoonBit and
TypeScript sources. The [interaction model](docs/interaction-model.md)
explains how the editor handles dragging, resizing, and connections.

### Build and deploy

- `pnpm build` compiles MoonBit to JavaScript and builds the site in `dist/`.
- `pnpm build:all` also builds the Web Component. When self-hosting, serve
  `moonlight-editor.component.js` and `moonlight-editor.editor.js` together.
- `just build-pages` builds for `/moonlight/`. The [Pages workflow](.github/workflows/pages.yml)
  publishes [https://mizchi.github.io/moonlight/](https://mizchi.github.io/moonlight/) on pushes to `main`.
- `pnpm deploy` builds and deploys to Cloudflare Workers.

### Checks and tests

Install [just](https://just.systems/) and run `pnpm exec playwright install chromium` once.

```sh
just check                      # MoonBit types
just check-ts                   # TypeScript types
just test-unit                  # MoonBit unit tests
pnpm test:headless              # Node.js API, SVG round trips, and PNG export
VLMKIT_REVIEWER=off just test   # Playwright suite without external image review
just vrt                        # Compare screenshots with stored baselines
just veriss                     # Check layout at 320, 375, 768, and 1280 px
```

`just veriss` checks the editor and five demos. It fails on veriss
`E_LAYOUT_*` diagnostics, horizontal overflow in Chromium, or an obstructed
**Canvas** button. Run `pnpm exec playwright show-report tmp/veriss` to
inspect screenshots and JSON reports. A passing browser check can still
have an `unknown` result from veriss.

<details>
<summary>Visual model tests and optional image review</summary>

`just visual-model` compares the interaction model's prediction with a real
pointer gesture. [vlmkit](https://github.com/mizchi/vlmkit) can also check
claims about the screenshot. One test deliberately makes a false claim to
check that the reviewer rejects it.

Set `VLMKIT_REVIEWER` to `anthropic`, `openrouter`, `gemini`, or `claude-cli`.
Use the corresponding API key or a signed-in Claude CLI. Set `VLMKIT_MODEL`
to choose a model. With no reviewer available, image assertions are skipped.
See [reviewer configuration](e2e/vlm-reviewer.ts) for details.

With `just dev` running, use `just vlm-integrity` to check three viewport sizes
or `just vlm-snapshot` to capture and compare screenshots.

</details>

## License

MIT
