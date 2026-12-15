# RESONA audio cover artwork

30 individual covers represent the 30 bundled audio files. All 36 track entries
use artwork: the six Pomodoro entries reuse their corresponding Focus cover,
because they play the same audio. Each track declares `artworkAsset`; `copyWith`
preserves it when the registry creates the Pomodoro entries.

Artwork appears only in the track picker. The main player's now-playing capsule
keeps its original music / playing-status icon. Covers are independent of the
selected visual mode. Existing track-specific icons remain as a fallback for an
absent or unreadable image in the picker.

Images were created with the built-in `image_gen` tool, one generation per audio.
`prompts.json` contains the exact shared prompt and each scene prompt.
`generated-sources.json` records the original PNG source paths. Final project
assets are stored under `assets/images/audio_covers/` as 512 × 512 RGB WebP.
Original PNGs remain unchanged. No external image service is needed at runtime.

To export the local source PNGs, validate image dimensions and refresh the review
sheet, run from the repository root:

```sh
marketing/appstore/.venv/bin/python artwork/audio-covers/prepare.py
```

`manifest.json` records final paths, sizes and SHA-256 hashes.
`contact-sheet.jpg` is the complete labeled review preview.

## Validation

All 30 covers decode from the Flutter asset bundle at 512 × 512. Registry,
image bundle, fallback and header tests passed (6 tests), and the real-widget
capture passed (1 test). Static analysis of the affected code found no issues.
The complete player suite has 4 passing tests and 7 existing failures looking
for older settings, clock and visual-gallery controls. The same 7 failures
were reproduced against unmodified HEAD source in an isolated temporary project.
`validation.json` records the baseline commit and results.

`player-preview.png` and `tracks-preview.png` show the actual updated widgets.
`resona-audio-covers.zip` contains the 30 final covers, prompts and manifests.
