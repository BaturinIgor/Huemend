"""Merge all language dicts into Huemend/Resources/l10n.json. Run from the repo root."""
import sys, json, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from en_ru import EN, RU
import eu1, eu2, as1, as2, shop, fix1, story1, story2, fix2, fix3, fix4, fix5, fix6, fix7, fix8, fix9, fix10, fix11, fix12, fix13, fix14, fix15, fix16, fix17, fix18, fix19, fix20, fix21, fix22, fix23, fix24, fix25, fix26, fix27, fix28, fix29, fix30, fix31, fix32
out = {"en": dict(EN), "ru": dict(RU)}
for m in (eu1, eu2, as1, as2):
    out.update({k: dict(v) for k, v in m.L.items()})
for m in (shop, fix1, story1, story2, fix2, fix3, fix4, fix5, fix6, fix7, fix8, fix9, fix10, fix11, fix12, fix13, fix14, fix15, fix16, fix17, fix18, fix19, fix20, fix21, fix22, fix23, fix24, fix25, fix26, fix27, fix28, fix29, fix30, fix31, fix32):
    for l, d in m.L.items():
        out[l].update(d)
# zh-Hant: Simplified characters that slipped through the converter
fixmap = {"订": "訂", "盘": "盤", "带": "帶", "吗": "嗎", "看视频": "看影片", "視頻": "影片", "体": "體", "头": "頭", "块": "塊", "后": "後", "为": "為", "里": "裡", "么": "麼", "过": "過"}
for k, v in out["zh-Hant"].items():
    for a, b in fixmap.items():
        v = v.replace(a, b)
    out["zh-Hant"][k] = v
# Guard: placeholders must match English in type AND order unless the translation uses positions (%1$d).
# A swapped "%@ ... %d" crashes String(format:) (found in ws.rate, Dec 21).
import re
_pat = re.compile(r"%(\d\$)?([@dsf])")
for l in out:
    for k, v in out["en"].items():
        t = out[l].get(k)
        if t is None: continue
        mb = _pat.findall(t.replace("%%", ""))
        a = [m[1] for m in _pat.findall(v.replace("%%", ""))]
        b = [m[1] for m in mb]
        if any(m[0] for m in mb): b, a = sorted(b), sorted(a)
        assert a == b, f"placeholder mismatch {l} {k}: {v!r} vs {t!r}"
json.dump(out, open("Huemend/Resources/l10n.json", "w"), ensure_ascii=False, indent=0)
print(len(out), "languages")

# ATT prompt text per language (InfoPlist.strings, picked up by the Resources folder)
import fix2 as _f2
lp = {"zh-Hans": "zh-Hans", "zh-Hant": "zh-Hant", "pt": "pt-BR"}
for l, d in _f2.L.items():
    for folder in [lp.get(l, l)]:
        os.makedirs(f"Huemend/Resources/Loc/{folder}.lproj", exist_ok=True)
        open(f"Huemend/Resources/Loc/{folder}.lproj/InfoPlist.strings", "w").write(
            '"NSUserTrackingUsageDescription" = "%s";\n' % d["att"].replace('"', '\\"'))
