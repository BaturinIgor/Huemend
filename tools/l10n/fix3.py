# Night 2: daily tasks screen + local notifications.
K = ["daily.title", "daily.open", "daily.tomorrow", "daily.streak", "daily.done",
     "quest.merge", "quest.order", "quest.spawn", "quest.chest", "quest.visitor", "quest.play",
     "notif.energy", "notif.back", "notif.piggy"]
R = {
"en": ["Daily tasks", "Open chest", "New tasks tomorrow. Keep the streak going!", "Streak: day %d of 7", "Task done!",
       "Merge %d items", "Complete %d orders", "Tap generators %d times", "Open %d chests", "Help %d visitors", "Play %d mini-games",
       "Your energy is full! Plum is waiting to paint.", "The valley misses its colours. Come back and paint!", "Your piggy bank is full of gems!"],
"ru": ["Задания дня", "Открыть сундук", "Новые задания завтра. Не прерывай серию!", "Серия: день %d из 7", "Задание выполнено!",
       "Соедини %d предметов", "Выполни %d заказов", "Нажми на генераторы %d раз", "Открой %d сундуков", "Помоги %d гостям", "Сыграй %d мини-игр",
       "Энергия полная! Плам ждёт, чтобы раскрасить долину.", "Долина скучает по краскам. Возвращайся!", "Копилка полна кристаллов!"],
"de": ["Tagesaufgaben", "Truhe öffnen", "Morgen gibt es neue Aufgaben. Halte deine Serie!", "Serie: Tag %d von 7", "Aufgabe erledigt!",
       "Kombiniere %d Gegenstände", "Erfülle %d Aufträge", "Tippe %d-mal auf Generatoren", "Öffne %d Truhen", "Hilf %d Besuchern", "Spiele %d Minispiele",
       "Deine Energie ist voll! Plum wartet aufs Malen.", "Das Tal vermisst seine Farben. Komm zurück und male!", "Dein Sparschwein ist voller Edelsteine!"],
"fr": ["Tâches du jour", "Ouvrir le coffre", "Nouvelles tâches demain. Garde ta série !", "Série : jour %d sur 7", "Tâche accomplie !",
       "Fusionne %d objets", "Termine %d commandes", "Touche les générateurs %d fois", "Ouvre %d coffres", "Aide %d visiteurs", "Joue à %d mini-jeux",
       "Ton énergie est pleine ! Plum t'attend pour peindre.", "La vallée regrette ses couleurs. Reviens peindre !", "Ta tirelire est pleine de gemmes !"],
"es": ["Tareas del día", "Abrir cofre", "Nuevas tareas mañana. ¡No rompas la racha!", "Racha: día %d de 7", "¡Tarea completada!",
       "Combina %d objetos", "Completa %d pedidos", "Toca generadores %d veces", "Abre %d cofres", "Ayuda a %d visitantes", "Juega %d minijuegos",
       "¡Tu energía está llena! Plum te espera para pintar.", "El valle echa de menos sus colores. ¡Vuelve a pintar!", "¡Tu hucha está llena de gemas!"],
"it": ["Compiti del giorno", "Apri il forziere", "Nuovi compiti domani. Non interrompere la serie!", "Serie: giorno %d di 7", "Compito completato!",
       "Unisci %d oggetti", "Completa %d ordini", "Tocca i generatori %d volte", "Apri %d forzieri", "Aiuta %d visitatori", "Gioca %d minigiochi",
       "L'energia è piena! Plum ti aspetta per dipingere.", "La valle sente la mancanza dei colori. Torna a dipingere!", "Il tuo salvadanaio è pieno di gemme!"],
"pt": ["Tarefas do dia", "Abrir baú", "Novas tarefas amanhã. Mantenha a sequência!", "Sequência: dia %d de 7", "Tarefa concluída!",
       "Combine %d itens", "Conclua %d pedidos", "Toque nos geradores %d vezes", "Abra %d baús", "Ajude %d visitantes", "Jogue %d minijogos",
       "Sua energia está cheia! Plum está esperando para pintar.", "O vale sente falta das cores. Volte para pintar!", "Seu cofrinho está cheio de gemas!"],
"nl": ["Dagtaken", "Kist openen", "Morgen nieuwe taken. Houd je reeks vast!", "Reeks: dag %d van 7", "Taak voltooid!",
       "Combineer %d voorwerpen", "Voltooi %d bestellingen", "Tik %d keer op generatoren", "Open %d kisten", "Help %d bezoekers", "Speel %d minigames",
       "Je energie is vol! Plum wacht om te schilderen.", "De vallei mist haar kleuren. Kom terug en schilder!", "Je spaarvarken zit vol edelstenen!"],
"sv": ["Dagens uppdrag", "Öppna kistan", "Nya uppdrag i morgon. Håll igång din svit!", "Svit: dag %d av 7", "Uppdrag klart!",
       "Slå ihop %d föremål", "Slutför %d beställningar", "Tryck på generatorer %d gånger", "Öppna %d kistor", "Hjälp %d besökare", "Spela %d minispel",
       "Din energi är full! Plum väntar på att få måla.", "Dalen saknar sina färger. Kom tillbaka och måla!", "Din spargris är full av ädelstenar!"],
"pl": ["Zadania dnia", "Otwórz skrzynię", "Nowe zadania jutro. Nie przerywaj serii!", "Seria: dzień %d z 7", "Zadanie wykonane!",
       "Połącz %d przedmiotów", "Wykonaj %d zamówień", "Dotknij generatorów %d razy", "Otwórz %d skrzyń", "Pomóż %d gościom", "Zagraj w %d minigier",
       "Energia pełna! Plum czeka, żeby malować.", "Dolina tęskni za kolorami. Wróć i maluj!", "Twoja skarbonka jest pełna klejnotów!"],
"tr": ["Günlük görevler", "Sandığı aç", "Yarın yeni görevler var. Serini bozma!", "Seri: 7 günün %d. günü", "Görev tamam!",
       "%d eşya birleştir", "%d sipariş tamamla", "Üreticilere %d kez dokun", "%d sandık aç", "%d ziyaretçiye yardım et", "%d mini oyun oyna",
       "Enerjin dolu! Plum boyamak için seni bekliyor.", "Vadi renklerini özledi. Geri gel ve boya!", "Kumbaran mücevherle dolu!"],
"uk": ["Завдання дня", "Відкрити скриню", "Нові завдання завтра. Не переривай серію!", "Серія: день %d із 7", "Завдання виконано!",
       "Поєднай %d предметів", "Виконай %d замовлень", "Натисни на генератори %d разів", "Відкрий %d скринь", "Допоможи %d гостям", "Зіграй %d міні-ігор",
       "Енергія повна! Плам чекає, щоб розфарбувати долину.", "Долина сумує за фарбами. Повертайся!", "Скарбничка повна кристалів!"],
"ar": ["مهام اليوم", "افتح الصندوق", "مهام جديدة غدًا. حافظ على سلسلتك!", "السلسلة: اليوم %d من 7", "اكتملت المهمة!",
       "ادمج %d عناصر", "أكمل %d طلبات", "اضغط على المولدات %d مرة", "افتح %d صناديق", "ساعد %d زوار", "العب %d ألعاب صغيرة",
       "طاقتك ممتلئة! بلَم ينتظرك لتلوّن.", "الوادي يشتاق إلى ألوانه. عُد ولوّن!", "حصّالتك ممتلئة بالجواهر!"],
"id": ["Tugas harian", "Buka peti", "Tugas baru besok. Jaga terus beruntunmu!", "Beruntun: hari %d dari 7", "Tugas selesai!",
       "Gabungkan %d item", "Selesaikan %d pesanan", "Ketuk generator %d kali", "Buka %d peti", "Bantu %d pengunjung", "Mainkan %d mini-game",
       "Energimu penuh! Plum menunggu untuk melukis.", "Lembah rindu warnanya. Ayo kembali melukis!", "Celenganmu penuh permata!"],
"th": ["ภารกิจประจำวัน", "เปิดหีบ", "พรุ่งนี้มีภารกิจใหม่ รักษาสถิติต่อเนื่องไว้นะ!", "ต่อเนื่อง: วันที่ %d จาก 7", "ภารกิจสำเร็จ!",
       "รวมไอเทม %d ชิ้น", "ทำออร์เดอร์ %d รายการ", "แตะเครื่องผลิต %d ครั้ง", "เปิดหีบ %d ใบ", "ช่วยผู้มาเยือน %d คน", "เล่นมินิเกม %d ครั้ง",
       "พลังงานเต็มแล้ว! พลัมรอระบายสีอยู่นะ", "หุบเขาคิดถึงสีสัน กลับมาระบายสีกันเถอะ!", "กระปุกออมสินเต็มไปด้วยอัญมณีแล้ว!"],
"vi": ["Nhiệm vụ hằng ngày", "Mở rương", "Nhiệm vụ mới vào ngày mai. Giữ chuỗi ngày nhé!", "Chuỗi: ngày %d/7", "Hoàn thành nhiệm vụ!",
       "Ghép %d vật phẩm", "Hoàn thành %d đơn hàng", "Chạm máy tạo %d lần", "Mở %d rương", "Giúp %d vị khách", "Chơi %d trò chơi nhỏ",
       "Năng lượng đã đầy! Plum đang chờ bạn tô màu.", "Thung lũng nhớ sắc màu. Quay lại tô màu nhé!", "Heo đất của bạn đầy ngọc rồi!"],
"ja": ["デイリータスク", "宝箱を開ける", "明日は新しいタスク。連続記録を続けよう！", "連続：7日中%d日目", "タスク達成！",
       "アイテムを%d回合成", "注文を%d件達成", "ジェネレーターを%d回タップ", "宝箱を%d個開ける", "訪問者を%d人助ける", "ミニゲームを%d回遊ぶ",
       "エネルギー満タン！プラムが色塗りを待ってるよ。", "谷が色を恋しがっています。塗りに戻ってきて！", "貯金箱がジェムでいっぱい！"],
"ko": ["일일 과제", "상자 열기", "내일 새 과제가 열려요. 연속 기록을 이어가세요!", "연속: 7일 중 %d일째", "과제 완료!",
       "아이템 %d번 합치기", "주문 %d개 완료", "생성기 %d번 탭하기", "상자 %d개 열기", "방문객 %d명 돕기", "미니게임 %d번 하기",
       "에너지가 가득 찼어요! 플럼이 색칠을 기다려요.", "골짜기가 색을 그리워해요. 돌아와 색칠해요!", "저금통이 보석으로 가득 찼어요!"],
"zh-Hans": ["每日任务", "打开宝箱", "明天有新任务。保持连续记录！", "连续：第%d天/共7天", "任务完成！",
            "合成%d次物品", "完成%d个订单", "点击生成器%d次", "打开%d个宝箱", "帮助%d位访客", "玩%d次小游戏",
            "体力已满！梅子在等你一起上色。", "山谷想念它的色彩。快回来上色吧！", "你的存钱罐装满宝石了！"],
"zh-Hant": ["每日任務", "打開寶箱", "明天有新任務。保持連續紀錄！", "連續：第%d天/共7天", "任務完成！",
            "合成%d次物品", "完成%d個訂單", "點擊生成器%d次", "打開%d個寶箱", "幫助%d位訪客", "玩%d次小遊戲",
            "體力已滿！梅子在等你一起上色。", "山谷想念它的色彩。快回來上色吧！", "你的存錢筒裝滿寶石了！"],
"hi": ["आज के काम", "संदूक खोलें", "कल नए काम मिलेंगे। अपनी लगातार जीत बनाए रखें!", "लगातार: 7 में से दिन %d", "काम पूरा!",
       "%d चीज़ें मिलाएँ", "%d ऑर्डर पूरे करें", "जनरेटर पर %d बार टैप करें", "%d संदूक खोलें", "%d मेहमानों की मदद करें", "%d मिनी-गेम खेलें",
       "आपकी ऊर्जा पूरी है! प्लम रंग भरने का इंतज़ार कर रहा है।", "घाटी अपने रंगों को याद कर रही है। लौटकर रंग भरें!", "आपकी गुल्लक रत्नों से भर गई है!"],
"ms": ["Tugasan harian", "Buka peti", "Tugasan baharu esok. Teruskan rentetan anda!", "Rentetan: hari %d daripada 7", "Tugasan selesai!",
       "Gabungkan %d item", "Siapkan %d pesanan", "Ketik penjana %d kali", "Buka %d peti", "Bantu %d pelawat", "Main %d permainan mini",
       "Tenaga anda penuh! Plum sedang menunggu untuk mewarna.", "Lembah merindui warnanya. Kembali dan mewarna!", "Tabung anda penuh dengan permata!"],
}
assert all(len(v) == len(K) for v in R.values()), [l for l, v in R.items() if len(v) != len(K)]
L = {l: dict(zip(K, v)) for l, v in R.items()}

