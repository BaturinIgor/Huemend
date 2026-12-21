# Dec 22: daily chest button while tasks are open.
K = ["daily.left"]
R = {
"en": ["Tasks left: %d"], "ru": ["Осталось заданий: %d"], "de": ["Noch Aufgaben: %d"], "fr": ["Tâches restantes : %d"],
"es": ["Tareas restantes: %d"], "it": ["Compiti rimasti: %d"], "pt": ["Tarefas restantes: %d"], "nl": ["Nog taken: %d"],
"sv": ["Uppgifter kvar: %d"], "pl": ["Zostało zadań: %d"], "tr": ["Kalan görev: %d"], "uk": ["Залишилось завдань: %d"],
"ar": ["المهام المتبقية: %d"], "id": ["Tugas tersisa: %d"], "th": ["งานที่เหลือ: %d"], "vi": ["Nhiệm vụ còn lại: %d"],
"ja": ["残りのタスク：%d"], "ko": ["남은 과제: %d"], "zh-Hans": ["剩余任务：%d"], "zh-Hant": ["剩餘任務：%d"],
"hi": ["बचे काम: %d"], "ms": ["Tugasan berbaki: %d"],
}
L = {l: dict(zip(K, v)) for l, v in R.items()}

# Winter Lights reminders
W = {
"en": ["Winter Lights are on in the valley! Light the trees with Plum.", "Winter Lights end in 2 days: collect your last rewards!"],
"ru": ["В долине зажглись «Зимние огни»! Зажги ёлки вместе с Пламом.", "«Зимние огни» закончатся через 2 дня: забери последние награды!"],
"de": ["Die Winterlichter leuchten im Tal! Schmücke die Bäume mit Plum.", "Die Winterlichter enden in 2 Tagen: hol dir die letzten Belohnungen!"],
"fr": ["Les Lumières d'hiver brillent dans la vallée ! Illumine les sapins avec Plum.", "Les Lumières d'hiver finissent dans 2 jours : récupère tes dernières récompenses !"],
"es": ["¡Las Luces de invierno brillan en el valle! Ilumina los árboles con Plum.", "Las Luces de invierno terminan en 2 días: ¡recoge tus últimas recompensas!"],
"it": ["Le Luci d'inverno brillano nella valle! Illumina gli alberi con Plum.", "Le Luci d'inverno finiscono tra 2 giorni: ritira gli ultimi premi!"],
"pt": ["As Luzes de inverno acenderam no vale! Ilumine as árvores com o Plum.", "As Luzes de inverno acabam em 2 dias: pegue suas últimas recompensas!"],
"nl": ["De Winterlichtjes branden in het dal! Versier de bomen met Plum.", "De Winterlichtjes eindigen over 2 dagen: haal je laatste beloningen!"],
"sv": ["Vinterljusen lyser i dalen! Tänd granarna med Plum.", "Vinterljusen slutar om 2 dagar: hämta dina sista belöningar!"],
"pl": ["Zimowe światła rozbłysły w dolinie! Rozświetl choinki z Plumem.", "Zimowe światła kończą się za 2 dni: odbierz ostatnie nagrody!"],
"tr": ["Kış Işıkları vadide yandı! Plum ile ağaçları ışıklandır.", "Kış Işıkları 2 gün sonra bitiyor: son ödüllerini al!"],
"uk": ["У долині засяяли «Зимові вогні»! Запали ялинки разом із Пламом.", "«Зимові вогні» закінчаться за 2 дні: забери останні нагороди!"],
"ar": ["أضواء الشتاء أُضيئت في الوادي! زيّن الأشجار مع بلَم.", "تنتهي أضواء الشتاء بعد يومين: اجمع آخر جوائزك!"],
"id": ["Lampu Musim Dingin menyala di lembah! Terangi pohon bersama Plum.", "Lampu Musim Dingin berakhir 2 hari lagi: ambil hadiah terakhirmu!"],
"th": ["ไฟฤดูหนาวสว่างไสวทั่วหุบเขาแล้ว! มาประดับต้นไม้กับพลัมกัน", "ไฟฤดูหนาวจะจบในอีก 2 วัน: รับรางวัลสุดท้ายเลย!"],
"vi": ["Đèn Mùa Đông đã sáng khắp thung lũng! Cùng Plum thắp sáng cây thông.", "Đèn Mùa Đông kết thúc sau 2 ngày: nhận nốt phần thưởng nhé!"],
"ja": ["谷に冬の灯りがともったよ！プラムと木を飾ろう。", "冬の灯りはあと2日で終わり：最後のごほうびを受け取ろう！"],
"ko": ["계곡에 겨울 불빛이 켜졌어요! 플럼과 나무를 밝혀요.", "겨울 불빛이 2일 후 끝나요: 마지막 보상을 받으세요!"],
"zh-Hans": ["山谷里的冬日灯火点亮啦！和梅子一起装饰树木吧。", "冬日灯火将在2天后结束：快领取最后的奖励！"],
"zh-Hant": ["山谷裡的冬日燈火點亮啦！和梅子一起裝飾樹木吧。", "冬日燈火將在2天後結束：快領取最後的獎勵！"],
"hi": ["घाटी में सर्दियों की रोशनी जगमगा उठी! प्लम के साथ पेड़ सजाओ।", "सर्दियों की रोशनी 2 दिन में खत्म: अपने आखिरी इनाम ले लो!"],
"ms": ["Lampu Musim Sejuk menyala di lembah! Terangi pokok bersama Plum.", "Lampu Musim Sejuk tamat dalam 2 hari: ambil ganjaran terakhir anda!"],
}
for l, v in W.items():
    L[l]["notif.winter"] = v[0]
    L[l]["notif.winter.end"] = v[1]

# level-up: what opens now
N = {"en": ("New!", "Boost"), "ru": ("Новое!", "Буст"), "de": ("Neu!", "Boost"), "fr": ("Nouveau !", "Boost"),
     "es": ("¡Nuevo!", "Impulso"), "it": ("Novità!", "Boost"), "pt": ("Novo!", "Turbo"), "nl": ("Nieuw!", "Boost"),
     "sv": ("Nytt!", "Boost"), "pl": ("Nowość!", "Doładowanie"), "tr": ("Yeni!", "Güçlendirme"), "uk": ("Нове!", "Буст"),
     "ar": ("جديد!", "تعزيز"), "id": ("Baru!", "Boost"), "th": ("ใหม่!", "บูสต์"), "vi": ("Mới!", "Tăng tốc"),
     "ja": ("新登場！", "ブースト"), "ko": ("새로 열림!", "부스트"), "zh-Hans": ("新内容！", "加速"), "zh-Hant": ("新內容！", "加速"),
     "hi": ("नया!", "बूस्ट"), "ms": ("Baharu!", "Galakan")}
for l, (new, boost) in N.items():
    L[l]["lvl.new"] = new
    for m in (2, 4, 8):
        L[l]["boost.x%d" % m] = "%s ×%d" % (boost, m)
