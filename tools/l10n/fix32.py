# Dec 22, round 14: the golden hour is announced ahead (retention: nobody knew it existed).
K = ["race.golden.soon", "race.golden.now", "notif.golden"]
R = {
"en": ["Golden hour in %@: race points ×2", "Golden hour! Race points ×2, %@ left", "The golden hour has begun: race points and luck are doubled for an hour"],
"ru": ["Золотой час через %@: очки гонки ×2", "Золотой час! Очки гонки ×2, ещё %@", "Начался золотой час: очки гонки и удача удвоены на час"],
"de": ["Goldene Stunde in %@: Rennpunkte ×2", "Goldene Stunde! Rennpunkte ×2, noch %@", "Die goldene Stunde läuft: Rennpunkte und Glück sind eine Stunde lang verdoppelt"],
"fr": ["Heure dorée dans %@ : points de course ×2", "Heure dorée ! Points de course ×2, encore %@", "L'heure dorée a commencé : points de course et chance doublés pendant une heure"],
"es": ["Hora dorada en %@: puntos de carrera ×2", "¡Hora dorada! Puntos de carrera ×2, quedan %@", "Empezó la hora dorada: puntos de carrera y suerte dobles durante una hora"],
"it": ["Ora d'oro tra %@: punti gara ×2", "Ora d'oro! Punti gara ×2, ancora %@", "È iniziata l'ora d'oro: punti gara e fortuna raddoppiati per un'ora"],
"pt": ["Hora dourada em %@: pontos da corrida ×2", "Hora dourada! Pontos da corrida ×2, restam %@", "A hora dourada começou: pontos da corrida e sorte em dobro por uma hora"],
"nl": ["Gouden uur over %@: racepunten ×2", "Gouden uur! Racepunten ×2, nog %@", "Het gouden uur is begonnen: racepunten en geluk een uur lang verdubbeld"],
"sv": ["Gyllene timmen om %@: loppoäng ×2", "Gyllene timmen! Loppoäng ×2, %@ kvar", "Gyllene timmen har börjat: loppoäng och tur dubblas i en timme"],
"pl": ["Złota godzina za %@: punkty wyścigu ×2", "Złota godzina! Punkty wyścigu ×2, jeszcze %@", "Zaczęła się złota godzina: punkty wyścigu i szczęście podwojone przez godzinę"],
"tr": ["Altın saate %@ var: yarış puanı ×2", "Altın saat! Yarış puanı ×2, kalan %@", "Altın saat başladı: yarış puanı ve şans bir saat boyunca iki katı"],
"uk": ["Золота година через %@: очки перегонів ×2", "Золота година! Очки перегонів ×2, ще %@", "Почалася золота година: очки перегонів і удача подвоєні на годину"],
"ar": ["الساعة الذهبية بعد %@: نقاط السباق ×2", "الساعة الذهبية! نقاط السباق ×2، بقي %@", "بدأت الساعة الذهبية: نقاط السباق والحظ مضاعفة لمدة ساعة"],
"id": ["Jam emas dalam %@: poin balapan ×2", "Jam emas! Poin balapan ×2, sisa %@", "Jam emas dimulai: poin balapan dan keberuntungan berlipat dua selama satu jam"],
"th": ["ชั่วโมงทองในอีก %@: แต้มแข่ง ×2", "ชั่วโมงทอง! แต้มแข่ง ×2 เหลือ %@", "ชั่วโมงทองเริ่มแล้ว: แต้มแข่งและโชคเป็นสองเท่าหนึ่งชั่วโมง"],
"vi": ["Giờ vàng sau %@: điểm đua ×2", "Giờ vàng! Điểm đua ×2, còn %@", "Giờ vàng đã bắt đầu: điểm đua và may mắn nhân đôi trong một giờ"],
"ja": ["ゴールデンアワーまで%@：レースポイント×2", "ゴールデンアワー！レースポイント×2、残り%@", "ゴールデンアワー開始：1時間、レースポイントと運が2倍"],
"ko": ["황금 시간까지 %@: 레이스 점수 ×2", "황금 시간! 레이스 점수 ×2, %@ 남음", "황금 시간이 시작됐어요: 한 시간 동안 레이스 점수와 행운이 두 배"],
"zh-Hans": ["%@后黄金时段：竞赛积分 ×2", "黄金时段！竞赛积分 ×2，剩余 %@", "黄金时段开始了：一小时内竞赛积分和幸运翻倍"],
"zh-Hant": ["%@後黃金時段：競賽積分 ×2", "黃金時段！競賽積分 ×2，剩餘 %@", "黃金時段開始了：一小時內競賽積分和幸運加倍"],
"hi": ["%@ में सुनहरा घंटा: रेस अंक ×2", "सुनहरा घंटा! रेस अंक ×2, %@ बाकी", "सुनहरा घंटा शुरू: एक घंटे तक रेस अंक और किस्मत दोगुनी"],
"ms": ["Jam emas dalam %@: mata perlumbaan ×2", "Jam emas! Mata perlumbaan ×2, baki %@", "Jam emas bermula: mata perlumbaan dan tuah berganda selama sejam"],
}
L = {lang: dict(zip(K, vals)) for lang, vals in R.items()}
