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
_C = {"en":"Your daily gift is ready! Day %s is waiting.","ru":"Подарок дня готов! Заходи забрать.","de":"Dein Tagesgeschenk ist bereit!","fr":"Ton cadeau du jour est prêt !","es":"¡Tu regalo diario está listo!","it":"Il tuo regalo del giorno è pronto!","pt":"Seu presente do dia está pronto!","nl":"Je dagcadeau staat klaar!","sv":"Din dagliga gåva väntar!","pl":"Twój prezent dnia czeka!","tr":"Günlük hediyen hazır!","uk":"Подарунок дня готовий! Заходь забрати.","ar":"هديتك اليومية جاهزة!","id":"Hadiah harianmu sudah siap!","th":"ของขวัญประจำวันพร้อมแล้ว!","vi":"Quà hôm nay đã sẵn sàng!","ja":"今日のギフトが届いています！","ko":"오늘의 선물이 준비됐어요!","zh-Hans":"今日礼物已准备好！","zh-Hant":"今日禮物已準備好！","hi":"आपका आज का उपहार तैयार है!","ms":"Hadiah harian anda sudah sedia!"}
_C["en"] = "Your daily gift is ready!"
for _l, _v in _C.items():
    L[_l]["notif.calendar"] = _v
