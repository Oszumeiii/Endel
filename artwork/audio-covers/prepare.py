"""Export generated audio covers as compact 512px WebP assets and a review sheet.

Run from repository root with marketing/appstore/.venv/bin/python.
Original generated PNGs remain unchanged. No image content is redrawn.
"""
import hashlib
import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageOps, ImageStat

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
sources = json.loads((HERE / 'generated-sources.json').read_text())
dest = ROOT / 'assets/images/audio_covers'
dest.mkdir(parents=True, exist_ok=True)
results = []
for track_id, source in sources.items():
    output = dest / f'{track_id}.webp'
    with Image.open(source) as original:
        image = ImageOps.exif_transpose(original).convert('RGB')
        assert image.width == image.height, (track_id, image.size)
        image = image.resize((512, 512), Image.Resampling.LANCZOS)
        image.save(output, 'WEBP', quality=88, method=6)
    with Image.open(output) as image:
        image.load()
        assert image.size == (512, 512) and image.mode == 'RGB'
        assert max(ImageStat.Stat(image.resize((64, 64))).stddev) > 8
    results.append({'track': track_id, 'asset': str(output.relative_to(ROOT)),
                    'size': [512, 512], 'bytes': output.stat().st_size,
                    'sha256': hashlib.sha256(output.read_bytes()).hexdigest()})

assert len({item['sha256'] for item in results}) == len(results), 'Duplicate cover images'

groups = ['relax', 'focus', 'sleep', 'activity', 'adhd']
sheet = Image.new('RGB', (1264, 1244), '#111222')
draw = ImageDraw.Draw(sheet)
font = ImageFont.truetype(str(ROOT / 'assets/fonts/Roboto/Roboto-Medium.ttf'), 14)
small = ImageFont.truetype(str(ROOT / 'assets/fonts/Roboto/Roboto-Regular.ttf'), 12)
for row, group in enumerate(groups):
    ids = [item for item in sources if item.startswith(group + '_')]
    draw.text((20, 18 + row * 244), group.upper(), font=font, fill='#cbb8ff')
    for col, track_id in enumerate(ids):
        x, y = 20 + col * 208, 46 + row * 244
        with Image.open(dest / f'{track_id}.webp') as image:
            image = image.resize((184, 184), Image.Resampling.LANCZOS)
            sheet.paste(image, (x, y))
        label = track_id.removeprefix(group + '_').replace('_', ' ')
        while draw.textlength(label, font=small) > 190:
            label = label[:-2]
        draw.text((x, y + 192), label, font=small, fill='#e0dbea')
sheet.save(HERE / 'contact-sheet.jpg', quality=92)
(HERE / 'manifest.json').write_text(json.dumps(results, indent=2) + '\n')
print(f'Exported and validated {len(results)} covers; review sheet updated.')