U = {'en': 'Undo', 'ru': 'Вернуть', 'de': 'Zurück', 'fr': 'Annuler', 'es': 'Deshacer', 'it': 'Annulla', 'pt': 'Desfazer', 'nl': 'Ongedaan', 'sv': 'Ångra', 'pl': 'Cofnij', 'tr': 'Geri al', 'uk': 'Повернути', 'ar': 'تراجع', 'id': 'Batalkan', 'th': 'ย้อนกลับ', 'vi': 'Hoàn tác', 'ja': '元に戻す', 'ko': '되돌리기', 'zh-Hans': '撤销', 'zh-Hant': '復原', 'hi': 'वापस लें', 'ms': 'Buat asal'}
for l in L: L[l]['btn.undo'] = U[l]

C = {'en': 'Close', 'ru': 'Закрыть', 'de': 'Schließen', 'fr': 'Fermer', 'es': 'Cerrar', 'it': 'Chiudi', 'pt': 'Fechar', 'nl': 'Sluiten', 'sv': 'Stäng', 'pl': 'Zamknij', 'tr': 'Kapat', 'uk': 'Закрити', 'ar': 'إغلاق', 'id': 'Tutup', 'th': 'ปิด', 'vi': 'Đóng', 'ja': '閉じる', 'ko': '닫기', 'zh-Hans': '关闭', 'zh-Hant': '關閉', 'hi': 'बंद करें', 'ms': 'Tutup'}
for l in L: L[l]['btn.close'] = C[l]

