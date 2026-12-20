# Dec 20, review r4: Plum's hint when stars already cover the next restoration.
K = ["plum.canRestore"]
R = {
"en": ["You have enough stars! Open the valley and bring back some colour."],
"ru": ["Звёзд уже хватает! Открой долину и верни ей цвет."],
"de": ["Du hast genug Sterne! Öffne das Tal und bring Farbe zurück."],
"fr": ["Tu as assez d'étoiles ! Ouvre la vallée et rends-lui ses couleurs."],
"es": ["¡Ya tienes estrellas! Abre el valle y devuélvele el color."],
"it": ["Hai abbastanza stelle! Apri la valle e ridalle colore."],
"pt": ["Você já tem estrelas! Abra o vale e devolva a cor."],
"nl": ["Je hebt genoeg sterren! Open het dal en breng de kleur terug."],
"sv": ["Du har tillräckligt med stjärnor! Öppna dalen och ge tillbaka färgen."],
"pl": ["Masz dość gwiazdek! Otwórz dolinę i przywróć jej kolory."],
"tr": ["Yeterince yıldızın var! Vadiyi aç ve rengini geri getir."],
"uk": ["Зірок уже досить! Відкрий долину й поверни їй колір."],
"ar": ["لديك نجوم كافية! افتح الوادي وأعِد إليه ألوانه."],
"id": ["Bintangmu sudah cukup! Buka lembah dan kembalikan warnanya."],
"th": ["ดาวพอแล้ว! เปิดหุบเขาแล้วคืนสีสันให้มันเลย"],
"vi": ["Bạn đủ sao rồi! Mở thung lũng và trả lại màu sắc nhé."],
"ja": ["星がたまったよ！谷を開いて色を取り戻そう。"],
"ko": ["별이 충분해요! 골짜기를 열고 색을 되찾아요."],
"zh-Hans": ["星星够啦！打开山谷，把颜色找回来吧。"],
"zh-Hant": ["星星夠啦！打開山谷，把顏色找回來吧。"],
"hi": ["तारे काफ़ी हो गए! घाटी खोलो और रंग वापस लाओ।"],
"ms": ["Bintang anda sudah cukup! Buka lembah dan kembalikan warnanya."],
}
L = {l: dict(zip(K, v)) for l, v in R.items()}
assert all(len(v) == len(K) for v in R.values())
