# RESONA Pomodoro marketing screenshots

Two English PNGs at 1320 × 2868, rendered from editable HTML/CSS. Outputs live in `output/pomodoro/`.

- `01-pomodoro-focus.png`: the real player, with a 25 minute focus / 5 minute rest editorial annotation.
- `02-pomodoro-rhythms.png`: the real rhythm selector, with Classic, Deep focus and Ultradian visible. Flowtime and both Micro modes are available by scrolling in the app.
- `contact-sheet.png`: review preview only.
- `pomodoro-pngs.zip`: the two individual exports.
- `pomodoro-editable.zip`: template, CSS, local fonts, capture files, design config and reusable scripts.

The original Flutter captures remain intact at 1206 × 2622. Device frames and editorial captions are separate HTML elements. Audio is stubbed only in the capture harness; the application widgets are unchanged. Source captures were inspected visually. No app interface was generated or redrawn.

Copy and layout are configured in `pomodoro.design.json`, `source/pomodoro-marketing.html` and `source/pomodoro-marketing.css`. The existing four-image set is managed separately.

## Render

From `marketing/appstore`:

```sh
npm ci
npx playwright install chromium
node scripts/render-pomodoro.mjs
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt
.venv/bin/python scripts/validate-pomodoro.py
```

The editable archive includes the original captures so rendering works independently. To recapture from the full Flutter repository, run:

```sh
flutter test marketing/appstore/capture_pomodoro_test.dart --reporter expanded
```

Validation checks PNG dimensions, RGB mode, image content, original capture hashes, aspect ratio, text overflow and canvas bounds.
