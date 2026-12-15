# RESONA — Main screen, Clock mode and Silk

A single English marketing screenshot at 1320 × 2868. The real Flutter main player is shown in Relax mode with Calm Ambient playing, the ring clock enabled and Silk manually selected. The original capture is preserved at 1206 × 2622; HTML adds the brand, headline, background and device frame.

Outputs are in `output/clock-silk/`: `01-main-clock-silk.png`, `contact-sheet.png` (preview), `clock-silk-editable.zip`, `validation.json` and `render-manifest.json`.

Edit `clock-silk.design.json`, `source/clock-silk.html` and `source/clock-silk.css`.

From `marketing/appstore`:

```sh
npm ci
npx playwright install chromium
node scripts/render-clock-silk.mjs
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt
.venv/bin/python scripts/validate-clock-silk.py
```

The source archive includes the capture and local fonts. Recapturing requires the full Flutter repository. From its root:

```sh
flutter test marketing/appstore/capture_clock_silk_test.dart --reporter expanded
```

The capture harness operates the real quick visual selector and Clock mode menu, verifies Silk is manually selected and checks the ring clock is present. Audio is stubbed for capture. App widgets are unchanged. Validation checks bounds, image proportions, PNG dimensions, RGB mode, original capture hash and visible image content.