B3 = {'en': 'Plum painted a little corner just for you. Come and see!', 'ru': 'Плам раскрасил для тебя уголок долины. Загляни!', 'de': 'Plum hat eine kleine Ecke nur für dich gemalt. Schau vorbei!', 'fr': 'Plum a peint un petit coin rien que pour toi. Viens voir !', 'es': 'Plum pintó un rincón solo para ti. ¡Ven a verlo!', 'it': 'Plum ha dipinto un angolino solo per te. Vieni a vedere!', 'pt': 'Plum pintou um cantinho só para você. Venha ver!', 'nl': 'Plum heeft een hoekje speciaal voor jou geschilderd. Kom kijken!', 'sv': 'Plum har målat ett litet hörn bara för dig. Kom och titta!', 'pl': 'Plum pomalował kącik specjalnie dla ciebie. Zajrzyj!', 'tr': 'Plum senin için küçük bir köşeyi boyadı. Gel ve gör!', 'uk': 'Плам розфарбував для тебе куточок долини. Зазирни!', 'ar': 'لوّن بلَم ركنًا صغيرًا من أجلك. تعال وشاهد!', 'id': 'Plum mewarnai sudut kecil khusus untukmu. Ayo lihat!', 'th': 'พลัมระบายสีมุมเล็กๆ ไว้ให้คุณ มาดูกันเถอะ!', 'vi': 'Plum đã tô một góc nhỏ dành riêng cho bạn. Vào xem nhé!', 'ja': 'プラムがあなたのために小さな一角を塗ったよ。見に来て！', 'ko': '플럼이 당신을 위해 작은 구석을 색칠했어요. 보러 오세요!', 'zh-Hans': '梅子为你涂好了一个小角落，快来看看！', 'zh-Hant': '梅子為你塗好了一個小角落，快來看看！', 'hi': 'प्लम ने आपके लिए एक छोटा कोना रंगा है। आकर देखें!', 'ms': 'Plum mewarnakan satu sudut kecil untuk anda. Datang lihat!'}
ST = {'en': "Your daily chest is waiting. Don't break the streak!", 'ru': 'Сундук дня ждёт. Не прерывай серию!', 'de': 'Deine Tagestruhe wartet. Halte die Serie!', 'fr': "Ton coffre du jour t'attend. Ne casse pas ta série !", 'es': 'Tu cofre diario te espera. ¡No rompas la racha!', 'it': 'Il forziere del giorno ti aspetta. Non interrompere la serie!', 'pt': 'Seu baú do dia está esperando. Não quebre a sequência!', 'nl': 'Je dagkist wacht. Verbreek je reeks niet!', 'sv': 'Dagens kista väntar. Bryt inte sviten!', 'pl': 'Skrzynia dnia czeka. Nie przerywaj serii!', 'tr': 'Günlük sandığın bekliyor. Seriyi bozma!', 'uk': 'Скриня дня чекає. Не переривай серію!', 'ar': 'صندوق اليوم بانتظارك. لا تقطع سلسلتك!', 'id': 'Peti harianmu menunggu. Jangan putus beruntunmu!', 'th': 'หีบประจำวันรออยู่ อย่าให้สถิติขาดนะ!', 'vi': 'Rương hằng ngày đang chờ. Đừng để mất chuỗi nhé!', 'ja': '今日の宝箱が待ってるよ。連続記録を途切れさせないで！', 'ko': '오늘의 상자가 기다려요. 연속 기록을 지켜요!', 'zh-Hans': '今日宝箱在等你，别让连续记录中断！', 'zh-Hant': '今日寶箱在等你，別讓連續紀錄中斷！', 'hi': 'आज का संदूक इंतज़ार कर रहा है। अपनी लगातार जीत न टूटने दें!', 'ms': 'Peti harian anda menunggu. Jangan putuskan rentetan!'}
for l in L: L[l]['notif.back3'] = B3[l]; L[l]['notif.streak'] = ST[l]

