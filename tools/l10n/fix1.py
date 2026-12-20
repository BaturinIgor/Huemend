# Round-1 review: plain words for the makers, new settings rows, string fixes.
K = ["tut.tapGenerator","hint.select","gen.name","settings.haptics","settings.restore","settings.privacy"]
R = {
"en": ["Tap the paint fountain to get your first item.","Tap a maker to get items. Drag two alike together!","Maker","Vibration","Restore","Privacy"],
"ru": ["Нажми на фонтан красок, чтобы получить первый предмет.","Нажимай на мастерские, чтобы получать предметы. Соединяй два одинаковых!","Мастерская","Вибрация","Восстановить","Конфиденциальность"],
"de": ["Tippe auf den Farbbrunnen für dein erstes Teil.","Tippe auf eine Werkstatt für neue Teile. Zieh zwei gleiche zusammen!","Werkstatt","Vibration","Wiederherstellen","Datenschutz"],
"fr": ["Touche la fontaine de peinture pour ton premier objet.","Touche un atelier pour obtenir des objets. Glisse deux pareils ensemble !","Atelier","Vibration","Restaurer","Confidentialité"],
"es": ["Toca la fuente de pintura para tu primer objeto.","Toca un taller para conseguir objetos. ¡Junta dos iguales!","Taller","Vibración","Restaurar","Privacidad"],
"it": ["Tocca la fontana di colore per il tuo primo oggetto.","Tocca un laboratorio per ottenere oggetti. Unisci due uguali!","Laboratorio","Vibrazione","Ripristina","Privacy"],
"pt": ["Toque na fonte de tinta para ganhar seu primeiro item.","Toque numa oficina para ganhar itens. Junte dois iguais!","Oficina","Vibração","Restaurar","Privacidade"],
"nl": ["Tik op de verffontein voor je eerste voorwerp.","Tik op een werkplaats voor voorwerpen. Sleep twee dezelfde samen!","Werkplaats","Trillen","Herstellen","Privacy"],
"sv": ["Tryck på färgfontänen för ditt första föremål.","Tryck på en verkstad för att få föremål. Dra ihop två likadana!","Verkstad","Vibration","Återställ","Integritet"],
"pl": ["Stuknij fontannę farb, by dostać pierwszy przedmiot.","Stukaj warsztaty, by dostawać przedmioty. Połącz dwa takie same!","Warsztat","Wibracje","Przywróć","Prywatność"],
"tr": ["İlk eşyan için boya çeşmesine dokun.","Eşya almak için bir atölyeye dokun. İki aynısını birleştir!","Atölye","Titreşim","Geri yükle","Gizlilik"],
"uk": ["Торкнися фонтана фарб, щоб отримати перший предмет.","Торкайся майстерень, щоб отримувати предмети. Поєднуй два однакові!","Майстерня","Вібрація","Відновити","Конфіденційність"],
"ar": ["اضغط على نافورة الألوان لتحصل على أول غرض.","اضغط على ورشة لتحصل على أغراض. اسحب غرضين متماثلين معًا!","ورشة","الاهتزاز","استعادة","الخصوصية"],
"id": ["Ketuk air mancur cat untuk barang pertamamu.","Ketuk bengkel untuk dapat barang. Seret dua yang sama!","Bengkel","Getar","Pulihkan","Privasi"],
"th": ["แตะน้ำพุสีเพื่อรับไอเท็มชิ้นแรก","แตะโรงงานเพื่อรับไอเท็ม ลากสองชิ้นที่เหมือนกันมารวมกัน!","โรงงาน","การสั่น","กู้คืน","ความเป็นส่วนตัว"],
"vi": ["Chạm vào đài phun sơn để nhận món đầu tiên.","Chạm vào xưởng để nhận đồ. Kéo hai món giống nhau lại!","Xưởng","Rung","Khôi phục","Quyền riêng tư"],
"ja": ["絵の具の噴水をタップして最初のアイテムを出そう。","工房をタップしてアイテムを出そう。同じものを重ねて合成!","工房","振動","復元","プライバシー"],
"ko": ["물감 분수를 탭해서 첫 아이템을 받아 봐.","공방을 탭해 아이템을 받아요. 같은 것 두 개를 겹치세요!","공방","진동","복원","개인정보"],
"zh-Hans": ["点颜料喷泉,得到第一个物品。","点工坊得到物品。把两个相同的拖到一起!","工坊","震动","恢复购买","隐私"],
"zh-Hant": ["點顏料噴泉,得到第一個物品。","點工坊得到物品。把兩個相同的拖到一起!","工坊","震動","恢復購買","隱私"],
"hi": ["पहली चीज़ पाने के लिए रंगों के फव्वारे पर टैप करो।","चीज़ें पाने के लिए कार्यशाला पर टैप करें। दो एक जैसी चीज़ें मिलाएँ!","कार्यशाला","कंपन","बहाल करें","गोपनीयता"],
"ms": ["Ketik air pancut cat untuk barang pertama.","Ketik bengkel untuk dapat barang. Seret dua yang sama!","Bengkel","Getaran","Pulihkan","Privasi"],
}
L = {l: dict(zip(K, v)) for l, v in R.items()}
assert all(len(v) == len(K) for v in R.values())
# individual string fixes
L["de"]["lvl"] = "Stufe %d"
L["ar"]["lvl"] = "المستوى %d"
L["nl"]["btn.store"] = "Opbergen"
