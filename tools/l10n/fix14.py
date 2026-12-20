# Dec 20 r5: retention notifications.
K = ["notif.oneplus", "notif.marathon"]
R = {
"en": ["Your free 1+1 pack is waiting!", "The energy marathon ends in 1 hour: grab the next reward!"],
"ru": ["Бесплатная копия набора 1+1 ждёт тебя!", "Энергомарафон закончится через час: успей забрать награду!"],
"de": ["Dein gratis 1+1-Paket wartet!", "Der Energie-Marathon endet in 1 Stunde: hol dir die nächste Belohnung!"],
"fr": ["Ton pack 1+1 gratuit t'attend !", "Le marathon d'énergie finit dans 1 heure : prends la prochaine récompense !"],
"es": ["¡Tu pack 1+1 gratis te espera!", "El maratón de energía acaba en 1 hora: ¡consigue el siguiente premio!"],
"it": ["Il tuo pacchetto 1+1 gratis ti aspetta!", "La maratona d'energia finisce tra 1 ora: prendi il prossimo premio!"],
"pt": ["Seu pacote 1+1 grátis está esperando!", "A maratona de energia acaba em 1 hora: pegue o próximo prêmio!"],
"nl": ["Je gratis 1+1-pakket wacht!", "De energiemarathon eindigt over 1 uur: pak de volgende beloning!"],
"sv": ["Ditt gratis 1+1-paket väntar!", "Energimaratonet slutar om 1 timme: ta nästa belöning!"],
"pl": ["Twój darmowy pakiet 1+1 czeka!", "Maraton energii kończy się za godzinę: zgarnij kolejną nagrodę!"],
"tr": ["Bedava 1+1 paketin seni bekliyor!", "Enerji maratonu 1 saat sonra bitiyor: sıradaki ödülü kap!"],
"uk": ["Безкоштовна копія набору 1+1 чекає!", "Енергомарафон закінчиться за годину: встигни забрати нагороду!"],
"ar": ["حزمة 1+1 المجانية بانتظارك!", "ينتهي ماراثون الطاقة بعد ساعة: خذ الجائزة التالية!"],
"id": ["Paket 1+1 gratismu menunggu!", "Maraton energi berakhir 1 jam lagi: ambil hadiah berikutnya!"],
"th": ["แพ็ก 1+1 ฟรีของคุณรออยู่!", "มาราธอนพลังงานจะจบใน 1 ชั่วโมง รีบรับรางวัลถัดไป!"],
"vi": ["Gói 1+1 miễn phí đang chờ bạn!", "Marathon năng lượng kết thúc sau 1 giờ: nhận phần thưởng tiếp theo!"],
"ja": ["無料の1+1パックが届いています！", "エネルギーマラソンはあと1時間！次のごほうびをゲットしよう！"],
"ko": ["무료 1+1 팩이 기다려요!", "에너지 마라톤이 1시간 후 끝나요: 다음 보상을 받으세요!"],
"zh-Hans": ["免费的1+1礼包在等你！", "能量马拉松1小时后结束：快领下一个奖励！"],
"zh-Hant": ["免費的1+1禮包在等你！", "能量馬拉松1小時後結束：快領下一個獎勵！"],
"hi": ["आपका मुफ़्त 1+1 पैक इंतज़ार कर रहा है!", "ऊर्जा मैराथन 1 घंटे में खत्म: अगला इनाम ले लें!"],
"ms": ["Pek 1+1 percuma anda sedang menunggu!", "Maraton tenaga tamat dalam 1 jam: ambil ganjaran seterusnya!"],
}
L = {l: dict(zip(K, v)) for l, v in R.items()}
