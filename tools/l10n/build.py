"""Merge all language dicts into Huemend/Resources/l10n.json. Run from the repo root."""
import sys, json, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from en_ru import EN, RU
import eu1, eu2, as1, as2, shop, fix1, story1, story2
out = {"en": dict(EN), "ru": dict(RU)}
for m in (eu1, eu2, as1, as2):
    out.update({k: dict(v) for k, v in m.L.items()})
for m in (shop, fix1, story1, story2):
    for l, d in m.L.items():
        out[l].update(d)
# zh-Hant: Simplified characters that slipped through the converter
fixmap = {"订": "訂", "盘": "盤", "带": "帶", "吗": "嗎", "看视频": "看影片", "視頻": "影片", "体": "體", "头": "頭", "块": "塊", "后": "後", "为": "為", "里": "裡", "么": "麼", "过": "過"}
for k, v in out["zh-Hant"].items():
    for a, b in fixmap.items():
        v = v.replace(a, b)
    out["zh-Hant"][k] = v
json.dump(out, open("Huemend/Resources/l10n.json", "w"), ensure_ascii=False, indent=0)
print(len(out), "languages")
