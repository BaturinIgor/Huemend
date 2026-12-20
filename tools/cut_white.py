#!/usr/bin/env python3
"""Cuts Gemini art drawn on a WHITE background (board v2, Dec 20) into webp sprites.
usage: cut_white.py RAW_DIR SPRITES_DIR"""
import sys, os
import numpy as np
from PIL import Image
from scipy import ndimage

def white_mask(a, thr=238):
    w = (a[..., :3].min(axis=2) >= thr)
    lab, n = ndimage.label(w)
    border = set(np.unique(np.r_[lab[0], lab[-1], lab[:, 0], lab[:, -1]])) - {0}
    return np.isin(lab, list(border))

def cut(path, inner_alpha=None):
    a = np.asarray(Image.open(path).convert('RGB')).astype(np.uint8)
    bg = white_mask(a)
    fg = ~bg
    lab, n = ndimage.label(ndimage.binary_dilation(fg, iterations=4))
    areas = ndimage.sum(fg, lab, range(1, n + 1))
    out = []
    for i in np.argsort([ndimage.find_objects(lab)[k][1].start for k in range(n)]):
        if areas[i] < max(areas) * 0.2: continue
        keep = fg & (lab == i + 1)
        keep = ndimage.binary_fill_holes(keep)
        al = ndimage.gaussian_filter(keep.astype(float), 0.7)
        ys, xs = np.where(keep)
        y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        rgba = np.dstack([a, (al * 255).astype(np.uint8)])[y0:y1, x0:x1].copy()
        if inner_alpha is not None:
            # glass: the light middle becomes see-through, the frosty rim stays
            h, w = rgba.shape[:2]
            yy, xx = np.mgrid[0:h, 0:w]
            d = np.minimum.reduce([yy, xx, h - 1 - yy, w - 1 - xx]) / min(h, w)
            light = rgba[..., :3].astype(float).mean(axis=2) / 255
            t = np.clip((d - 0.12) / 0.08, 0, 1)            # 0 at the rim, 1 inside
            k = 1 - t * (1 - inner_alpha) * np.clip((light - 0.75) / 0.15, 0, 1)
            rgba[..., 3] = (rgba[..., 3] * k).astype(np.uint8)
        out.append(Image.fromarray(rgba))
    return out

def save(im, path, size):
    im = im.copy(); im.thumbnail((size, size), Image.LANCZOS)
    im.save(path, 'WEBP', quality=90, method=6)

raw, out = sys.argv[1], sys.argv[2]
cells = cut(os.path.join(raw, 'board_cells.png'))
assert len(cells) == 2, len(cells)
save(cells[0], os.path.join(out, 'cell_light.webp'), 192)
save(cells[1], os.path.join(out, 'cell_dark.webp'), 192)
for name, size, ia in (('lock_ice', 224, 0.18), ('lock_box', 224, None), ('reward_chip', 240, None), ('order_bubble', 360, None)):
    ps = cut(os.path.join(raw, name + '.png'), ia)
    save(max(ps, key=lambda p: p.size[0] * p.size[1]), os.path.join(out, name + '.webp'), size)
print('ok')
