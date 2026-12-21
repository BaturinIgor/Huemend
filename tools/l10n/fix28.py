# Dec 22 (round 11): what the bonus icons in a bundle mean, shown under the chips in offers.
K = ["bonus.frenzy", "bonus.lucky"]
R = {
"en": ["Rainbow frenzy: free taps, 2 items each", "Lucky merges 3× more often"],
"ru": ["Радужный раж: нажатия бесплатны и дают по 2 предмета", "Удачные слияния в 3 раза чаще"],
"de": ["Regenbogenrausch: Tippen kostet nichts und gibt 2 Teile", "Glücks-Merges 3× häufiger"],
"fr": ["Folie arc-en-ciel : touches gratuites, 2 objets à chaque fois", "Fusions chanceuses 3× plus souvent"],
"es": ["Locura arcoíris: toques gratis y 2 objetos cada vez", "Fusiones con suerte 3× más a menudo"],
"it": ["Furia arcobaleno: tocchi gratis, 2 oggetti ogni volta", "Fusioni fortunate 3× più spesso"],
"pt": ["Frenesi arco-íris: toques grátis, 2 itens de cada vez", "Fusões de sorte 3× mais vezes"],
"nl": ["Regenboogroes: tikken is gratis en geeft 2 items", "Geluksmerges 3× zo vaak"],
"sv": ["Regnbågsyra: tryck är gratis och ger 2 saker", "Turmerges 3× oftare"],
"pl": ["Tęczowy szał: darmowe stuknięcia, po 2 przedmioty", "Szczęśliwe połączenia 3× częściej"],
"tr": ["Gökkuşağı çılgınlığı: dokunuşlar bedava, her biri 2 eşya", "Şanslı birleştirmeler 3 kat sık"],
"uk": ["Веселковий шал: натискання безкоштовні й дають по 2 предмети", "Вдалі злиття втричі частіше"],
"ar": ["هيجان قوس قزح: نقرات مجانية وكل نقرة تعطي قطعتين", "دمج محظوظ أكثر بـ 3 مرات"],
"id": ["Pesta pelangi: ketukan gratis, tiap ketukan 2 benda", "Gabungan hoki 3× lebih sering"],
"th": ["สายรุ้งคลั่ง: แตะฟรี ได้ครั้งละ 2 ชิ้น", "รวมแบบโชคดีบ่อยขึ้น 3 เท่า"],
"vi": ["Cuồng cầu vồng: chạm miễn phí, mỗi lần 2 món", "Ghép may mắn nhiều gấp 3 lần"],
"ja": ["虹フィーバー：タップ無料で2個ずつ出る", "ラッキーマージが3倍出やすい"],
"ko": ["무지개 열풍: 탭이 무료, 한 번에 2개", "행운 합치기 3배 더 자주"],
"zh-Hans": ["彩虹狂欢：点击免费，每次出2个", "幸运合成概率×3"],
"zh-Hant": ["彩虹狂歡：點擊免費，每次出2個", "幸運合成機率×3"],
"hi": ["इंद्रधनुष धमाल: टैप मुफ़्त, हर बार 2 चीज़ें", "क़िस्मत वाले मर्ज 3 गुना ज़्यादा"],
"ms": ["Pesta pelangi: ketikan percuma, 2 barang setiap kali", "Gabungan bertuah 3× lebih kerap"],
}
L = {l: dict(zip(K, v)) for l, v in R.items()}
