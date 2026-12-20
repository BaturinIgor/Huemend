"""Merge all language dicts into Huemend/Resources/l10n.json. Run from the repo root."""
import sys, json, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from en_ru import EN, RU
import eu1, eu2, as1, as2, shop
out = {"en": dict(EN), "ru": dict(RU)}
for m in (eu1, eu2, as1, as2):
    out.update({k: dict(v) for k, v in m.L.items()})
for m in (shop,):
    for l, d in m.L.items():
        out[l].update(d)
json.dump(out, open("Huemend/Resources/l10n.json", "w"), ensure_ascii=False, indent=0)
print(len(out), "languages")
