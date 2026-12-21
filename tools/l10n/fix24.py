# Dec 21: lucky jar luck meter + jackpot.
K = ["lottery.luck", "lottery.jackpot"]
R = {
"en": ["Luck %d/%d: the 10th draw is the jackpot", "Jackpot!"],
"ru": ["Удача %d/%d: 10-й билет — джекпот", "Джекпот!"],
"de": ["Glück %d/%d: das 10. Los ist der Jackpot", "Jackpot!"],
"fr": ["Chance %d/%d : le 10e tirage est le jackpot", "Jackpot !"],
"es": ["Suerte %d/%d: el 10.º boleto es el premio gordo", "¡Premio gordo!"],
"it": ["Fortuna %d/%d: la 10ª pesca è il jackpot", "Jackpot!"],
"pt": ["Sorte %d/%d: o 10º sorteio é o prêmio máximo", "Prêmio máximo!"],
"nl": ["Geluk %d/%d: de 10e trekking is de jackpot", "Jackpot!"],
"sv": ["Tur %d/%d: tionde dragningen är jackpotten", "Jackpott!"],
"pl": ["Szczęście %d/%d: 10. los to główna nagroda", "Główna nagroda!"],
"tr": ["Şans %d/%d: 10. çekiliş büyük ödül", "Büyük ödül!"],
"uk": ["Удача %d/%d: 10-й квиток — джекпот", "Джекпот!"],
"ar": ["الحظ %d/%d: السحبة العاشرة هي الجائزة الكبرى", "الجائزة الكبرى!"],
"id": ["Untung %d/%d: tarikan ke-10 pasti jackpot", "Jackpot!"],
"th": ["โชค %d/%d: ครั้งที่ 10 ได้แจ็กพอต", "แจ็กพอต!"],
"vi": ["May mắn %d/%d: lượt thứ 10 là giải lớn", "Giải lớn!"],
"ja": ["運 %d/%d：10回目は大当たり", "大当たり！"],
"ko": ["행운 %d/%d: 10번째 뽑기는 대박", "대박!"],
"zh-Hans": ["幸运 %d/%d：第10次必中大奖", "大奖！"],
"zh-Hant": ["幸運 %d/%d：第10次必中大獎", "大獎！"],
"hi": ["किस्मत %1$d/%2$d: 10वां टिकट जैकपॉट", "जैकपॉट!"],
"ms": ["Tuah %d/%d: cabutan ke-10 ialah jackpot", "Jackpot!"],
}
for l, v in R.items(): assert len(v) == len(K), (l, len(v))
L = {l: dict(zip(K, v)) for l, v in R.items()}
