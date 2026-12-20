# Dec 20, review r4: Plum's hint when stars already cover the next restoration.
K = ["plum.canRestore", "mg.pity"]
R = {
"en": ["You have enough stars! Open the valley and bring back some colour.", "The jackpot is sure within %d plays."],
"ru": ["Звёзд уже хватает! Открой долину и верни ей цвет.", "Джекпот гарантирован через %d игр."],
"de": ["Du hast genug Sterne! Öffne das Tal und bring Farbe zurück.", "Der Jackpot kommt sicher in %d Spielen."],
"fr": ["Tu as assez d'étoiles ! Ouvre la vallée et rends-lui ses couleurs.", "Le jackpot est garanti dans %d parties."],
"es": ["¡Ya tienes estrellas! Abre el valle y devuélvele el color.", "El premio mayor es seguro en %d jugadas."],
"it": ["Hai abbastanza stelle! Apri la valle e ridalle colore.", "Il jackpot è garantito entro %d giocate."],
"pt": ["Você já tem estrelas! Abra o vale e devolva a cor.", "O prêmio máximo é garantido em %d jogadas."],
"nl": ["Je hebt genoeg sterren! Open het dal en breng de kleur terug.", "De jackpot komt zeker binnen %d beurten."],
"sv": ["Du har tillräckligt med stjärnor! Öppna dalen och ge tillbaka färgen.", "Jackpotten kommer säkert inom %d spel."],
"pl": ["Masz dość gwiazdek! Otwórz dolinę i przywróć jej kolory.", "Jackpot jest pewny w ciągu %d gier."],
"tr": ["Yeterince yıldızın var! Vadiyi aç ve rengini geri getir.", "Büyük ödül %d oyun içinde kesin."],
"uk": ["Зірок уже досить! Відкрий долину й поверни їй колір.", "Джекпот гарантовано через %d ігор."],
"ar": ["لديك نجوم كافية! افتح الوادي وأعِد إليه ألوانه.", "الجائزة الكبرى مؤكدة خلال %d محاولة."],
"id": ["Bintangmu sudah cukup! Buka lembah dan kembalikan warnanya.", "Jackpot pasti dalam %d permainan."],
"th": ["ดาวพอแล้ว! เปิดหุบเขาแล้วคืนสีสันให้มันเลย", "แจ็คพอตได้แน่ภายใน %d ครั้ง"],
"vi": ["Bạn đủ sao rồi! Mở thung lũng và trả lại màu sắc nhé.", "Chắc chắn trúng giải lớn trong %d lượt."],
"ja": ["星がたまったよ！谷を開いて色を取り戻そう。", "%d回以内にジャックポット確定。"],
"ko": ["별이 충분해요! 골짜기를 열고 색을 되찾아요.", "%d번 안에 잭팟이 확정돼요."],
"zh-Hans": ["星星够啦！打开山谷，把颜色找回来吧。", "%d次内必出大奖。"],
"zh-Hant": ["星星夠啦！打開山谷，把顏色找回來吧。", "%d次內必出大獎。"],
"hi": ["तारे काफ़ी हो गए! घाटी खोलो और रंग वापस लाओ।", "%d खेलों के भीतर जैकपॉट पक्का।"],
"ms": ["Bintang anda sudah cukup! Buka lembah dan kembalikan warnanya.", "Jackpot pasti dalam %d permainan."],
}
L = {l: dict(zip(K, v)) for l, v in R.items()}
assert all(len(v) == len(K) for v in R.values())
