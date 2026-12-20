#!/usr/bin/env python3
"""Cuts the Dec 20 evening art (white background) into sprites: bubble, boost icon,
ladder header, 1+1 offer, paint burst frames. usage: cut_white2.py RAW_DIR SPRITES_DIR"""
import sys, os
import numpy as np
from PIL import Image
from scipy import ndimage

def white_mask(a, thr=238):
    w = (a[..., :3].min(axis=2) >= thr)
    lab, n = ndimage.label(w)
    border = set(np.unique(np.r_[lab[0], lab[-1], lab[:, 0], lab[:, -1]])) - {0}
    return np.isin(lab, list(border))

def cut_all(a):
    """Everything that is not the border-connected white, filled, cropped to its bbox."""
    fg = ~white_mask(a)
    fg = ndimage.binary_opening(fg, iterations=1)
    keep = ndimage.binary_fill_holes(fg)
    al = ndimage.gaussian_filter(keep.astype(np.float32), 0.7)
    ys, xs = np.where(keep)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    return np.dstack([a, (al * 255).astype(np.uint8)])[y0:y1, x0:x1].copy()

def save(rgba, path, size):
    im = Image.fromarray(rgba) if isinstance(rgba, np.ndarray) else rgba
    im.thumbnail((size, size), Image.LANCZOS)
    im.save(path, 'WEBP', quality=90, method=4)

raw, out = sys.argv[1], sys.argv[2]
load = lambda n: np.asarray(Image.open(os.path.join(raw, n + '.png')).convert('RGB'))

# bubble: the light middle becomes see-through, the rainbow rim stays
b = cut_all(load('merge_bubble'))
h, w = b.shape[:2]
yy, xx = np.mgrid[0:h, 0:w]
r = np.hypot((yy - h / 2) / (h / 2), (xx - w / 2) / (w / 2))
light = b[..., :3].astype(np.float32).mean(axis=2) / 255
t = np.clip((0.86 - r) / 0.1, 0, 1) * np.clip((light - 0.78) / 0.12, 0, 1)
b[..., 3] = (b[..., 3] * (1 - 0.78 * t)).astype(np.uint8)
save(b, os.path.join(out, 'merge_bubble.webp'), 256)

save(cut_all(load('icon_boost')), os.path.join(out, 'icon_boost.webp'), 160)
save(cut_all(load('offer_oneplus')), os.path.join(out, 'offer_oneplus.webp'), 360)

im = Image.open(os.path.join(raw, 'ladder_header.png')).convert('RGB')
im.thumbnail((900, 900), Image.LANCZOS)
im.save(os.path.join(out, 'ladder_header.webp'), 'WEBP', quality=86, method=4)

p = load('vfx_paint_burst')
W = p.shape[1] // 4
for i in range(4):
    save(cut_all(p[:, i * W:(i + 1) * W].copy()), os.path.join(out, f'paint_burst_{i}.webp'), 200)
print('ok')
