# Dec 22, round 11: the Golden Valley lap after the eighth location, a second big order for gems.
K = ["golden.title", "golden.progress", "golden.location.done", "golden.valley.done", "bigorder.extra"]
R = {
"en": ["Golden Valley", "In gold: %d of %d", "This place shines in gold! +5 max energy", "The whole valley is golden!", "One more big order"],
"ru": ["Золотая долина", "В золоте: %d из %d", "Это место сияет золотом! +5 к запасу энергии", "Вся долина в золоте!", "Ещё один большой заказ"],
"de": ["Goldenes Tal", "In Gold: %d von %d", "Dieser Ort glänzt golden! +5 max. Energie", "Das ganze Tal ist golden!", "Noch ein großer Auftrag"],
"fr": ["Vallée dorée", "En or : %d sur %d", "Ce lieu brille d'or ! +5 d'énergie max", "Toute la vallée est dorée !", "Encore une grande commande"],
"es": ["Valle dorado", "En oro: %d de %d", "¡Este lugar brilla en oro! +5 de energía máx.", "¡Todo el valle es dorado!", "Otro gran pedido"],
"it": ["Valle dorata", "In oro: %d di %d", "Questo posto brilla d'oro! +5 energia max", "Tutta la valle è dorata!", "Un altro grande ordine"],
"pt": ["Vale dourado", "Em ouro: %d de %d", "Este lugar brilha em ouro! +5 de energia máx.", "O vale inteiro está dourado!", "Mais um grande pedido"],
"nl": ["Gouden vallei", "In goud: %d van %d", "Deze plek glanst van goud! +5 max. energie", "De hele vallei is goud!", "Nog een grote bestelling"],
"sv": ["Gyllene dalen", "I guld: %d av %d", "Platsen glänser i guld! +5 max energi", "Hela dalen är gyllene!", "En stor beställning till"],
"pl": ["Złota dolina", "W złocie: %d z %d", "To miejsce lśni złotem! +5 do maks. energii", "Cała dolina jest złota!", "Jeszcze jedno duże zamówienie"],
"tr": ["Altın Vadi", "Altın: %d / %d", "Burası altın gibi parlıyor! +5 maks. enerji", "Bütün vadi altın oldu!", "Bir büyük sipariş daha"],
"uk": ["Золота долина", "У золоті: %d з %d", "Це місце сяє золотом! +5 до запасу енергії", "Уся долина в золоті!", "Ще одне велике замовлення"],
"ar": ["الوادي الذهبي", "بالذهب: %d من %d", "هذا المكان يلمع ذهبًا! +5 للطاقة القصوى", "الوادي كله صار ذهبيًا!", "طلب كبير آخر"],
"id": ["Lembah Emas", "Berlapis emas: %d dari %d", "Tempat ini berkilau emas! +5 energi maks", "Seluruh lembah berwarna emas!", "Satu pesanan besar lagi"],
"th": ["หุบเขาสีทอง", "เป็นสีทอง: %d จาก %d", "ที่นี่เปล่งประกายสีทอง! พลังงานสูงสุด +5", "ทั้งหุบเขาเป็นสีทองแล้ว!", "ออร์เดอร์ใหญ่อีกหนึ่ง"],
"vi": ["Thung lũng vàng", "Đã dát vàng: %d trên %d", "Nơi này rực ánh vàng! +5 năng lượng tối đa", "Cả thung lũng đã rực vàng!", "Thêm một đơn lớn"],
"ja": ["黄金の谷", "金色：%d／%d", "ここが金色に輝いた！最大エネルギー＋5", "谷じゅうが金色に！", "大きな注文をもう1つ"],
"ko": ["황금 골짜기", "금빛: %d / %d", "이곳이 금빛으로 빛나요! 최대 에너지 +5", "골짜기 전체가 금빛이에요!", "큰 주문 하나 더"],
"zh-Hans": ["金色山谷", "已镀金：%d / %d", "这里金光闪闪！能量上限 +5", "整个山谷都金灿灿了！", "再来一个大订单"],
"zh-Hant": ["金色山谷", "已鍍金：%d / %d", "這裡金光閃閃！能量上限 +5", "整個山谷都金燦燦了！", "再來一張大訂單"],
"hi": ["सुनहरी घाटी", "सोने में: %d / %d", "यह जगह सोने सी चमक रही है! अधिकतम ऊर्जा +5", "पूरी घाटी सुनहरी हो गई!", "एक और बड़ा ऑर्डर"],
"ms": ["Lembah Emas", "Bersalut emas: %d daripada %d", "Tempat ini berkilau emas! +5 tenaga maks", "Seluruh lembah sudah keemasan!", "Satu lagi pesanan besar"],
}
L = {l: dict(zip(K, v)) for l, v in R.items()}
