# Dec 22, round 12: villagers race next to the player.
K = ["race.place"]
R = {
"en": ["Your place: %d of 5"], "ru": ["Твоё место: %d из 5"], "de": ["Dein Platz: %d von 5"], "fr": ["Ta place : %d sur 5"],
"es": ["Tu puesto: %d de 5"], "it": ["La tua posizione: %d su 5"], "pt": ["Seu lugar: %d de 5"], "nl": ["Jouw plaats: %d van 5"],
"sv": ["Din plats: %d av 5"], "pl": ["Twoje miejsce: %d z 5"], "tr": ["Sıran: %d / 5"], "uk": ["Твоє місце: %d з 5"],
"ar": ["مركزك: %d من 5"], "id": ["Peringkatmu: %d dari 5"], "th": ["อันดับของคุณ: %d จาก 5"], "vi": ["Hạng của bạn: %d trên 5"],
"ja": ["あなたの順位：5人中%d位"], "ko": ["내 순위: 5명 중 %d위"], "zh-Hans": ["你的名次：第 %d 名（共 5 名）"], "zh-Hant": ["你的名次：第 %d 名（共 5 名）"],
"hi": ["आपका स्थान: 5 में से %d"], "ms": ["Tempat anda: %d daripada 5"],
}
L = {l: dict(zip(K, v)) for l, v in R.items()}
