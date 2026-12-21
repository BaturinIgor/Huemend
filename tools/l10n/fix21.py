# Dec 21: valley decorations tab (coin sink).
K = ["valley.decor", "valley.repair"]
R = {
"en": ["Decor", "Repairs"], "ru": ["Украшения", "Ремонт"], "de": ["Deko", "Reparatur"], "fr": ["Déco", "Réparations"],
"es": ["Decoración", "Reparar"], "it": ["Decori", "Riparazioni"], "pt": ["Enfeites", "Reparos"], "nl": ["Decoratie", "Herstel"],
"sv": ["Dekor", "Reparera"], "pl": ["Ozdoby", "Naprawy"], "tr": ["Süsler", "Onarım"], "uk": ["Прикраси", "Ремонт"],
"ar": ["زينة", "ترميم"], "id": ["Hiasan", "Perbaikan"], "th": ["ของตกแต่ง", "ซ่อมแซม"], "vi": ["Trang trí", "Sửa chữa"],
"ja": ["かざり", "修理"], "ko": ["장식", "수리"], "zh-Hans": ["装饰", "修复"], "zh-Hant": ["裝飾", "修復"], "hi": ["सजावट", "मरम्मत"], "ms": ["Hiasan", "Baik pulih"],
}
L = {l: dict(zip(K, v)) for l, v in R.items()}
