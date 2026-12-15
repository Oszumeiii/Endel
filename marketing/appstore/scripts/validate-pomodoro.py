"""Validate store PNGs and build a labeled contact sheet. Requires Pillow."""
import json
import hashlib
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageStat

ROOT = Path(__file__).resolve().parents[1]
config = json.loads((ROOT / 'pomodoro.design.json').read_text())
manifest = json.loads((ROOT / 'output/pomodoro/render-manifest.json').read_text())
accepted_iphone = {(1320, 2868), (1290, 2796), (1260, 2736),
                   (1206, 2622), (1179, 2556), (1284, 2778), (1242, 2688)}
expected = (config['width'], config['height'])
assert expected == (1320, 2868)
assert len(manifest['files']) == len(config['slides'])
results = []
for item in manifest['files']:
    file = ROOT / 'output/pomodoro' / item['filename']
    if item.get('capture'):
        assert hashlib.sha256((ROOT / 'captures' / item['capture']).read_bytes()).hexdigest() == item['captureSha256'], 'Source changed since rendering'
    with Image.open(file) as image:
        image.load()
        assert image.format == 'PNG', file
        assert image.size == expected, (file, image.size)
        assert image.mode == 'RGB', (file, image.mode, 'must not contain alpha')
        assert max(ImageStat.Stat(image.resize((128, 128))).stddev) > 10, 'Blank image'
        if item.get('natural'):
            w, h = item['natural']
            rw, rh = item['rendered']
            assert abs(w / h - rw / rh) < .002, 'Screenshot aspect ratio changed'
        results.append({'file': file.name, 'size': list(image.size), 'mode': image.mode,
                        'bytes': file.stat().st_size, 'passed': True})
# Contact sheet is a preview, not an upload asset.
thumb = (396, 860)
gap, label = 24, 34
sheet = Image.new('RGB', (2 * thumb[0] + 3 * gap, ((len(manifest['files']) + 1) // 2) * (thumb[1] + label + gap) + gap), '#eae8f0')
draw = ImageDraw.Draw(sheet)
font = ImageFont.truetype(str(ROOT / 'source/fonts/Roboto-Medium.ttf'), 17)
for index, item in enumerate(manifest['files']):
    x = gap + (index % 2) * (thumb[0] + gap)
    y = gap + (index // 2) * (thumb[1] + label + gap)
    with Image.open(ROOT / 'output/pomodoro' / item['filename']) as image:
        image.thumbnail(thumb, Image.Resampling.LANCZOS)
        sheet.paste(image, (x, y))
    draw.text((x + 4, y + thumb[1] + 9), item['filename'].replace('.png', ''), font=font, fill='#292339')
sheet.save(ROOT / 'output/pomodoro/contact-sheet.png')
(ROOT / 'output/pomodoro/validation.json').write_text(json.dumps({'passed': True, 'files': results}, indent=2))
print(f'Validated {len(results)} RGB PNGs at {expected[0]} × {expected[1]}; contact sheet created.')

# A complete editable bundle with relative paths preserved.
from zipfile import ZipFile, ZIP_DEFLATED
out = ROOT / 'output/pomodoro'
with ZipFile(out / 'pomodoro-editable.zip', 'w', ZIP_DEFLATED) as archive:
    sources = [ROOT / 'pomodoro.design.json', ROOT / 'capture_pomodoro_test.dart', ROOT / 'package.json', ROOT / 'package-lock.json', ROOT / 'requirements.txt', ROOT / 'POMODORO.md']
    sources += [ROOT / 'source/pomodoro-marketing.html', ROOT / 'source/01-pomodoro-focus.html', ROOT / 'source/02-pomodoro-rhythms.html']
    sources += [ROOT / 'source/pomodoro-marketing.css']
    sources += list((ROOT / 'source/fonts').glob('*.ttf'))
    sources += [ROOT / 'scripts/render-pomodoro.mjs', ROOT / 'scripts/validate-pomodoro.py']
    sources += [ROOT / 'captures/pomodoro.png', ROOT / 'captures/pomodoro-modes.png']
    for source in sources:
        archive.write(source, source.relative_to(ROOT))
with ZipFile(out / 'pomodoro-pngs.zip', 'w', ZIP_DEFLATED) as archive:
    for item in manifest['files']:
        archive.write(out / item['filename'], item['filename'])
print('Created PNG and editable source bundles.')
