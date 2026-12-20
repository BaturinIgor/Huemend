# Dec 20: mini-game of the week (trail, wheel, drip).
K = ["mg.trail", "mg.wheel", "mg.drip", "mg.play.trail", "mg.play.wheel", "mg.play.drip", "mg.odds", "mg.milestone", "mg.nobrushes", "mg.jackpot", "mg.lap", "mg.back", "mg.week"]
R = {
"en": ["Plume's Trail", "Paint Wheel", "Paint Drop", "Roll", "Spin", "Drop", "Odds", "Next prize: %d/%d", "Brushes come from orders", "JACKPOT!", "Lap complete!", "Back", "This week"],
"ru": ["Тропа Плюм", "Колесо красок", "Краскопад", "Бросить", "Крутить", "Капнуть", "Шансы", "До награды: %d/%d", "Кисти дают за заказы", "ДЖЕКПОТ!", "Круг пройден!", "Назад", "На этой неделе"],
"de": ["Plumes Pfad", "Farbrad", "Farbtropfen", "Würfeln", "Drehen", "Tropfen", "Chancen", "Nächster Preis: %d/%d", "Pinsel gibt es für Aufträge", "JACKPOT!", "Runde geschafft!", "Zurück", "Diese Woche"],
"fr": ["Sentier de Plume", "Roue des couleurs", "Goutte de couleur", "Lancer", "Tourner", "Lâcher", "Chances", "Prochain prix : %d/%d", "Les pinceaux viennent des commandes", "JACKPOT !", "Tour terminé !", "Retour", "Cette semaine"],
"es": ["Sendero de Plume", "Rueda de colores", "Gota de color", "Tirar", "Girar", "Soltar", "Probabilidades", "Próximo premio: %d/%d", "Los pinceles salen de los pedidos", "¡PREMIO GORDO!", "¡Vuelta completada!", "Atrás", "Esta semana"],
"it": ["Sentiero di Plume", "Ruota dei colori", "Goccia di colore", "Lancia", "Gira", "Lascia", "Probabilità", "Prossimo premio: %d/%d", "I pennelli arrivano dagli ordini", "JACKPOT!", "Giro completato!", "Indietro", "Questa settimana"],
"pt": ["Trilha da Plume", "Roda das Cores", "Gota de Cor", "Rolar", "Girar", "Soltar", "Chances", "Próximo prêmio: %d/%d", "Pincéis vêm dos pedidos", "JACKPOT!", "Volta completa!", "Voltar", "Esta semana"],
"nl": ["Plumes Pad", "Verfrad", "Verfdruppel", "Gooien", "Draaien", "Laten vallen", "Kansen", "Volgende prijs: %d/%d", "Penselen krijg je voor bestellingen", "JACKPOT!", "Ronde voltooid!", "Terug", "Deze week"],
"sv": ["Plumes stig", "Färghjulet", "Färgdroppen", "Slå", "Snurra", "Släpp", "Chanser", "Nästa pris: %d/%d", "Penslar får du för beställningar", "JACKPOTT!", "Varvet klart!", "Tillbaka", "Den här veckan"],
"pl": ["Ścieżka Plume", "Koło barw", "Kropla barw", "Rzuć", "Zakręć", "Upuść", "Szanse", "Do nagrody: %d/%d", "Pędzle dostajesz za zamówienia", "JACKPOT!", "Okrążenie!", "Wstecz", "W tym tygodniu"],
"tr": ["Plume'un Yolu", "Renk Çarkı", "Renk Damlası", "Zar at", "Çevir", "Bırak", "Olasılıklar", "Sonraki ödül: %d/%d", "Fırçalar siparişlerden gelir", "BÜYÜK İKRAMİYE!", "Tur tamam!", "Geri", "Bu hafta"],
"uk": ["Стежка Плюм", "Колесо фарб", "Фарбопад", "Кинути", "Крутити", "Капнути", "Шанси", "До нагороди: %d/%d", "Пензлі дають за замовлення", "ДЖЕКПОТ!", "Коло пройдено!", "Назад", "Цього тижня"],
"ar": ["درب بلوم", "عجلة الألوان", "قطرة الألوان", "ارمِ", "أدِر", "أسقِط", "الاحتمالات", "الجائزة التالية: %d/%d", "تحصل على الفُرش من الطلبات", "الجائزة الكبرى!", "اكتملت الجولة!", "رجوع", "هذا الأسبوع"],
"id": ["Jalur Plume", "Roda Warna", "Tetes Warna", "Lempar", "Putar", "Jatuhkan", "Peluang", "Hadiah berikutnya: %d/%d", "Kuas didapat dari pesanan", "JACKPOT!", "Satu putaran!", "Kembali", "Minggu ini"],
"th": ["เส้นทางพลูม", "วงล้อสี", "หยดสี", "ทอย", "หมุน", "หยด", "โอกาส", "รางวัลถัดไป: %d/%d", "ได้พู่กันจากออร์เดอร์", "แจ็กพอต!", "ครบรอบแล้ว!", "กลับ", "สัปดาห์นี้"],
"vi": ["Lối mòn của Plume", "Vòng quay sắc màu", "Giọt màu", "Tung", "Quay", "Thả", "Tỉ lệ", "Phần thưởng kế: %d/%d", "Cọ vẽ có từ đơn hàng", "JACKPOT!", "Hết một vòng!", "Quay lại", "Tuần này"],
"ja": ["プルームの小道", "カラーホイール", "カラードロップ", "ふる", "まわす", "おとす", "確率", "次の報酬: %d/%d", "筆は注文でもらえます", "ジャックポット！", "1周クリア！", "もどる", "今週"],
"ko": ["플룸의 오솔길", "물감 룰렛", "물감 방울", "굴리기", "돌리기", "떨어뜨리기", "확률", "다음 보상: %d/%d", "붓은 주문으로 얻어요", "잭팟!", "한 바퀴 완료!", "뒤로", "이번 주"],
"zh-Hans": ["普露姆小径", "颜料转盘", "颜料滴落", "掷骰", "旋转", "滴落", "概率", "下个奖励：%d/%d", "完成订单可得画笔", "大奖！", "跑完一圈！", "返回", "本周"],
"zh-Hant": ["普露姆小徑", "顏料轉盤", "顏料滴落", "擲骰", "旋轉", "滴落", "機率", "下個獎勵：%d/%d", "完成訂單可得畫筆", "大獎！", "跑完一圈！", "返回", "本週"],
"hi": ["प्लूम की पगडंडी", "रंगों का पहिया", "रंग की बूँद", "फेंको", "घुमाओ", "गिराओ", "संभावनाएँ", "अगला इनाम: %d/%d", "ब्रश ऑर्डर से मिलते हैं", "जैकपॉट!", "चक्कर पूरा!", "वापस", "इस हफ़्ते"],
"ms": ["Laluan Plume", "Roda Warna", "Titisan Warna", "Baling", "Putar", "Jatuhkan", "Peluang", "Hadiah seterusnya: %d/%d", "Berus diperoleh daripada pesanan", "JACKPOT!", "Satu pusingan!", "Kembali", "Minggu ini"],
}
L = {l: dict(zip(K, v)) for l, v in R.items()}
