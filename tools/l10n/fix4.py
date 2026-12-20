# Dec 20: intro comic (5 panels) in every language.
K = ["intro.panel1", "intro.panel2", "intro.panel3", "intro.panel4", "intro.panel5", "intro.skip", "intro.next"]
R = {
"en": ["The Valley of Hues was the brightest place in the world…", "…until one night the Gloom came.", "It drank every last drop of colour.", "By morning the valley woke up grey.", "But one drop was left!", "Skip", "Next"],
"ru": ["Долина Красок была самой яркой на свете…", "…пока однажды ночью не пришла Хмарь.", "Она выпила все краски до капли.", "Утром долина проснулась серой.", "Но одна капля осталась!", "Пропустить", "Дальше"],
"de": ["Das Tal der Farben war der bunteste Ort der Welt…", "…bis eines Nachts Trübsal kam.", "Sie trank jeden Tropfen Farbe aus.", "Am Morgen erwachte das Tal ganz grau.", "Doch ein Tropfen war geblieben!", "Überspringen", "Weiter"],
"fr": ["La Vallée des Couleurs était l'endroit le plus vif du monde…", "…jusqu'au soir où vint la Grisaille.", "Elle but chaque goutte de couleur.", "Au matin, la vallée se réveilla toute grise.", "Mais il restait une goutte !", "Passer", "Suivant"],
"es": ["El Valle de los Colores era el lugar más vivo del mundo…", "…hasta que una noche llegó Nubarrón.", "Se bebió hasta la última gota de color.", "Por la mañana el valle despertó gris.", "¡Pero quedó una gota!", "Saltar", "Siguiente"],
"it": ["La Valle dei Colori era il posto più vivace del mondo…", "…finché una notte arrivò Nuvolone.", "Bevve fino all'ultima goccia di colore.", "Al mattino la valle si svegliò grigia.", "Ma una goccia era rimasta!", "Salta", "Avanti"],
"pt": ["O Vale das Cores era o lugar mais vivo do mundo…", "…até que uma noite chegou a Nuvem Cinza.", "Ela bebeu até a última gota de cor.", "De manhã, o vale acordou cinza.", "Mas sobrou uma gota!", "Pular", "Próximo"],
"nl": ["Het Kleurendal was de vrolijkste plek ter wereld…", "…tot op een nacht Somberwolk kwam.", "Die dronk elke druppel kleur op.", "'s Ochtends werd het dal grijs wakker.", "Maar er was één druppel over!", "Overslaan", "Verder"],
"sv": ["Färgdalen var den gladaste platsen i världen…", "…tills en natt då Gråmolnet kom.", "Det drack upp varenda droppe färg.", "På morgonen vaknade dalen grå.", "Men en droppe fanns kvar!", "Hoppa över", "Nästa"],
"pl": ["Dolina Barw była najbarwniejszym miejscem na świecie…", "…aż pewnej nocy przyszła Szaruga.", "Wypiła każdą kroplę koloru.", "Rano dolina obudziła się szara.", "Ale została jedna kropla!", "Pomiń", "Dalej"],
"tr": ["Renkler Vadisi dünyanın en canlı yeriydi…", "…ta ki bir gece Kasvet gelene dek.", "Rengin son damlasına kadar içti.", "Sabah vadi gri uyandı.", "Ama bir damla kalmıştı!", "Geç", "İleri"],
"uk": ["Долина Барв була найяскравішим місцем у світі…", "…аж поки однієї ночі не прийшла Хмара.", "Вона випила всі фарби до краплі.", "Вранці долина прокинулася сірою.", "Але одна крапля лишилася!", "Пропустити", "Далі"],
"ar": ["كان وادي الألوان أكثر الأماكن إشراقًا في العالم…", "…حتى جاءت الغيمة ذات ليلة.", "شربت كل قطرة من الألوان.", "في الصباح استيقظ الوادي رماديًا.", "لكن بقيت قطرة واحدة!", "تخطٍّ", "التالي"],
"id": ["Lembah Warna adalah tempat paling cerah di dunia…", "…sampai suatu malam datanglah si Mendung.", "Ia meminum setiap tetes warna.", "Paginya lembah terbangun kelabu.", "Tapi satu tetes masih tersisa!", "Lewati", "Lanjut"],
"th": ["หุบเขาแห่งสีเคยเป็นที่ที่สดใสที่สุดในโลก…", "…จนคืนหนึ่งเมฆหม่นก็มาถึง", "มันดื่มสีไปจนหมดทุกหยด", "พอเช้า หุบเขาก็ตื่นมาเป็นสีเทา", "แต่ยังเหลืออยู่หนึ่งหยด!", "ข้าม", "ถัดไป"],
"vi": ["Thung Lũng Sắc Màu từng là nơi rực rỡ nhất thế giới…", "…cho đến một đêm Mây Xám kéo đến.", "Nó uống cạn từng giọt màu.", "Sáng ra, thung lũng thức dậy xám xịt.", "Nhưng vẫn còn một giọt!", "Bỏ qua", "Tiếp"],
"ja": ["色の谷は 世界でいちばん カラフルな場所でした…", "…ある夜、ドンヨリが やって来るまでは。", "ドンヨリは 色を一滴のこらず 飲みほしました。", "朝、谷は 灰色のまま 目を覚ましました。", "でも、一滴だけ 残っていたのです！", "スキップ", "つぎへ"],
"ko": ["색의 골짜기는 세상에서 가장 화사한 곳이었어요…", "…어느 밤 먹구름이 찾아오기 전까지는요.", "먹구름은 색을 한 방울도 남김없이 마셨어요.", "아침이 되자 골짜기는 잿빛으로 깨어났어요.", "하지만 한 방울이 남아 있었어요!", "건너뛰기", "다음"],
"zh-Hans": ["彩色山谷曾是世上最明亮的地方……", "……直到某天夜里，阴霾来了。", "它把颜色喝得一滴不剩。", "第二天早上，山谷醒来一片灰色。", "但还剩下一滴！", "跳过", "下一页"],
"zh-Hant": ["彩色山谷曾是世上最明亮的地方……", "……直到某天夜裡，陰霾來了。", "它把顏色喝得一滴不剩。", "第二天早上，山谷醒來一片灰色。", "但還剩下一滴！", "跳過", "下一頁"],
"hi": ["रंगों की घाटी दुनिया की सबसे चमकीली जगह थी…", "…फिर एक रात धूसर बादल आ गया।", "उसने रंग की हर बूँद पी ली।", "सुबह घाटी धूसर होकर जागी।", "पर एक बूँद बच गई थी!", "छोड़ें", "आगे"],
"ms": ["Lembah Warna ialah tempat paling ceria di dunia…", "…sehingga pada suatu malam datanglah si Mendung.", "Ia meminum setiap titis warna.", "Pagi itu lembah bangun kelabu.", "Tetapi setitis masih tinggal!", "Langkau", "Seterusnya"],
}
L = {l: dict(zip(K, v)) for l, v in R.items()}
