# RESONA — curated four-screenshot set

Four English marketing images, each 1320 × 2868, RGB PNG:

1. `01-your-daily-reset.png` — Resona overview, flowing sound sculpture with Focus / Relax / Sleep cards.
2. `02-find-your-focus.png` — Focus, concentric sound field and a single illuminated point.
3. `03-ease-into-sleep.png` — Sleep, moonlight and layered water lines.
4. `04-find-your-rhythm.png` — Pomodoro, a 25/5 dial with Pause / Breathe / Reset illustrations.

All four use editable HTML/CSS and vector artwork. No original app screenshots or device frames are used in the current set. The illustrations explain features and are not reproductions of app controls. The top-right screenshot counter has been removed throughout.

## Files

- `output/01-*.png` through `output/04-*.png`: the four individual export assets.
- `output/contact-sheet.png`: 2 × 2 review preview.
- `output/resona-appstore-pngs.zip`: exactly the four export PNGs.
- `output/resona-appstore-editable.zip`: active sources, config, fonts and rendering scripts.
- `output/render-manifest.json`, `output/validation.json`: layout and image validation.
- `archive/previous-set/`: previous seven-image set, excluded from current delivery archives.

## Edit and render

`design.json` defines the selected four slides, copy and accent colors.
`source/concept-hero.html`, `source/concept-orbit.html`, `source/concept-night.html` and `source/concept.css` define the overview, focus and sleep illustrations.
`source/pomodoro.html` and `source/pomodoro.css` define the timer and break cards.
`source/style.css` supplies fonts and shared branding.

From `marketing/appstore`:

```sh
npm ci
npx playwright install chromium
node scripts/render.mjs
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt
.venv/bin/python scripts/validate.py
```

Rendering uses a 440 × 956 logical canvas at 3× resolution. Validation checks the four configured files, RGB PNG format, pixel dimensions, nonblank artwork and layout bounds. The original capture harness remains available for future work but is not part of this design set.
