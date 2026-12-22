# Dec 22, round 12: orders light the winter garland too (bots: the stove alone gave 4 of 10 steps in 14 days).
K = ["winter.orders"]
R = {
"en": ["Every order adds +%d lights too"], "ru": ["Каждый заказ тоже даёт +%d огоньков"], "de": ["Jede Bestellung bringt auch +%d Lichter"],
"fr": ["Chaque commande donne aussi +%d lumières"], "es": ["Cada pedido también da +%d luces"], "it": ["Anche ogni ordine dà +%d luci"],
"pt": ["Cada pedido também dá +%d luzes"], "nl": ["Elke bestelling geeft ook +%d lichtjes"], "sv": ["Varje beställning ger också +%d ljus"],
"pl": ["Każde zamówienie też daje +%d światełek"], "tr": ["Her sipariş de +%d ışık verir"], "uk": ["Кожне замовлення теж дає +%d вогників"],
"ar": ["كل طلب يمنحك أيضًا +%d أضواء"], "id": ["Setiap pesanan juga memberi +%d cahaya"], "th": ["ทุกออเดอร์ได้ไฟเพิ่มอีก +%d"],
"vi": ["Mỗi đơn hàng cũng tặng +%d ánh đèn"], "ja": ["注文1件ごとにライト+%d"], "ko": ["주문마다 불빛 +%d개"],
"zh-Hans": ["每完成一个订单也能获得 +%d 灯火"], "zh-Hant": ["每完成一筆訂單也能獲得 +%d 燈火"], "hi": ["हर ऑर्डर पर भी +%d रोशनी"],
"ms": ["Setiap pesanan juga memberi +%d cahaya"],
}
L = {l: dict(zip(K, v)) for l, v in R.items()}
