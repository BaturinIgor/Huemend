# Dec 21: paint studio, gallery, lucky jar.
K = ["studio.title", "studio.progress", "studio.alldone", "studio.buy", "studio.done", "studio.nopaint",
     "gallery.title", "lottery.title", "lottery.odds", "lottery.left", "lottery.draw"]
R = {
"en": ["Paint Studio", "Painted %d of %d", "All paintings are done! Look at them in the gallery", "Buy paint", "The painting is finished! It's in the gallery now", "Out of this paint: buy a jar", "Gallery", "Lucky Jar", "Honest chances:", "Tickets left today: %d", "Draw"],
"ru": ["Мастерская красок", "Раскрашено %d из %d", "Все картины готовы! Посмотри их в галерее", "Купить краску", "Картина готова! Она уже в галерее", "Эта краска закончилась: купи банку", "Галерея", "Банка удачи", "Честные шансы:", "Билетов на сегодня: %d", "Тянуть"],
"de": ["Malstudio", "%d von %d bemalt", "Alle Bilder sind fertig! Sieh sie dir in der Galerie an", "Farbe kaufen", "Das Bild ist fertig! Es hängt jetzt in der Galerie", "Diese Farbe ist leer: kauf ein Glas", "Galerie", "Glücksglas", "Ehrliche Chancen:", "Lose heute übrig: %d", "Ziehen"],
"fr": ["Atelier de peinture", "%d sur %d peints", "Tous les tableaux sont finis ! Admire-les dans la galerie", "Acheter de la peinture", "Le tableau est fini ! Il est dans la galerie", "Plus de cette peinture : achète un pot", "Galerie", "Bocal de chance", "Chances honnêtes :", "Tickets restants aujourd'hui : %d", "Tirer"],
"es": ["Estudio de pintura", "Pintado %d de %d", "¡Todos los cuadros están listos! Míralos en la galería", "Comprar pintura", "¡Cuadro terminado! Ya está en la galería", "Sin esta pintura: compra un bote", "Galería", "Tarro de la suerte", "Probabilidades honestas:", "Boletos hoy: %d", "Sacar"],
"it": ["Studio di pittura", "Dipinte %d su %d", "Tutti i quadri sono pronti! Guardali in galleria", "Compra colore", "Quadro finito! Ora è in galleria", "Colore finito: compra un barattolo", "Galleria", "Barattolo fortunato", "Probabilità oneste:", "Biglietti rimasti oggi: %d", "Pesca"],
"pt": ["Estúdio de pintura", "Pintado %d de %d", "Todos os quadros prontos! Veja-os na galeria", "Comprar tinta", "Quadro pronto! Já está na galeria", "Acabou esta tinta: compre um pote", "Galeria", "Pote da sorte", "Chances honestas:", "Bilhetes hoje: %d", "Sortear"],
"nl": ["Schilderstudio", "%d van %d geverfd", "Alle schilderijen zijn klaar! Bekijk ze in de galerie", "Verf kopen", "Schilderij klaar! Het hangt in de galerie", "Deze verf is op: koop een pot", "Galerie", "Gelukspot", "Eerlijke kansen:", "Loten over vandaag: %d", "Trekken"],
"sv": ["Målarateljé", "Målat %d av %d", "Alla tavlor är klara! Titta på dem i galleriet", "Köp färg", "Tavlan är klar! Den hänger i galleriet", "Färgen är slut: köp en burk", "Galleri", "Lyckoburk", "Ärliga chanser:", "Lotter kvar i dag: %d", "Dra"],
"pl": ["Pracownia farb", "Pomalowano %d z %d", "Wszystkie obrazy gotowe! Zobacz je w galerii", "Kup farbę", "Obraz gotowy! Wisi już w galerii", "Ta farba się skończyła: kup słoik", "Galeria", "Słoik szczęścia", "Uczciwe szanse:", "Losy na dziś: %d", "Losuj"],
"tr": ["Boya Atölyesi", "%d / %d boyandı", "Tüm tablolar bitti! Galeride bak", "Boya al", "Tablo bitti! Artık galeride", "Bu boya bitti: bir kavanoz al", "Galeri", "Şans Kavanozu", "Dürüst şanslar:", "Bugün kalan bilet: %d", "Çek"],
"uk": ["Майстерня фарб", "Розфарбовано %d з %d", "Усі картини готові! Подивися їх у галереї", "Купити фарбу", "Картина готова! Вона вже в галереї", "Ця фарба скінчилася: купи банку", "Галерея", "Банка удачі", "Чесні шанси:", "Квитків на сьогодні: %d", "Тягнути"],
"ar": ["مرسم الألوان", "لُوّن %d من %d", "كل اللوحات جاهزة! شاهدها في المعرض", "اشترِ لونًا", "اكتملت اللوحة! إنها في المعرض الآن", "نفد هذا اللون: اشترِ برطمانًا", "المعرض", "برطمان الحظ", "فرص صادقة:", "التذاكر المتبقية اليوم: %d", "اسحب"],
"id": ["Studio Cat", "Diwarnai %d dari %d", "Semua lukisan selesai! Lihat di galeri", "Beli cat", "Lukisan selesai! Sekarang ada di galeri", "Cat ini habis: beli satu toples", "Galeri", "Toples Untung", "Peluang jujur:", "Tiket tersisa hari ini: %d", "Ambil"],
"th": ["สตูดิโอระบายสี", "ระบายแล้ว %d จาก %d", "ภาพวาดเสร็จครบแล้ว! ไปดูในแกลเลอรี", "ซื้อสี", "ภาพวาดเสร็จแล้ว! อยู่ในแกลเลอรีแล้ว", "สีนี้หมดแล้ว: ซื้อหนึ่งขวด", "แกลเลอรี", "โหลนำโชค", "โอกาสจริง:", "ตั๋ววันนี้เหลือ: %d", "จับ"],
"vi": ["Xưởng tô màu", "Đã tô %d/%d", "Tất cả tranh đã xong! Xem trong phòng tranh", "Mua màu", "Tranh xong rồi! Đã treo trong phòng tranh", "Hết màu này: mua một hũ", "Phòng tranh", "Hũ may mắn", "Tỉ lệ thật:", "Vé còn hôm nay: %d", "Bốc"],
"ja": ["ぬりえ工房", "%d/%d ぬれた", "全部の絵が完成！ギャラリーで見よう", "絵の具を買う", "絵が完成！ギャラリーに飾ったよ", "この絵の具がない：瓶を買おう", "ギャラリー", "しあわせの瓶", "本当の確率：", "今日の残りチケット：%d", "引く"],
"ko": ["색칠 공방", "%d/%d 색칠함", "그림을 모두 완성했어요! 갤러리에서 보세요", "물감 사기", "그림 완성! 갤러리에 걸렸어요", "이 물감이 다 떨어졌어요: 한 병 사세요", "갤러리", "행운 병", "정직한 확률:", "오늘 남은 티켓: %d", "뽑기"],
"zh-Hans": ["绘画工坊", "已上色 %d/%d", "所有画作完成！去画廊看看吧", "购买颜料", "画作完成！已挂进画廊", "这种颜料用完了：买一罐吧", "画廊", "幸运罐", "真实概率：", "今日剩余抽奖券：%d", "抽取"],
"zh-Hant": ["繪畫工坊", "已上色 %d/%d", "所有畫作完成！去畫廊看看吧", "購買顏料", "畫作完成！已掛進畫廊", "這種顏料用完了：買一罐吧", "畫廊", "幸運罐", "真實機率：", "今日剩餘抽獎券：%d", "抽取"],
"hi": ["रंग कार्यशाला", "%2$d में से %1$d रंगे", "सारी पेंटिंग पूरी! गैलरी में देखें", "रंग खरीदें", "पेंटिंग पूरी! अब गैलरी में है", "यह रंग खत्म: एक डिब्बा खरीदें", "गैलरी", "किस्मत का जार", "सच्चे मौके:", "आज बचे टिकट: %d", "निकालें"],
"ms": ["Studio Cat", "Diwarnakan %d daripada %d", "Semua lukisan siap! Lihat di galeri", "Beli cat", "Lukisan siap! Kini di galeri", "Cat ini habis: beli satu balang", "Galeri", "Balang Tuah", "Peluang jujur:", "Tiket berbaki hari ini: %d", "Cabut"],
}
for l, v in R.items(): assert len(v) == len(K), (l, len(v))
L = {l: dict(zip(K, v)) for l, v in R.items()}
