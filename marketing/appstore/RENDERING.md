# RESONA App Store screenshots

Six English marketing images at **1320 × 2868**, RGB PNG, with original Flutter UI preserved inside iPhone-style frames.

- `output/01-*.png` through `output/06-*.png`: upload assets.
- `output/contact-sheet.png`: preview only; do not upload as a screenshot.
- `source/*.html`, `source/style.css`, `source/fonts/`: editable design source.
- `design.json`: headlines, captions, screenshot selection, accent colors and device angles.
- `captures/*.png`: original 1206 × 2622 Flutter widget captures; not AI-generated UI.
- `output/render-manifest.json` and `output/validation.json`: rendering and image checks.

## Re-render designs

From `marketing/appstore`:

```sh
npm ci
npx playwright install chromium
node scripts/render.mjs
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python scripts/validate.py
```

The included dependencies are pinned in `package-lock.json`. This edition uses a 440 × 956 logical canvas rendered at 3×. Keep the export size at 1320 × 2868 unless adapting both the template and renderer.

## Refresh actual app captures

From the Flutter project root on macOS:

```sh
flutter test marketing/appstore/capture_test.dart --reporter expanded
```

The harness renders the application's production widgets, loads the original Roboto/Material icon fonts and macOS system monospace font, selects modes through the real cubit, and opens the real tuning and visual-selection sheets. A silent test audio service is used to capture the playing state without playing audio; no listening-history data or user preferences are fabricated. Capture preferences are in-memory test values. Animations are frozen at a representative frame. The app source and UI are unchanged.

After recapturing, run the renderer and validator again. Screenshots retain their original proportions (`width: 100%; height: auto`); only the outer phone frame clips the physical screen corners. The decorative island and home indicator sit in the captured safe areas.

## Store specification reference

Apple's accepted large-iPhone screenshot sizes include 1320 × 2868 (portrait). Checked 2026-12-04:
https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/

These six files form one large-iPhone set, not a complete submission for every device family. Add the device sets required by the current App Store Connect submission form (including iPad if supported). No store upload is performed.