CB = {'en': 'Quick merges fill the rainbow', 'ru': 'Быстрые слияния копят радугу', 'de': 'Schnelles Kombinieren füllt den Regenbogen', 'fr': "Les fusions rapides remplissent l'arc-en-ciel", 'es': 'Combinar rápido llena el arcoíris', 'it': "Unioni rapide riempiono l'arcobaleno", 'pt': 'Combinações rápidas enchem o arco-íris', 'nl': 'Snel combineren vult de regenboog', 'sv': 'Snabba sammanslagningar fyller regnbågen', 'pl': 'Szybkie łączenia napełniają tęczę', 'tr': 'Hızlı birleştirmeler gökkuşağını doldurur', 'uk': 'Швидкі поєднання наповнюють веселку', 'ar': 'الدمج السريع يملأ قوس قزح', 'id': 'Gabung cepat mengisi pelangi', 'th': 'รวมเร็วๆ เพื่อเติมสายรุ้ง', 'vi': 'Ghép nhanh để lấp đầy cầu vồng', 'ja': '素早く合成で虹がたまる', 'ko': '빠르게 합치면 무지개가 차올라요', 'zh-Hans': '快速合成，积满彩虹', 'zh-Hant': '快速合成，積滿彩虹', 'hi': 'जल्दी मिलाएँ, इंद्रधनुष भरें', 'ms': 'Gabung pantas untuk mengisi pelangi'}
for l in L: L[l]['fx.combo'] = CB[l]

D = {'en': '×2 energy with video', 'ru': '×2 энергии за видео', 'de': '×2 Energie mit Video', 'fr': '×2 énergie avec une vidéo', 'es': '×2 energía con vídeo', 'it': '×2 energia con video', 'pt': '×2 energia com vídeo', 'nl': '×2 energie met video', 'sv': '×2 energi med video', 'pl': '×2 energii za film', 'tr': 'Videoyla ×2 enerji', 'uk': '×2 енергії за відео', 'ar': 'طاقة ×2 مع فيديو', 'id': '×2 energi dengan video', 'th': 'พลังงาน ×2 เมื่อดูวิดีโอ', 'vi': '×2 năng lượng khi xem video', 'ja': '動画で エネルギー×2', 'ko': '영상 보고 에너지 ×2', 'zh-Hans': '看视频体力×2', 'zh-Hant': '看影片體力×2', 'hi': 'वीडियो देखकर ×2 ऊर्जा', 'ms': '×2 tenaga dengan video'}
for l in L: L[l]['lvl.double'] = D[l]
