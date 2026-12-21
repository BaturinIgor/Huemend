# Dec 22: luck meter now 15 draws; "grand prize" instead of "jackpot" everywhere (parent reviewer).
K = ["lottery.luck"]
R = {
"en": ["Luck %d/%d: the 15th draw wins the grand prize"],
"ru": ["Удача %d/%d: 15-й билет — главный приз"],
"de": ["Glück %d/%d: das 15. Los ist der Hauptpreis"],
"fr": ["Chance %d/%d : le 15e tirage est le gros lot"],
"es": ["Suerte %d/%d: el 15.º boleto es el gran premio"],
"it": ["Fortuna %d/%d: la 15ª pesca è il primo premio"],
"pt": ["Sorte %d/%d: o 15º sorteio é o prêmio máximo"],
"nl": ["Geluk %d/%d: de 15e trekking is de hoofdprijs"],
"sv": ["Tur %d/%d: femtonde dragningen är storvinsten"],
"pl": ["Szczęście %d/%d: 15. los to główna nagroda"],
"tr": ["Şans %d/%d: 15. çekiliş büyük ödül"],
"uk": ["Удача %d/%d: 15-й квиток — головний приз"],
"ar": ["الحظ %d/%d: السحبة الخامسة عشرة هي الجائزة الكبرى"],
"id": ["Untung %d/%d: tarikan ke-15 pasti hadiah utama"],
"th": ["โชค %d/%d: ครั้งที่ 15 ได้รางวัลใหญ่"],
"vi": ["May mắn %d/%d: lượt thứ 15 là giải lớn"],
"ja": ["運 %d/%d：15回目は特賞"],
"ko": ["행운 %d/%d: 15번째 뽑기는 대상"],
"zh-Hans": ["幸运 %d/%d：第15次必中大奖"],
"zh-Hant": ["幸運 %d/%d：第15次必中大獎"],
"hi": ["किस्मत %1$d/%2$d: 15वां टिकट बड़ा इनाम"],
"ms": ["Tuah %d/%d: cabutan ke-15 ialah hadiah utama"],
}
# "grand prize" wording everywhere: mg.jackpot, mg.pity, lottery.jackpot
G = {
"ru": ["ГЛАВНЫЙ ПРИЗ!", "Главный приз гарантирован через %d игр.", "Главный приз!"],
"de": ["HAUPTPREIS!", "Der Hauptpreis kommt sicher in %d Spielen.", "Hauptpreis!"],
"fr": ["GROS LOT !", "Le gros lot est garanti dans %d parties.", "Gros lot !"],
"es": ["¡GRAN PREMIO!", "El gran premio es seguro en %d jugadas.", "¡Gran premio!"],
"it": ["PRIMO PREMIO!", "Il primo premio è garantito entro %d giocate.", "Primo premio!"],
"pt": ["PRÊMIO MÁXIMO!", "O prêmio máximo é garantido em %d jogadas.", "Prêmio máximo!"],
"nl": ["HOOFDPRIJS!", "De hoofdprijs komt zeker binnen %d beurten.", "Hoofdprijs!"],
"sv": ["STORVINST!", "Storvinsten kommer säkert inom %d spel.", "Storvinst!"],
"pl": ["GŁÓWNA NAGRODA!", "Główna nagroda jest pewna w ciągu %d gier.", "Główna nagroda!"],
"uk": ["ГОЛОВНИЙ ПРИЗ!", "Головний приз гарантовано через %d ігор.", "Головний приз!"],
"id": ["HADIAH UTAMA!", "Hadiah utama pasti dalam %d permainan.", "Hadiah utama!"],
"th": ["รางวัลใหญ่!", "ได้รางวัลใหญ่แน่ภายใน %d ครั้ง", "รางวัลใหญ่!"],
"vi": ["GIẢI LỚN!", "Chắc chắn trúng giải lớn trong %d lượt.", "Giải lớn!"],
"ja": ["特賞！", "%d回以内に特賞確定。", "特賞！"],
"ko": ["대상!", "%d번 안에 대상이 확정돼요.", "대상!"],
"hi": ["बड़ा इनाम!", "%d खेलों के भीतर बड़ा इनाम पक्का।", "बड़ा इनाम!"],
"ms": ["HADIAH UTAMA!", "Hadiah utama pasti dalam %d permainan.", "Hadiah utama!"],
}
L = {l: dict(zip(K, v)) for l, v in R.items()}
for l, v in G.items():
    L[l].update(dict(zip(["mg.jackpot", "mg.pity", "lottery.jackpot"], v)))
