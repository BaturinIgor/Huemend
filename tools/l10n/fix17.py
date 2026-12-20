# Dec 20 r5: merge streak words.
K = ["fx.nice", "fx.great", "fx.amazing"]
R = {
"en": ["Nice!", "Great!", "Amazing!"], "ru": ["Неплохо!", "Отлично!", "Потрясающе!"],
"de": ["Schön!", "Super!", "Fantastisch!"], "fr": ["Joli !", "Génial !", "Incroyable !"],
"es": ["¡Bien!", "¡Genial!", "¡Increíble!"], "it": ["Bene!", "Grande!", "Fantastico!"],
"pt": ["Boa!", "Ótimo!", "Incrível!"], "nl": ["Mooi!", "Super!", "Geweldig!"],
"sv": ["Snyggt!", "Toppen!", "Fantastiskt!"], "pl": ["Nieźle!", "Świetnie!", "Niesamowite!"],
"tr": ["Güzel!", "Harika!", "Muhteşem!"], "uk": ["Непогано!", "Чудово!", "Неймовірно!"],
"ar": ["جميل!", "رائع!", "مذهل!"], "id": ["Bagus!", "Hebat!", "Luar biasa!"],
"th": ["ดีมาก!", "เยี่ยม!", "สุดยอด!"], "vi": ["Tốt lắm!", "Tuyệt!", "Quá đỉnh!"],
"ja": ["ナイス！", "グレート！", "すごい！"], "ko": ["좋아요!", "멋져요!", "대단해요!"],
"zh-Hans": ["不错！", "很棒！", "太神了！"], "zh-Hant": ["不錯！", "很棒！", "太神了！"],
"hi": ["बढ़िया!", "शानदार!", "कमाल!"], "ms": ["Bagus!", "Hebat!", "Menakjubkan!"],
}
L = {l: dict(zip(K, v)) for l, v in R.items()}
