# Dec 20: daily gift calendar.
K = ["cal.title", "cal.desc", "cal.claim", "cal.tomorrow", "cal.day"]
R = {
"en": ["Daily gifts", "A gift every day, bigger each day. Day 7 is the best! A missed day never resets it.", "Take it", "Come back tomorrow for the next gift!", "Day %d"],
"ru": ["Подарки каждый день", "Каждый день подарок, и каждый следующий больше. 7-й день самый щедрый! Пропуск дня ничего не сбрасывает.", "Забрать", "Завтра ждёт следующий подарок!", "День %d"],
"de": ["Tägliche Geschenke", "Jeden Tag ein Geschenk, jedes größer. Tag 7 ist der beste! Ein verpasster Tag setzt nichts zurück.", "Abholen", "Komm morgen für das nächste Geschenk!", "Tag %d"],
"fr": ["Cadeaux du jour", "Un cadeau chaque jour, de plus en plus gros. Le jour 7 est le meilleur ! Un jour manqué ne remet rien à zéro.", "Prendre", "Reviens demain pour le prochain cadeau !", "Jour %d"],
"es": ["Regalos diarios", "Un regalo cada día, cada vez más grande. ¡El día 7 es el mejor! Saltarte un día no reinicia nada.", "Recoger", "¡Vuelve mañana por el siguiente regalo!", "Día %d"],
"it": ["Regali del giorno", "Un regalo ogni giorno, sempre più grande. Il giorno 7 è il migliore! Saltare un giorno non azzera nulla.", "Prendi", "Torna domani per il prossimo regalo!", "Giorno %d"],
"pt": ["Presentes diários", "Um presente por dia, cada um maior. O dia 7 é o melhor! Perder um dia não zera nada.", "Pegar", "Volte amanhã para o próximo presente!", "Dia %d"],
"nl": ["Dagelijkse cadeaus", "Elke dag een cadeau, steeds groter. Dag 7 is de beste! Een gemiste dag zet niets terug.", "Pakken", "Kom morgen terug voor het volgende cadeau!", "Dag %d"],
"sv": ["Dagliga gåvor", "En gåva varje dag, större för varje dag. Dag 7 är bäst! En missad dag nollställer inget.", "Ta", "Kom tillbaka i morgon för nästa gåva!", "Dag %d"],
"pl": ["Codzienne prezenty", "Prezent każdego dnia, coraz większy. Dzień 7 jest najlepszy! Opuszczony dzień niczego nie zeruje.", "Odbierz", "Wróć jutro po kolejny prezent!", "Dzień %d"],
"tr": ["Günlük hediyeler", "Her gün bir hediye, her biri daha büyük. 7. gün en iyisi! Kaçırılan gün hiçbir şeyi sıfırlamaz.", "Al", "Sıradaki hediye için yarın gel!", "Gün %d"],
"uk": ["Подарунки щодня", "Щодня подарунок, і кожен наступний більший. 7-й день найщедріший! Пропуск дня нічого не скидає.", "Забрати", "Завтра чекає наступний подарунок!", "День %d"],
"ar": ["هدايا يومية", "هدية كل يوم، وكل هدية أكبر من سابقتها. اليوم السابع هو الأفضل! تفويت يوم لا يعيد شيئًا للبداية.", "خذها", "عد غدًا للهدية التالية!", "اليوم %d"],
"id": ["Hadiah harian", "Hadiah setiap hari, makin besar tiap hari. Hari ke-7 yang terbaik! Melewatkan hari tidak mengulang apa pun.", "Ambil", "Kembali besok untuk hadiah berikutnya!", "Hari %d"],
"th": ["ของขวัญรายวัน", "ของขวัญทุกวัน ใหญ่ขึ้นทุกวัน วันที่ 7 ดีที่สุด! พลาดวันไหนก็ไม่รีเซ็ต", "รับ", "พรุ่งนี้กลับมารับของขวัญชิ้นถัดไปนะ!", "วันที่ %d"],
"vi": ["Quà mỗi ngày", "Mỗi ngày một món quà, ngày sau lớn hơn ngày trước. Ngày 7 là tuyệt nhất! Lỡ một ngày cũng không bị đặt lại.", "Nhận", "Mai quay lại nhận quà tiếp nhé!", "Ngày %d"],
"ja": ["デイリーギフト", "毎日ギフト、日ごとに豪華に。7日目がいちばん！1日休んでもリセットされません。", "受け取る", "次のギフトはまた明日！", "%d日目"],
"ko": ["매일 선물", "매일 선물, 날마다 더 커져요. 7일째가 최고! 하루 빠져도 초기화되지 않아요.", "받기", "내일 다음 선물을 받으러 오세요!", "%d일째"],
"zh-Hans": ["每日礼物", "每天一份礼物，一天比一天大。第7天最丰厚！漏掉一天也不会重置。", "领取", "明天再来领下一份礼物！", "第%d天"],
"zh-Hant": ["每日禮物", "每天一份禮物，一天比一天大。第7天最豐厚！漏掉一天也不會重置。", "領取", "明天再來領下一份禮物！", "第%d天"],
"hi": ["रोज़ के उपहार", "हर दिन एक उपहार, हर दिन बड़ा। 7वां दिन सबसे बढ़िया! एक दिन छूटने पर कुछ रीसेट नहीं होता।", "लें", "अगले उपहार के लिए कल आएं!", "दिन %d"],
"ms": ["Hadiah harian", "Hadiah setiap hari, makin besar setiap hari. Hari ke-7 paling hebat! Terlepas sehari tidak menetapkan semula apa-apa.", "Ambil", "Datang esok untuk hadiah seterusnya!", "Hari %d"],
}
L = {l: dict(zip(K, v)) for l, v in R.items()}
