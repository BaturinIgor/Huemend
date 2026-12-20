# Dec 20: race and album offers.
K = ["offer.race.t", "offer.race", "offer.joker.t", "offer.joker", "offer.album.t", "offer.album"]
R = {
"en": ["Almost there!", "The race chest is close. Energy and gems to finish the climb!", "One card missing", "A joker fills any card. Complete the set now!", "Album finale", "The month ends soon. A diamond pack brings golden cards!"],
"ru": ["Почти дошёл!", "До сундука гонки рукой подать. Энергия и кристаллы, чтобы дойти!", "Не хватает одной карточки", "Джокер заменит любую карточку. Собери набор сейчас!", "Финал альбома", "Месяц скоро кончится. Алмазный конверт приносит золотые карточки!"],
"de": ["Fast geschafft!", "Die Renntruhe ist nah. Energie und Kristalle für den Rest!", "Eine Karte fehlt", "Ein Joker ersetzt jede Karte. Mach das Set jetzt voll!", "Album-Finale", "Der Monat endet bald. Ein Diamantpäckchen bringt goldene Karten!"],
"fr": ["Presque !", "Le coffre de la course est tout près. Énergie et gemmes pour y arriver !", "Il manque une carte", "Un joker remplace n'importe quelle carte. Termine la série !", "Finale de l'album", "Le mois se termine bientôt. Un paquet diamant donne des cartes dorées !"],
"es": ["¡Casi!", "El cofre de la carrera está cerca. ¡Energía y gemas para llegar!", "Falta una carta", "Un comodín sustituye cualquier carta. ¡Completa el set ya!", "Final del álbum", "El mes acaba pronto. ¡Un sobre de diamante trae cartas doradas!"],
"it": ["Quasi!", "Il forziere della corsa è vicino. Energia e gemme per arrivarci!", "Manca una carta", "Un jolly sostituisce qualsiasi carta. Completa il set ora!", "Finale dell'album", "Il mese finisce presto. Una busta di diamante porta carte d'oro!"],
"pt": ["Quase lá!", "O baú da corrida está perto. Energia e gemas para chegar!", "Falta uma carta", "Um curinga vale qualquer carta. Complete a coleção agora!", "Final do álbum", "O mês está acabando. Um pacote de diamante traz cartas douradas!"],
"nl": ["Bijna!", "De racekist is dichtbij. Energie en edelstenen om er te komen!", "Eén kaart ontbreekt", "Een joker vervangt elke kaart. Maak de set nu af!", "Albumfinale", "De maand is bijna om. Een diamanten pakje geeft gouden kaarten!"],
"sv": ["Nästan!", "Racekistan är nära. Energi och ädelstenar för att nå fram!", "Ett kort saknas", "En joker ersätter vilket kort som helst. Fyll setet nu!", "Albumfinal", "Månaden tar snart slut. Ett diamantpaket ger guldkort!"],
"pl": ["Prawie!", "Skrzynia wyścigu jest blisko. Energia i klejnoty, by dojść!", "Brakuje jednej karty", "Joker zastąpi każdą kartę. Skończ zestaw teraz!", "Finał albumu", "Miesiąc się kończy. Diamentowa paczka daje złote karty!"],
"tr": ["Az kaldı!", "Yarış sandığı çok yakın. Ulaşmak için enerji ve taş!", "Bir kart eksik", "Joker her kartın yerini tutar. Seti şimdi tamamla!", "Albüm finali", "Ay bitmek üzere. Elmas paket altın kartlar getirir!"],
"uk": ["Майже!", "Скриня перегонів зовсім поруч. Енергія й кристали, щоб дійти!", "Бракує однієї картки", "Джокер замінить будь-яку картку. Збери набір зараз!", "Фінал альбому", "Місяць скоро скінчиться. Діамантовий конверт дає золоті картки!"],
"ar": ["اقتربت!", "صندوق السباق قريب جدًا. طاقة وجواهر لتصل إليه!", "تنقص بطاقة واحدة", "الجوكر يحل محل أي بطاقة. أكمل المجموعة الآن!", "ختام الألبوم", "الشهر يوشك أن ينتهي. الظرف الماسي يجلب بطاقات ذهبية!"],
"id": ["Hampir!", "Peti balapan sudah dekat. Energi dan permata untuk sampai!", "Kurang satu kartu", "Joker menggantikan kartu apa pun. Lengkapi set sekarang!", "Final album", "Bulan segera berakhir. Paket berlian membawa kartu emas!"],
"th": ["อีกนิดเดียว!", "หีบแข่งใกล้แล้ว รับพลังงานและอัญมณีไปให้ถึง!", "ขาดการ์ดอีกใบ", "โจ๊กเกอร์แทนการ์ดใบไหนก็ได้ ครบชุดเลย!", "ตอนจบอัลบั้ม", "เดือนนี้ใกล้หมดแล้ว ซองเพชรมีการ์ดทองบ่อย!"],
"vi": ["Sắp tới rồi!", "Rương đua ở ngay trước mắt. Năng lượng và đá quý để về đích!", "Thiếu một thẻ", "Joker thay được mọi thẻ. Hoàn thành bộ ngay!", "Chung kết album", "Tháng sắp hết. Gói kim cương hay ra thẻ vàng!"],
"ja": ["あと少し！", "レースの宝箱はすぐそこ。エネルギーと宝石でゴールへ！", "カードがあと1枚", "ジョーカーはどのカードにもなれます。今すぐセット完成！", "アルバムのフィナーレ", "今月もあとわずか。ダイヤのパックは金のカードが出やすい！"],
"ko": ["거의 다 왔어요!", "레이스 상자가 코앞이에요. 에너지와 보석으로 도착해요!", "카드 한 장이 모자라요", "조커는 어떤 카드든 대신해요. 지금 세트를 완성해요!", "앨범 피날레", "이번 달이 곧 끝나요. 다이아몬드 팩에서 황금 카드가 잘 나와요!"],
"zh-Hans": ["就差一点！", "竞赛宝箱近在眼前。用能量和宝石冲过去！", "还差一张卡", "百搭卡可替代任意卡牌。现在就集齐套组！", "卡册终章", "本月即将结束。钻石卡包更容易出金卡！"],
"zh-Hant": ["就差一點！", "競賽寶箱近在眼前。用能量和寶石衝過去！", "還差一張卡", "百搭卡可替代任意卡牌。現在就集齊套組！", "卡冊終章", "本月即將結束。鑽石卡包更容易出金卡！"],
"hi": ["बस थोड़ा और!", "दौड़ का संदूक पास है। पहुँचने के लिए ऊर्जा और रत्न!", "एक कार्ड कम है", "जोकर किसी भी कार्ड की जगह ले लेता है। सेट अभी पूरा करो!", "एल्बम का फ़िनाले", "महीना ख़त्म होने वाला है। हीरे के पैक में सुनहरे कार्ड मिलते हैं!"],
"ms": ["Hampir!", "Peti perlumbaan sudah dekat. Tenaga dan permata untuk sampai!", "Kurang satu kad", "Joker menggantikan mana-mana kad. Lengkapkan set sekarang!", "Final album", "Bulan hampir tamat. Pek berlian membawa kad emas!"],
}
L = {l: dict(zip(K, v)) for l, v in R.items()}
assert all(len(v) == len(K) for v in R.values())
