# Dec 20: Paint Race screen.
K = ["race.title", "race.desc", "race.points", "race.started", "race.chest", "race.c0", "race.c1", "race.c2", "race.c3", "race.need", "race.done"]
R = {
"en": ["Paint Race", "Every order brings points. Climb the steps and open the chests!", "Points: %d", "The Paint Race has begun!", "Chest opened!", "Copper chest", "Silver chest", "Golden chest", "Diamond chest", "%d more points", "Race complete!"],
"ru": ["Гонка красок", "Каждый заказ приносит очки. Поднимайся по ступеням и открывай сундуки!", "Очки: %d", "Началась Гонка красок!", "Сундук открыт!", "Медный сундук", "Серебряный сундук", "Золотой сундук", "Алмазный сундук", "Ещё %d очков", "Гонка пройдена!"],
"de": ["Farbrennen", "Jeder Auftrag bringt Punkte. Erklimm die Stufen und öffne die Truhen!", "Punkte: %d", "Das Farbrennen hat begonnen!", "Truhe geöffnet!", "Kupfertruhe", "Silbertruhe", "Goldtruhe", "Diamanttruhe", "Noch %d Punkte", "Rennen geschafft!"],
"fr": ["Course des couleurs", "Chaque commande rapporte des points. Grimpe les marches et ouvre les coffres !", "Points : %d", "La Course des couleurs commence !", "Coffre ouvert !", "Coffre de cuivre", "Coffre d'argent", "Coffre d'or", "Coffre de diamant", "Encore %d points", "Course terminée !"],
"es": ["Carrera de colores", "Cada pedido da puntos. ¡Sube los escalones y abre los cofres!", "Puntos: %d", "¡Empezó la Carrera de colores!", "¡Cofre abierto!", "Cofre de cobre", "Cofre de plata", "Cofre de oro", "Cofre de diamante", "Faltan %d puntos", "¡Carrera completada!"],
"it": ["Corsa dei colori", "Ogni ordine dà punti. Sali i gradini e apri i forzieri!", "Punti: %d", "La Corsa dei colori è iniziata!", "Forziere aperto!", "Forziere di rame", "Forziere d'argento", "Forziere d'oro", "Forziere di diamante", "Ancora %d punti", "Corsa completata!"],
"pt": ["Corrida das Cores", "Cada pedido dá pontos. Suba os degraus e abra os baús!", "Pontos: %d", "A Corrida das Cores começou!", "Baú aberto!", "Baú de cobre", "Baú de prata", "Baú de ouro", "Baú de diamante", "Faltam %d pontos", "Corrida concluída!"],
"nl": ["Verfrace", "Elke bestelling geeft punten. Klim de treden op en open de kisten!", "Punten: %d", "De Verfrace is begonnen!", "Kist geopend!", "Koperen kist", "Zilveren kist", "Gouden kist", "Diamanten kist", "Nog %d punten", "Race voltooid!"],
"sv": ["Färgracet", "Varje beställning ger poäng. Klättra upp för stegen och öppna kistorna!", "Poäng: %d", "Färgracet har börjat!", "Kistan öppnad!", "Kopparkista", "Silverkista", "Guldkista", "Diamantkista", "%d poäng kvar", "Racet klart!"],
"pl": ["Wyścig barw", "Każde zamówienie daje punkty. Wspinaj się po stopniach i otwieraj skrzynie!", "Punkty: %d", "Wyścig barw się zaczął!", "Skrzynia otwarta!", "Miedziana skrzynia", "Srebrna skrzynia", "Złota skrzynia", "Diamentowa skrzynia", "Jeszcze %d pkt", "Wyścig ukończony!"],
"tr": ["Renk Yarışı", "Her sipariş puan getirir. Basamakları çık, sandıkları aç!", "Puan: %d", "Renk Yarışı başladı!", "Sandık açıldı!", "Bakır sandık", "Gümüş sandık", "Altın sandık", "Elmas sandık", "%d puan kaldı", "Yarış tamamlandı!"],
"uk": ["Перегони фарб", "Кожне замовлення дає очки. Підіймайся сходинками й відкривай скрині!", "Очки: %d", "Почалися Перегони фарб!", "Скриню відкрито!", "Мідна скриня", "Срібна скриня", "Золота скриня", "Діамантова скриня", "Ще %d очок", "Перегони пройдено!"],
"ar": ["سباق الألوان", "كل طلب يمنحك نقاطًا. اصعد الدرجات وافتح الصناديق!", "النقاط: %d", "بدأ سباق الألوان!", "فُتح الصندوق!", "صندوق نحاسي", "صندوق فضي", "صندوق ذهبي", "صندوق ماسي", "باقي %d نقطة", "اكتمل السباق!"],
"id": ["Balapan Warna", "Setiap pesanan memberi poin. Naiki anak tangga dan buka petinya!", "Poin: %d", "Balapan Warna dimulai!", "Peti terbuka!", "Peti tembaga", "Peti perak", "Peti emas", "Peti berlian", "Kurang %d poin", "Balapan selesai!"],
"th": ["การแข่งสี", "ทุกออร์เดอร์ได้แต้ม ไต่ขั้นบันไดแล้วเปิดหีบ!", "แต้ม: %d", "การแข่งสีเริ่มแล้ว!", "เปิดหีบแล้ว!", "หีบทองแดง", "หีบเงิน", "หีบทอง", "หีบเพชร", "อีก %d แต้ม", "แข่งจบแล้ว!"],
"vi": ["Cuộc đua sắc màu", "Mỗi đơn hàng cho điểm. Leo bậc và mở rương nào!", "Điểm: %d", "Cuộc đua sắc màu bắt đầu!", "Đã mở rương!", "Rương đồng", "Rương bạc", "Rương vàng", "Rương kim cương", "Còn %d điểm", "Hoàn thành cuộc đua!"],
"ja": ["カラーレース", "注文をこなすとポイント！ 段をのぼって宝箱をあけよう！", "ポイント: %d", "カラーレース開始！", "宝箱オープン！", "銅の宝箱", "銀の宝箱", "金の宝箱", "ダイヤの宝箱", "あと%dポイント", "レース達成！"],
"ko": ["물감 레이스", "주문마다 점수를 얻어요. 계단을 올라 상자를 열어요!", "점수: %d", "물감 레이스 시작!", "상자 열림!", "구리 상자", "은 상자", "금 상자", "다이아몬드 상자", "%d점 남음", "레이스 완료!"],
"zh-Hans": ["颜料竞赛", "每完成一单都能得分。登上台阶，打开宝箱！", "积分：%d", "颜料竞赛开始了！", "宝箱打开了！", "铜宝箱", "银宝箱", "金宝箱", "钻石宝箱", "还差%d分", "竞赛完成！"],
"zh-Hant": ["顏料競賽", "每完成一單都能得分。登上台階，打開寶箱！", "積分：%d", "顏料競賽開始了！", "寶箱打開了！", "銅寶箱", "銀寶箱", "金寶箱", "鑽石寶箱", "還差%d分", "競賽完成！"],
"hi": ["रंगों की दौड़", "हर ऑर्डर से अंक मिलते हैं। सीढ़ियाँ चढ़ो और संदूक खोलो!", "अंक: %d", "रंगों की दौड़ शुरू!", "संदूक खुल गया!", "ताँबे का संदूक", "चाँदी का संदूक", "सोने का संदूक", "हीरे का संदूक", "%d अंक और", "दौड़ पूरी!"],
"ms": ["Perlumbaan Warna", "Setiap pesanan memberi mata. Daki anak tangga dan buka peti!", "Mata: %d", "Perlumbaan Warna bermula!", "Peti dibuka!", "Peti tembaga", "Peti perak", "Peti emas", "Peti berlian", "Lagi %d mata", "Perlumbaan selesai!"],
}
L = {l: dict(zip(K, v)) for l, v in R.items()}
