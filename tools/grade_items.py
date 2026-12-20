#!/usr/bin/env python3
"""Board pieces a bit juicier (Igor, Dec 20: "cheaper and duller than the genre"): +saturation, +contrast,
baked into the sprites so it costs nothing at run time. Idempotent via a marker file.
usage: grade_items.py SPRITES_DIR"""
import sys, os, re
from PIL import Image, ImageEnhance
d = sys.argv[1]
mark = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'sprites.graded')
done = set(open(mark).read().split()) if os.path.exists(mark) else set()
pat = re.compile(r'^((paint|flower|bake|fruit|wood|gem|tea|sea|star)_\d(_\w+)?|gen_\w+_\d|gen_golden|gift_\d|chest_\w+_\d|rainbow_drop|pinata)\.webp$')
n = 0
for f in sorted(os.listdir(d)):
    if not pat.match(f) or f in done: continue
    im = Image.open(os.path.join(d, f)).convert('RGBA')
    a = im.getchannel('A')
    rgb = im.convert('RGB')
    rgb = ImageEnhance.Color(rgb).enhance(1.22)
    rgb = ImageEnhance.Contrast(rgb).enhance(1.08)
    out = rgb.convert('RGBA'); out.putalpha(a)
    out.save(os.path.join(d, f), 'WEBP', quality=90, method=6)
    done.add(f); n += 1
open(mark, 'w').write('\n'.join(sorted(done)))
print('graded', n)
