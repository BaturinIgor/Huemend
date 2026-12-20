#!/usr/bin/env python3
"""Cuts Igor's Gemini sheets (magenta background) into game sprites.
usage: cut_art.py RAW_DIR OUT_DIR [--preview DIR]
Each sheet in SPEC is keyed, split into pieces (rows top->bottom, left->right),
the expected count is checked and every piece is saved under its name."""
import sys, os, json
import numpy as np
from PIL import Image
from scipy import ndimage

def key(im):
    a = np.asarray(im.convert('RGB')).astype(np.int32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    mag = np.clip(((r + b) / 2 - g - 60) / 80.0, 0, 1) * ((r > 140) & (b > 140))
    bg = mag > 0.5
    return a, bg, mag

def alpha_out(a, keep, mag):
    al = keep.astype(float)
    al = ndimage.gaussian_filter(al, 0.8)
    al = np.minimum(al, 1 - 0.85 * mag * (al < 0.999))
    out = a.astype(float)
    spill = np.minimum(out[..., 0], out[..., 2]) - out[..., 1]
    edge = (al < 0.999) & (al > 0) | (spill > 50) & keep
    lim = out[..., 1] + 30
    out[..., 0] = np.where(edge & (spill > 30), np.minimum(out[..., 0], lim + 30), out[..., 0])
    out[..., 2] = np.where(edge & (spill > 30), np.minimum(out[..., 2], lim), out[..., 2])
    return np.dstack([out.clip(0, 255).astype(np.uint8), (al.clip(0, 1) * 255).astype(np.uint8)])

def pieces(path, join=6, minfrac=0.08):
    im = Image.open(path)
    a, bg, mag = key(im)
    fg = ~bg
    fg = ndimage.binary_opening(fg, iterations=1)
    grown = ndimage.binary_dilation(fg, iterations=join)
    lab, n = ndimage.label(grown)
    objs = ndimage.find_objects(lab)
    areas = ndimage.sum(fg, lab, range(1, n + 1))
    big = max(areas) if n else 0
    boxes = []
    for i, sl in enumerate(objs):
        if areas[i] < big * minfrac:
            continue
        boxes.append((sl, i + 1))
    # rows: cluster by vertical overlap
    boxes.sort(key=lambda t: (t[0][0].start + t[0][0].stop) / 2)
    rows = []
    for bx in boxes:
        cy = (bx[0][0].start + bx[0][0].stop) / 2
        if rows:
            last = rows[-1]
            top = min(b[0][0].start for b in last); bot = max(b[0][0].stop for b in last)
            if top <= cy <= bot:
                last.append(bx); continue
        rows.append([bx])
    out = []
    for row in rows:
        row.sort(key=lambda t: t[0][1].start)
        for sl, lid in row:
            keep = fg & (lab == lid)
            rgba = alpha_out(a, keep, mag)
            ys, xs = sl
            pad = 4
            y0, y1 = max(ys.start - pad, 0), min(ys.stop + pad, a.shape[0])
            x0, x1 = max(xs.start - pad, 0), min(xs.stop + pad, a.shape[1])
            crop = rgba[y0:y1, x0:x1].copy()
            # drop alpha outside this component
            m = ndimage.binary_dilation(keep, iterations=2)[y0:y1, x0:x1]
            crop[..., 3] = np.where(m, crop[..., 3], 0)
            out.append(Image.fromarray(crop))
    return out

def grid_pieces(path, rows, cols):
    im = Image.open(path)
    a, bg, mag = key(im)
    fg = ndimage.binary_opening(~bg, iterations=1)
    lab, n = ndimage.label(ndimage.binary_dilation(fg, iterations=3))
    areas = ndimage.sum(fg, lab, range(1, n + 1))
    keepids = [i + 1 for i in range(n) if areas[i] > 30]
    ys, xs = np.where(np.isin(lab, keepids) & fg)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    coms = ndimage.center_of_mass(fg, lab, keepids)
    cells = {}
    for lid, (cy, cx) in zip(keepids, coms):
        r = min(rows - 1, int((cy - y0) / (y1 - y0) * rows))
        c = min(cols - 1, int((cx - x0) / (x1 - x0) * cols))
        cells.setdefault((r, c), []).append(lid)
    out = []
    for r in range(rows):
        for c in range(cols):
            ids = cells.get((r, c))
            if not ids:
                continue
            keep = fg & np.isin(lab, ids)
            yy, xx = np.where(keep)
            pad = 4
            ya, yb = max(yy.min() - pad, 0), min(yy.max() + pad, a.shape[0])
            xa, xb = max(xx.min() - pad, 0), min(xx.max() + pad, a.shape[1])
            rgba = alpha_out(a[ya:yb, xa:xb], keep[ya:yb, xa:xb], mag[ya:yb, xa:xb])
            m = ndimage.binary_dilation(keep[ya:yb, xa:xb], iterations=2)
            rgba[..., 3] = np.where(m, rgba[..., 3], 0)
            out.append(Image.fromarray(rgba))
    return out

def fit(img, size):
    img = img.copy()
    img.thumbnail((size, size), Image.LANCZOS)
    return img

CHAINS = ["paint", "flower", "bake", "fruit", "wood", "gem", "tea", "sea", "star"]
COLORS = ["red", "yellow", "blue", "orange", "green", "purple"]
LOCS = ["square", "meadow", "orchard", "yard", "cave", "teagarden", "harbor", "lighthouse"]
VILS = ["willow", "mira", "bun", "pip", "toby", "brick", "plume", "gus"]
VISITORS = ["hedgehog", "raccoon", "bunny", "duck", "squirrel", "frog"]

def spec():
    s = []  # (sheet, names|None, size)
    for c in CHAINS:
        s.append((f"chain_{c}", [f"{c}_{t}" for t in range(10)], 192))
        for col in COLORS:
            s.append((f"chain_{c}_{col}", [f"{c}_{t}_{col}" for t in range(10)], 192))
        s.append((f"gen_{c}", [f"gen_{c}_{t}" for t in range(5)], 224))
    for l in LOCS:
        for k in (1, 2):
            for st in ("broken", "fixed"):
                s.append((f"obj_{l}_{k}_{st}", [f"obj_{l}_{(k-1)*4+i}_{st}" for i in range(4)], 320))
        s.append((f"decor_{l}", [f"decor_{l}_{i}" for i in range(8)], 256))
    s.append(("board_tiles", ["tile_light", "tile_dark", "tile_glow", "tile_ok", "tile_bad", "tile_slot"], 192))
    s.append(("fog_layers", ["fog_2", "fog_1", "fog_ring"], 224))
    s.append(("gifts", [f"gift_{i}" for i in range(4)], 192))
    s.append(("chests", ["rchest_0", "rchest_1", "rchest_2", "rchest_3", "rchest_0_open", "rchest_1_open", "rchest_2_open", "rchest_3_open"], 256))
    s.append(("board_chests", [f"chest_{k}_{t}" for k in ("energy", "gems", "coins") for t in range(3)], 192))
    s.append(("icons_currency", ["ic_coin", "ic_coins", "ic_coinpile", "ic_gem", "ic_gems", "ic_energy", "ic_heart", "ic_star",
                                  "ic_key", "ic_ticket", "ic_hourglass", "ic_timer", "ic_trophy", "ic_crown", "ic_potion", "ic_gift"], 128))
    s.append(("icons_actions", ["ic_settings", "ic_cart", "ic_home", "ic_sound", "ic_mute", "ic_music", "ic_info", "ic_help",
                                 "ic_share", "ic_mail", "ic_daily", "ic_podium", "ic_quests", "ic_friends", "ic_play", "ic_video"], 128))
    s.append(("ui_bars", ["bar_empty", "bar_green", "bar_gold", "bar_blue", "tab_on", "tab_off", "toggle_on", "toggle_off",
                          "slider", "counter_plate", "btn_close", "btn_back"], 256))
    s.append(("ui_badges", ["badge_dot", "badge_ring", "badge_check", "badge_alert", "ic_lock", "ic_unlock",
                            "ribbon_flat", "ribbon_diag", "badge_burst"], 160))
    s.append(("ui_storage", ["storage_tray", "storage_basket", "storage_locked", "storage_sell"], 256))
    s.append(("ui_hud", ["hud_energy", "hud_coin", "hud_gem", "hud_star", "hud_avatar", "hud_bar", "hud_bar_rainbow", "hud_plus"], 512))
    s.append(("ui_order", ["order_card", "order_card_ready", "order_card_big", "order_slot", "order_check", "order_pill"], 400))
    s.append(("ui_buttons", ["btn_orange", "btn_orange_dark", "btn_grey", "btn_green", "btn_red", "btn_yellow", "btn_blue", "btn_purple",
                              "btn_round", "btn_round_ring", "btn_square", "btn_small"], 400))
    s.append(("ui_panels", ["panel", "panel_ribbon", "panel_dark", "panel_paper", "panel_tooltip", "panel_strip"], 640))
    for v in VILS:
        sfx = ""
        for m in ("master", "joy", "sad"):
            s.append((f"vil_{v}_{m}{sfx}", [f"vil_{v}_{m}"], 512))
    for p in ("master", "happy", "cheer", "sad", "pointing", "surprised", "thinking", "wink", "sleep"):
        s.append((f"plum_{p}", [f"plum_{p}"], 512))
    for vz in VISITORS:
        s.append((f"visitor_{vz}", [f"visitor_{vz}"], 256))
        s.append((f"visitor_{vz}_happy", [f"visitor_{vz}_happy"], 256))
    s.append(("shop_gem_packs", [f"shop_gems_{i}" for i in range(6)], 256))
    s.append(("shop_energy", [f"shop_energy_{i}" for i in range(4)], 256))
    s.append(("shop_coin_packs", [f"shop_coins_{i}" for i in range(6)], 256))
    s.append(("shop_tags", ["tag_ribbon_gold", "tag_ribbon_teal", "tag_burst", "tag_corner", "tag_timer", "tag_strike"], 320))
    s.append(("piggy", [f"piggy_{i}" for i in range(4)], 320))
    for sk in ("chef", "pirate", "princess", "astronaut", "detective", "royal", "painter_diamond", "jackpot", "album"):
        s.append((f"plum_skin_{sk}", [f"plum_skin_{sk}"], 384))
    s.append(("offer_starter", ["offer_starter"], 512))
    s.append(("race_chests", [f"race_chest_{i}" for i in range(4)], 320))
    s.append(("race_chests_open", [f"race_chest_{i}_open" for i in range(4)], 320))
    s.append(("race_ui", ["race_banner", "race_bar", "race_chest_big", "race_plum"], 448))
    s.append(("wheel", ["wheel_disc", "wheel_hub"], 768))
    s.append(("wheel_parts", ["wheel_pointer", "wheel_paw", "wheel_stand", "wheel_bulb"], 384))
    s.append(("ui_milestones", ["ms_stone", "ms_stone_lit", "ms_gift", "ms_path", "ms_flag"], 256))
    s.append(("ui_quests", ["quest_row", "quest_row_done", "quest_chest", "quest_chest_open", "quest_flame", "quest_streak"], 320))
    s.append(("golden_hour", ["gh_sun", "gh_corner", "gh_clover"], 320))
    s.append(("ui_frenzy", ["frenzy_bar_empty", "frenzy_bar_fill", "frenzy_glow", "frenzy_ribbon", "frenzy_corner", "frenzy_burst"], 320))
    s.append(("ui_tutorial", ["tut_hand", "tut_hand_tap", "tut_arrow", "tut_ring"], 256))
    s.append(("icons_brushes", ["brush_1", "brush_3", "brush_jar", "brush_chest"], 192))
    s.append(("album_complete", ["album_complete_book", "album_complete_gold"], 512))
    s.append(("offer_lucky", ["lucky_clover", "lucky_gems"], 384))
    s.append(("offer_race_push", ["racepush_flag", "racepush_coins", "racepush_chest"], 384))
    s.append(("drip_drop", ["drip_red", "drip_blue", "drip_rainbow", "drip_trail", "drip_star", "drip_cup"], 192))
    s.append(("album_frames", [f"card_frame_{i}" for i in range(5)], 320))
    s.append(("album_back_joker", ["card_back", "card_joker", "card_dupe", "card_reward"], 320))
    s.append(("album_packs", [f"pack_{i}" for i in range(4)], 320))
    s.append(("album_packs_open1", [f"pack_{i}_open1" for i in range(4)], 320))
    s.append(("album_packs_open2", [f"pack_{i}_open2" for i in range(4)], 320))
    s.append(("trail_dice", [f"dice_{i}" for i in range(1, 7)], 160))
    s.append(("trail_token", ["trail_token"], 256))
    for i in range(1, 13):
        s.append((f"album_cover_{i:02d}", [f"album_cover_{i:02d}"], 384))
    for w in ("offer_brushes", "offer_joker", "offer_piggy", "offer_rescue", "offer_vip", "offer_album_bundle",
              "pinata_party", "banner_minigames", "album_set_page", "wheel_base", "wheel_jackpot", "gen_golden", "ui_album"):
        s.append((w, "WHOLE", 640))
    for single in ("gloom_master", "gloom_sad", "gloom_peek", "gloom_rainbow", "pinata", "rainbow_drop", "bubble", "logo", "critter_bird", "critter_butterfly", "critter_cat"):
        s.append((single, None, 512))
    return s

TUNE = {'fog_layers': (40, 0.02), 'obj_teagarden_1_broken': (30, 0.08), 'obj_teagarden_1_fixed': (30, 0.08)}

def main():
    raw, out = sys.argv[1], sys.argv[2]
    prev = sys.argv[sys.argv.index("--preview") + 1] if "--preview" in sys.argv else None
    only = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else None
    os.makedirs(out, exist_ok=True)
    report = {}
    for sheet, names, size in spec():
        if only and sheet not in only:
            continue
        p = os.path.join(raw, sheet + ".png")
        if not os.path.exists(p):
            report[sheet] = "missing"; continue
        if names == "WHOLE":
            im = Image.open(p); a, bg, mag = key(im)
            fg = ndimage.binary_opening(~bg, iterations=1)
            ys, xs = np.where(fg)
            rgba = alpha_out(a, fg, mag)[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
            fit(Image.fromarray(rgba), size).save(os.path.join(out, sheet + ".png"), optimize=True)
            report[sheet] = "1/1"; continue
        if sheet.startswith('chain_'):
            ps = grid_pieces(p, 2, 5)
        elif sheet.startswith('gen_'):
            ps = grid_pieces(p, 1, 5)
        elif sheet == 'fog_layers':
            ps = grid_pieces(p, 1, 3)
        else:
            j, mf = TUNE.get(sheet, (6, 0.08))
            ps = pieces(p, j, mf)
        if names is None:
            ps = [max(ps, key=lambda im: im.size[0] * im.size[1])]
            names = [sheet]
        if len(names) == 1 and len(ps) > 1:
            ps = [max(ps, key=lambda im: im.size[0] * im.size[1])]
        ok = len(ps) == len(names)
        report[sheet] = f"{len(ps)}/{len(names)}" + ("" if ok else " MISMATCH")
        for nm, im in zip(names, ps):
            fit(im, size).save(os.path.join(out, nm + ".png"), optimize=True)
        if prev:
            os.makedirs(prev, exist_ok=True)
            W = 120
            sheetim = Image.new("RGBA", (W * max(1, len(ps)), W + 14), (40, 40, 40, 255))
            for i, im in enumerate(ps):
                t = fit(im, W - 4); sheetim.alpha_composite(t, (i * W + 2, 2))
            sheetim.convert("RGB").save(os.path.join(prev, sheet + ".png"))
    for k, v in report.items():
        if v != f"{v.split('/')[0]}/{v.split('/')[0]}" :
            print(k, v)
    print("sheets", len(report), "bad", sum(1 for v in report.values() if "MISMATCH" in v or v == "missing"))

if __name__ == "__main__":
    main()
