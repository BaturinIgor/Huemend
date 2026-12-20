# Dec 20: gift ladder, 1+1, growing reward (market analysis).
K = ["ladder.title", "ladder.desc", "ladder.step", "ladder.open", "ladder.free", "oneplus.title", "oneplus.free", "oneplus.tomorrow", "shop.chain"]
R = {
"en": ["Gift path", "Take the steps in order: free gifts wait after every paid step!", "Step %d of %d", "Open", "Take", "1+1 pack", "Take free", "Free copy tomorrow", "Next purchase +%d%% gems"],
"ru": ["Тропинка подарков", "Шагай по порядку: после каждого платного шага ждут бесплатные подарки!", "Шаг %d из %d", "Открыть", "Забрать", "Набор 1+1", "Забрать даром", "Копия бесплатно завтра", "Следующая покупка +%d%% кристаллов"],
"de": ["Geschenkpfad", "Gehe Schritt für Schritt: Nach jedem bezahlten Schritt warten Gratisgeschenke!", "Schritt %d von %d", "Öffnen", "Nehmen", "1+1-Paket", "Gratis nehmen", "Kopie morgen gratis", "Nächster Kauf +%d%% Edelsteine"],
"fr": ["Chemin des cadeaux", "Avance dans l'ordre : des cadeaux gratuits t'attendent après chaque étape payante !", "Étape %d sur %d", "Ouvrir", "Prendre", "Pack 1+1", "Prendre gratuit", "Copie gratuite demain", "Prochain achat +%d%% de gemmes"],
"es": ["Senda de regalos", "Avanza en orden: ¡tras cada paso de pago esperan regalos gratis!", "Paso %d de %d", "Abrir", "Tomar", "Pack 1+1", "Tomar gratis", "Copia gratis mañana", "Próxima compra +%d%% de gemas"],
"it": ["Sentiero dei regali", "Procedi in ordine: dopo ogni passo a pagamento ti aspettano regali gratis!", "Passo %d di %d", "Apri", "Prendi", "Pacchetto 1+1", "Prendi gratis", "Copia gratis domani", "Prossimo acquisto +%d%% gemme"],
"pt": ["Trilha de presentes", "Siga em ordem: depois de cada passo pago há presentes grátis!", "Passo %d de %d", "Abrir", "Pegar", "Pacote 1+1", "Pegar grátis", "Cópia grátis amanhã", "Próxima compra +%d%% de gemas"],
"nl": ["Cadeaupad", "Ga op volgorde: na elke betaalde stap wachten gratis cadeaus!", "Stap %d van %d", "Openen", "Pakken", "1+1-pakket", "Gratis pakken", "Kopie morgen gratis", "Volgende aankoop +%d%% edelstenen"],
"sv": ["Gåvostig", "Ta stegen i ordning: efter varje betalt steg väntar gratis gåvor!", "Steg %d av %d", "Öppna", "Ta", "1+1-paket", "Ta gratis", "Kopia gratis i morgon", "Nästa köp +%d%% ädelstenar"],
"pl": ["Ścieżka prezentów", "Idź po kolei: po każdym płatnym kroku czekają darmowe prezenty!", "Krok %d z %d", "Otwórz", "Odbierz", "Pakiet 1+1", "Odbierz za darmo", "Kopia gratis jutro", "Następny zakup +%d%% klejnotów"],
"tr": ["Hediye yolu", "Sırayla ilerle: her ücretli adımdan sonra bedava hediyeler var!", "Adım %d / %d", "Aç", "Al", "1+1 paketi", "Bedava al", "Kopyası yarın bedava", "Sonraki alım +%%%d mücevher"],
"uk": ["Стежка подарунків", "Іди по черзі: після кожного платного кроку чекають безкоштовні подарунки!", "Крок %d з %d", "Відкрити", "Забрати", "Набір 1+1", "Забрати даром", "Копія безкоштовно завтра", "Наступна покупка +%d%% кристалів"],
"ar": ["درب الهدايا", "تقدّم بالترتيب: بعد كل خطوة مدفوعة هدايا مجانية!", "الخطوة %d من %d", "افتح", "خذ", "حزمة 1+1", "خذ مجانًا", "نسخة مجانية غدًا", "الشراء التالي +%d%% جواهر"],
"id": ["Jalur hadiah", "Ambil berurutan: hadiah gratis menunggu setelah tiap langkah berbayar!", "Langkah %d dari %d", "Buka", "Ambil", "Paket 1+1", "Ambil gratis", "Salinan gratis besok", "Pembelian berikut +%d%% permata"],
"th": ["เส้นทางของขวัญ", "เดินตามลำดับ: หลังทุกขั้นที่จ่ายเงินมีของขวัญฟรีรออยู่!", "ขั้น %d จาก %d", "เปิด", "รับ", "แพ็ก 1+1", "รับฟรี", "ได้ฟรีพรุ่งนี้", "ซื้อครั้งต่อไป +%d%% อัญมณี"],
"vi": ["Lối quà tặng", "Đi theo thứ tự: sau mỗi bước trả phí là quà miễn phí!", "Bước %d/%d", "Mở", "Nhận", "Gói 1+1", "Nhận miễn phí", "Bản sao miễn phí ngày mai", "Lần mua tới +%d%% ngọc"],
"ja": ["ギフトの小道", "順番に進もう：有料ステップの後には無料ギフト！", "ステップ %d/%d", "開く", "受け取る", "1+1パック", "無料で受け取る", "明日もう1つ無料", "次の購入で宝石+%d%%"],
"ko": ["선물 길", "순서대로 진행해요: 유료 단계 뒤엔 무료 선물이 있어요!", "%d/%d 단계", "열기", "받기", "1+1 팩", "무료로 받기", "내일 하나 더 무료", "다음 구매 보석 +%d%%"],
"zh-Hans": ["礼物小径", "按顺序前进：每个付费步骤后都有免费礼物！", "第%d步，共%d步", "打开", "领取", "1+1礼包", "免费领取", "明天再送一份", "下次购买宝石+%d%%"],
"zh-Hant": ["禮物小徑", "按順序前進：每個付費步驟後都有免費禮物！", "第%d步，共%d步", "打開", "領取", "1+1禮包", "免費領取", "明天再送一份", "下次購買寶石+%d%%"],
"hi": ["उपहार पथ", "क्रम से चलें: हर भुगतान वाले कदम के बाद मुफ़्त उपहार!", "कदम %d / %d", "खोलें", "लें", "1+1 पैक", "मुफ़्त लें", "कल मुफ़्त कॉपी", "अगली खरीद +%d%% रत्न"],
"ms": ["Laluan hadiah", "Ikut urutan: hadiah percuma menanti selepas setiap langkah berbayar!", "Langkah %d daripada %d", "Buka", "Ambil", "Pek 1+1", "Ambil percuma", "Salinan percuma esok", "Pembelian seterusnya +%d%% permata"],
}
L = {l: dict(zip(K, v)) for l, v in R.items()}
