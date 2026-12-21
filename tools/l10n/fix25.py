# Dec 21: wardrobe labels + collection steps.
K = ["wardrobe.wear", "wardrobe.worn", "wardrobe.base", "wardrobe.coll", "wardrobe.step", "wardrobe.pct", "wardrobe.claim"]
R = {
"en": ["Wear", "Worn", "Everyday", "Collection", "Outfits: %d", "+%d%% coins", "Claim"],
"ru": ["Надеть", "Надет", "Обычный", "Коллекция", "Нарядов: %d", "+%d%% монет", "Забрать"],
"de": ["Anziehen", "Getragen", "Alltag", "Sammlung", "Outfits: %d", "+%d%% Münzen", "Abholen"],
"fr": ["Porter", "Porté", "Habituel", "Collection", "Tenues : %d", "+%d%% pièces", "Prendre"],
"es": ["Poner", "Puesto", "Diario", "Colección", "Trajes: %d", "+%d%% monedas", "Recoger"],
"it": ["Indossa", "Indossato", "Solito", "Collezione", "Abiti: %d", "+%d%% monete", "Ritira"],
"pt": ["Vestir", "Vestido", "Do dia", "Coleção", "Roupas: %d", "+%d%% moedas", "Pegar"],
"nl": ["Aantrekken", "Aan", "Gewoon", "Collectie", "Outfits: %d", "+%d%% munten", "Ophalen"],
"sv": ["Ta på", "På", "Vardag", "Samling", "Kläder: %d", "+%d%% mynt", "Hämta"],
"pl": ["Załóż", "Założony", "Codzienny", "Kolekcja", "Stroje: %d", "+%d%% monet", "Odbierz"],
"tr": ["Giy", "Giyildi", "Günlük", "Koleksiyon", "Kıyafet: %d", "+%%%d altın", "Al"],
"uk": ["Вдягти", "Вдягнено", "Звичайний", "Колекція", "Вбрань: %d", "+%d%% монет", "Забрати"],
"ar": ["ارتداء", "مُرتدى", "يومي", "المجموعة", "الأزياء: %d", "+%d%% عملات", "استلام"],
"id": ["Pakai", "Dipakai", "Harian", "Koleksi", "Pakaian: %d", "+%d%% koin", "Ambil"],
"th": ["สวม", "สวมอยู่", "ปกติ", "คอลเลกชัน", "ชุด: %d", "+%d%% เหรียญ", "รับ"],
"vi": ["Mặc", "Đang mặc", "Thường ngày", "Bộ sưu tập", "Trang phục: %d", "+%d%% xu", "Nhận"],
"ja": ["着る", "着用中", "ふだん着", "コレクション", "衣装：%d", "コイン+%d%%", "受け取る"],
"ko": ["입기", "착용 중", "평상복", "컬렉션", "의상: %d", "코인 +%d%%", "받기"],
"zh-Hans": ["穿上", "已穿", "日常", "收藏", "服装：%d", "金币+%d%%", "领取"],
"zh-Hant": ["穿上", "已穿", "日常", "收藏", "服裝：%d", "金幣+%d%%", "領取"],
"hi": ["पहनें", "पहना", "रोज़ का", "संग्रह", "पोशाकें: %d", "+%d%% सिक्के", "लें"],
"ms": ["Pakai", "Dipakai", "Harian", "Koleksi", "Pakaian: %d", "+%d%% syiling", "Ambil"],
}
for l, v in R.items(): assert len(v) == len(K), (l, len(v))
L = {l: dict(zip(K, v)) for l, v in R.items()}

# r10: shop "first purchase" caption under the ×2 gem tiles.
F = {"en": "First purchase", "ru": "Первая покупка", "de": "Erster Kauf", "fr": "1er achat", "es": "Primera compra",
     "it": "Primo acquisto", "pt": "Primeira compra", "nl": "Eerste aankoop", "sv": "Första köpet", "pl": "Pierwszy zakup",
     "tr": "İlk satın alma", "uk": "Перша покупка", "ar": "أول شراء", "id": "Pembelian pertama", "th": "ซื้อครั้งแรก",
     "vi": "Lần mua đầu", "ja": "初回購入", "ko": "첫 구매", "zh-Hans": "首次购买", "zh-Hant": "首次購買",
     "hi": "पहली खरीद", "ms": "Pembelian pertama"}
for l, v in F.items(): L[l]["shop.first"] = v
# r10 (parents / App Review): no casino word in English.
L["en"].update({"mg.jackpot": "GRAND PRIZE!", "mg.pity": "The grand prize is sure within %d plays.",
                "lottery.luck": "Luck %d/%d: the 10th draw wins the grand prize", "lottery.jackpot": "Grand prize!"})

# r10 crash fix: ws.rate is called with (Int, String); languages that put the time first need positions.
for l, v in {"tr": "%2$@ başına %1$d", "ja": "%2$@ごとに%1$d", "ko": "%2$@마다 %1$d", "zh-Hans": "每%2$@产出%1$d",
             "zh-Hant": "每%2$@產出%1$d", "hi": "हर %2$@ में %1$d"}.items():
    L[l]["ws.rate"] = v
