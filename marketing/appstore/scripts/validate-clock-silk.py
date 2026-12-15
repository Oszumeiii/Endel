"""Validate and package the main-screen Clock mode / Silk marketing asset."""
import hashlib
import json
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
from PIL import Image, ImageDraw, ImageFont, ImageStat

ROOT = Path(__file__).resolve().parents[1]
config = json.loads((ROOT / 'clock-silk.design.json').read_text())
out = ROOT / config['output']
manifest = json.loads((out / 'render-manifest.json').read_text())
expected = (config['width'], config['height'])
assert expected == (1320, 2868)
assert len(manifest['files']) == len(config['slides']) == 1
results = []
for item in manifest['files']:
    capture = ROOT / 'captures' / item['capture']
    assert hashlib.sha256(capture.read_bytes()).hexdigest() == item['captureSha256']
    assert not item['bad'], item['bad']
    nw, nh = item['natural']
    rw, rh = item['rendered']
    assert abs(nw / nh - rw / rh) < .002, 'Capture proportions changed'
    file = out / item['filename']
    with Image.open(file) as image:
        image.load()
        assert image.format == 'PNG' and image.mode == 'RGB'
        assert image.size == expected
        assert max(ImageStat.Stat(image.resize((128, 128))).stddev) > 10
        preview = Image.new('RGB', (444, 942), '#eae8f0')
        image.thumbnail((396, 860), Image.Resampling.LANCZOS)
        preview.paste(image, (24, 24))
        font = ImageFont.truetype(str(ROOT / 'source/fonts/Roboto-Medium.ttf'), 17)
        ImageDraw.Draw(preview).text((28, 899), 'Main screen · Clock mode · Silk', font=font, fill='#292339')
        preview.save(out / 'contact-sheet.png')
        results.append({'file': file.name, 'size': list(expected), 'mode': 'RGB', 'bytes': file.stat().st_size, 'passed': True})
(out / 'validation.json').write_text(json.dumps({'passed': True, 'files': results}, indent=2))
sources = ['clock-silk.design.json', 'CLOCK-SILK.md', 'capture_clock_silk_test.dart', 'package.json', 'package-lock.json', 'requirements.txt', 'source/clock-silk.html', 'source/clock-silk.css', 'source/01-main-clock-silk.html', 'scripts/render-clock-silk.mjs', 'scripts/validate-clock-silk.py', 'captures/main-clock-silk.png']
with ZipFile(out / 'clock-silk-editable.zip', 'w', ZIP_DEFLATED) as archive:
    for relative in sources:
        archive.write(ROOT / relative, relative)
    for file in (ROOT / 'source/fonts').glob('*.ttf'):
        archive.write(file, file.relative_to(ROOT))
print('Validated 1320 × 2868 RGB PNG, unchanged capture and layout; preview and editable bundle created.')
