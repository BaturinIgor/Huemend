# Dec 20: energy marathon + generator boost (Igor's ideas).
K = ["marathon.title", "marathon.desc", "boost.hint"]
R = {
"en": ["Energy marathon", "Spend energy before time runs out: every step pays!", "Boost: each tap costs more energy, the item comes out higher"],
"ru": ["Энергомарафон", "Трать энергию, пока идёт время: каждая ступень даёт награду!", "Буст: тап стоит больше энергии, предмет выходит выше уровнем"],
"de": ["Energie-Marathon", "Verbrauche Energie, solange die Zeit läuft: Jede Stufe zahlt sich aus!", "Boost: Jeder Tipp kostet mehr Energie, das Teil kommt eine Stufe höher"],
"fr": ["Marathon d'énergie", "Dépense ton énergie avant la fin : chaque palier rapporte !", "Boost : chaque tap coûte plus d'énergie, l'objet sort plus haut"],
"es": ["Maratón de energía", "¡Gasta energía antes de que acabe el tiempo: cada paso da premio!", "Impulso: cada toque cuesta más energía y el objeto sale de nivel más alto"],
"it": ["Maratona d'energia", "Spendi energia finché c'è tempo: ogni gradino ti premia!", "Boost: ogni tocco costa più energia, l'oggetto esce di livello più alto"],
"pt": ["Maratona de energia", "Gaste energia antes que o tempo acabe: cada etapa dá prêmio!", "Turbo: cada toque custa mais energia e o item sai de nível mais alto"],
"nl": ["Energiemarathon", "Gebruik energie zolang de tijd loopt: elke stap levert iets op!", "Boost: elke tik kost meer energie, het voorwerp komt hoger uit"],
"sv": ["Energimaraton", "Använd energi innan tiden tar slut: varje steg ger belöning!", "Boost: varje tryck kostar mer energi, föremålet blir en nivå högre"],
"pl": ["Maraton energii", "Wydawaj energię, póki trwa czas: każdy próg daje nagrodę!", "Wzmocnienie: każde stuknięcie kosztuje więcej energii, przedmiot wychodzi wyższy"],
"tr": ["Enerji maratonu", "Süre bitmeden enerji harca: her basamak ödül verir!", "Güçlendirme: her dokunuş daha çok enerji harcar, eşya daha yüksek seviyede çıkar"],
"uk": ["Енергомарафон", "Витрачай енергію, поки йде час: кожна сходинка дає нагороду!", "Буст: тап коштує більше енергії, предмет виходить вищого рівня"],
"ar": ["ماراثون الطاقة", "أنفق الطاقة قبل انتهاء الوقت: كل درجة لها جائزة!", "تعزيز: كل نقرة تكلّف طاقة أكثر ويخرج العنصر بمستوى أعلى"],
"id": ["Maraton energi", "Habiskan energi sebelum waktu habis: setiap tahap ada hadiahnya!", "Boost: tiap ketukan butuh energi lebih, item keluar lebih tinggi"],
"th": ["มาราธอนพลังงาน", "ใช้พลังงานก่อนหมดเวลา ทุกขั้นมีรางวัล!", "บูสต์: แตะแต่ละครั้งใช้พลังงานมากขึ้น ไอเทมออกมาระดับสูงขึ้น"],
"vi": ["Marathon năng lượng", "Tiêu năng lượng trước khi hết giờ: mỗi bậc đều có thưởng!", "Tăng tốc: mỗi lần chạm tốn thêm năng lượng, vật phẩm ra cấp cao hơn"],
"ja": ["エネルギーマラソン", "時間内にエネルギーを使おう：段階ごとにごほうび！", "ブースト：タップのエネルギーが増え、アイテムのレベルが上がる"],
"ko": ["에너지 마라톤", "시간 안에 에너지를 써요: 단계마다 보상이 있어요!", "부스트: 탭마다 에너지를 더 쓰고 더 높은 단계 아이템이 나와요"],
"zh-Hans": ["能量马拉松", "在时间结束前消耗能量：每一阶都有奖励！", "加速：每次点击消耗更多能量，产出更高级的物品"],
"zh-Hant": ["能量馬拉松", "在時間結束前消耗能量：每一階都有獎勵！", "加速：每次點擊消耗更多能量，產出更高級的物品"],
"hi": ["ऊर्जा मैराथन", "समय खत्म होने से पहले ऊर्जा खर्च करें: हर कदम पर इनाम!", "बूस्ट: हर टैप में ज़्यादा ऊर्जा, चीज़ ऊँचे स्तर की निकलती है"],
"ms": ["Maraton tenaga", "Belanjakan tenaga sebelum masa tamat: setiap tahap ada ganjaran!", "Galakan: setiap ketikan guna lebih tenaga, item keluar lebih tinggi"],
}
L = {l: dict(zip(K, v)) for l, v in R.items()}
