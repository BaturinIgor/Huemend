# Dec 21: event-only treasure cards in the album (Igor).
K = ["treasure.title", "treasure.how", "treasure.src.race", "treasure.src.marathon", "treasure.src.calendar", "treasure.src.ladder", "treasure.reward", "treasure.pack", "treasure.sapphire", "treasure.diamond"]
R = {
"en": ["Event treasures", "How to get it", "Paint Race: diamond chest", "Energy marathon: last step", "Daily gifts: day 7", "Gift path: last step", "All 6: energy, gems and 2 rainbows", "Treasure pack", "Sapphire", "Diamond"],
"ru": ["Сокровища ивентов", "Как получить", "Гонка красок: алмазный сундук", "Энергомарафон: последняя ступень", "Подарки дня: 7-й день", "Тропинка подарков: последняя ступень", "Все 6: энергия, кристаллы и 2 радуги", "Особый конверт", "Сапфировая", "Бриллиантовая"],
"de": ["Event-Schätze", "So bekommst du sie", "Farbrennen: Diamanttruhe", "Energiemarathon: letzte Stufe", "Tagesgeschenke: Tag 7", "Geschenkpfad: letzte Stufe", "Alle 6: Energie, Juwelen und 2 Regenbögen", "Schatzpäckchen", "Saphir", "Diamant"],
"fr": ["Trésors d'événement", "Comment l'obtenir", "Course des couleurs : coffre diamant", "Marathon d'énergie : dernière étape", "Cadeaux du jour : jour 7", "Chemin des cadeaux : dernière étape", "Les 6 : énergie, gemmes et 2 arcs-en-ciel", "Pochette trésor", "Saphir", "Diamant"],
"es": ["Tesoros de eventos", "Cómo conseguirla", "Carrera de colores: cofre de diamante", "Maratón de energía: último paso", "Regalos diarios: día 7", "Camino de regalos: último paso", "Las 6: energía, gemas y 2 arcoíris", "Sobre tesoro", "Zafiro", "Diamante"],
"it": ["Tesori degli eventi", "Come ottenerla", "Gara dei colori: forziere diamante", "Maratona di energia: ultimo gradino", "Regali del giorno: giorno 7", "Sentiero dei regali: ultimo gradino", "Tutte e 6: energia, gemme e 2 arcobaleni", "Busta tesoro", "Zaffiro", "Diamante"],
"pt": ["Tesouros de eventos", "Como conseguir", "Corrida de cores: baú de diamante", "Maratona de energia: último degrau", "Presentes do dia: dia 7", "Trilha de presentes: último degrau", "Todas as 6: energia, gemas e 2 arco-íris", "Pacote tesouro", "Safira", "Diamante"],
"nl": ["Evenementschatten", "Zo krijg je hem", "Kleurenrace: diamanten kist", "Energiemarathon: laatste trede", "Dagcadeaus: dag 7", "Cadeaupad: laatste trede", "Alle 6: energie, edelstenen en 2 regenbogen", "Schattenpakje", "Saffier", "Diamant"],
"sv": ["Eventskatter", "Så får du den", "Färgloppet: diamantkista", "Energimaraton: sista steget", "Dagens gåvor: dag 7", "Gåvostigen: sista steget", "Alla 6: energi, ädelstenar och 2 regnbågar", "Skattpaket", "Safir", "Diamant"],
"pl": ["Skarby wydarzeń", "Jak zdobyć", "Wyścig kolorów: diamentowa skrzynia", "Maraton energii: ostatni stopień", "Prezenty dnia: dzień 7", "Ścieżka prezentów: ostatni stopień", "Wszystkie 6: energia, klejnoty i 2 tęcze", "Paczka skarbów", "Szafirowa", "Diamentowa"],
"tr": ["Etkinlik hazineleri", "Nasıl alınır", "Renk yarışı: elmas sandık", "Enerji maratonu: son basamak", "Günlük hediyeler: 7. gün", "Hediye yolu: son basamak", "6'sı birden: enerji, mücevher ve 2 gökkuşağı", "Hazine paketi", "Safir", "Elmas"],
"uk": ["Скарби івентів", "Як отримати", "Перегони фарб: діамантова скриня", "Енергомарафон: остання сходинка", "Подарунки дня: 7-й день", "Стежка подарунків: остання сходинка", "Усі 6: енергія, кристали і 2 веселки", "Особливий конверт", "Сапфірова", "Діамантова"],
"ar": ["كنوز الفعاليات", "كيف تحصل عليها", "سباق الألوان: الصندوق الماسي", "ماراثون الطاقة: الدرجة الأخيرة", "هدايا اليوم: اليوم 7", "درب الهدايا: الدرجة الأخيرة", "الست كلها: طاقة وجواهر وقوسا قزح", "ظرف الكنز", "ياقوتية", "ماسية"],
"id": ["Harta event", "Cara mendapatkan", "Balap warna: peti berlian", "Maraton energi: anak tangga terakhir", "Hadiah harian: hari ke-7", "Jalur hadiah: anak tangga terakhir", "Semua 6: energi, permata, dan 2 pelangi", "Paket harta", "Safir", "Berlian"],
"th": ["สมบัติกิจกรรม", "วิธีรับ", "แข่งสี: หีบเพชร", "มาราธอนพลังงาน: ขั้นสุดท้าย", "ของขวัญรายวัน: วันที่ 7", "เส้นทางของขวัญ: ขั้นสุดท้าย", "ครบ 6 ใบ: พลังงาน อัญมณี และรุ้ง 2 อัน", "ซองสมบัติ", "ไพลิน", "เพชร"],
"vi": ["Kho báu sự kiện", "Cách nhận", "Đua màu: rương kim cương", "Marathon năng lượng: bậc cuối", "Quà mỗi ngày: ngày 7", "Đường quà: bậc cuối", "Đủ 6: năng lượng, đá quý và 2 cầu vồng", "Gói kho báu", "Sapphire", "Kim cương"],
"ja": ["イベントの宝物", "入手方法", "カラーレース：ダイヤの宝箱", "エナジーマラソン：最後の段", "毎日のギフト：7日目", "ギフトの小道：最後の段", "6枚すべて：エナジー、ジェム、虹2つ", "宝物パック", "サファイア", "ダイヤ"],
"ko": ["이벤트 보물", "얻는 방법", "색깔 레이스: 다이아 상자", "에너지 마라톤: 마지막 단계", "오늘의 선물: 7일째", "선물 길: 마지막 단계", "6장 모두: 에너지, 보석, 무지개 2개", "보물 팩", "사파이어", "다이아"],
"zh-Hans": ["活动宝藏", "获取方式", "色彩竞赛：钻石宝箱", "能量马拉松：最后一级", "每日礼物：第 7 天", "礼物小路：最后一级", "集齐 6 张：能量、宝石和 2 道彩虹", "宝藏卡包", "蓝宝石", "钻石"],
"zh-Hant": ["活動寶藏", "獲取方式", "色彩競賽：鑽石寶箱", "能量馬拉松：最後一級", "每日禮物：第 7 天", "禮物小路：最後一級", "集齊 6 張：能量、寶石和 2 道彩虹", "寶藏卡包", "藍寶石", "鑽石"],
"hi": ["इवेंट के ख़ज़ाने", "कैसे पाएँ", "रंग दौड़: हीरे की संदूक", "ऊर्जा मैराथन: आख़िरी सीढ़ी", "रोज़ के उपहार: दिन 7", "उपहार राह: आख़िरी सीढ़ी", "सभी 6: ऊर्जा, रत्न और 2 इंद्रधनुष", "ख़ज़ाना पैक", "नीलम", "हीरा"],
"ms": ["Harta acara", "Cara dapatkan", "Lumba warna: peti berlian", "Maraton tenaga: anak tangga terakhir", "Hadiah harian: hari ke-7", "Laluan hadiah: anak tangga terakhir", "Semua 6: tenaga, permata dan 2 pelangi", "Pek harta", "Nilam", "Berlian"],
}
L = {l: dict(zip(K, v)) for l, v in R.items()}
