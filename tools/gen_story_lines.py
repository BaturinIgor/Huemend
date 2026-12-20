L = [
# key, ru, en
("intro.panel1","Долина Красок была самой яркой на свете…","The Valley of Hues was the brightest place in the world…"),
("intro.panel2","…пока однажды ночью не пришла Хмарь.","…until one night the Gloom came."),
("intro.panel3","Она выпила все краски до капли.","It drank every last drop of colour."),
("intro.panel4","Утром долина проснулась серой.","By morning the valley woke up grey."),
("intro.panel5","Но одна капля осталась!","But one drop was left!"),
("intro.skip","Пропустить","Skip"),
("tut.intro","Привет! Я Плюм. Давай вернём долине краски!","Hi! I'm Plum. Let's bring the colours back!"),
("tut.tapGenerator","Тапни по баночке с краской: она даст первый предмет.","Tap the paint jar to get your first item."),
("tut.tapAgain","Ещё разок! Нужна пара.","One more! We need a pair."),
("tut.mergeTwo","Перетащи один на другой. Два одинаковых = один получше!","Drag one onto the other. Two of a kind make one better!"),
("tut.deliverOrder","Бум, цвет! Мэр Уиллоу ждёт именно это. Нажми «Отдать».","Boom, colour! Mayor Willow wants exactly that. Tap Give."),
("tut.watchWave","Смотри, звёзды! За них чиним долину. Почини фонтан!","Look, stars! They fix the valley. Fix the fountain!"),
("tut.openGift","Подарок! Тапни, и посмотрим, что внутри.","A gift! Tap it and let's see what's inside."),
("tut.clearFog","Под туманом прячутся вещи. Слей рядом, и он рассеется.","Things hide under the fog. Merge next to it to clear it."),
("tut.energyHint","Каждый тап тратит энергию. Она копится сама, пока ты отдыхаешь.","Each tap uses energy. It refills on its own while you rest."),
("tut.done","Ты прирождённый художник! Дальше сам, я рядом.","You're a natural! Take it from here, I'm close by."),
("intro.ice","Во льду замёрз настоящий предмет. Слей рядом или положи на него такой же, и он твой!","A real item is frozen in the ice. Merge next to it or drop a matching one on it to free it!"),
("intro.boxes","Коробки откроются на новом уровне. Ур. 5, 8, 11: вот твои цели!","The boxes open as you level up. Levels 5, 8 and 11: those are your goals!"),
("intro.bubble","Пузырь с копией! Тапни дважды и забери за кристаллы, пока не лопнул.","A bubble with a copy! Tap twice to keep it for gems before it pops."),
("intro.combo","Сливай быстро подряд: шкала комбо даст радужный раж!","Merge fast in a row: the combo bar starts a Rainbow Rush!"),
("intro.visitors","К нам гость! Покорми его, он щедро отблагодарит.","A visitor! Feed them and they'll thank you generously."),
("intro.storage","Жалко продавать? Убери на склад, место на поле освободится.","Too nice to sell? Put it in storage to free up the board."),
("intro.pinata","Пиньята! Слей рядом с ней несколько раз, и она лопнет.","A piñata! Merge next to it a few times to pop it."),
("intro.miniGame","Набрал кисти? Сыграй в мини-игру недели за призы!","Got brushes? Play the mini-game of the week for prizes!"),
("intro.dailyTasks","Задания дня: выполни все и открой сундук.","Daily tasks: finish them all to open the chest."),
("intro.colors","Новые цвета! Тот же предмет в другом цвете ценится дороже.","New colours! The same item in a new colour is worth more."),
("intro.market","Лавка открылась: каждые 8 часов новые товары.","The market is open: new goods every 8 hours."),
("intro.race","Гонка красок! Заказы дают очки, сундуки до алмазного.","Paint Race! Orders give points, chests up to diamond."),
("intro.album","Альбом месяца! Собирай карточки из конвертов.","Album of the month! Collect cards from envelopes."),
]
CH = {
"square":[("Наш фонтан молчит третий день.","Our fountain has been silent for three days."),("В фонтане серая слеза… Хмарь плакала?","A grey tear in the fountain… did the Gloom cry?"),("Фонтан бьёт радугой! Снимаю шляпу, Плюм.","The fountain sprays rainbows! Hats off, Plum.")],
"meadow":[("Без мельницы нет муки, без муки нет пирогов!","No mill, no flour, no pies!"),("На лопастях клочок серого облака.","A wisp of grey cloud on the sails."),("Мельница крутится! Пирог всем, кто помогал!","The mill turns! Pie for everyone who helped!")],
"orchard":[("Мой змей не летает! Он серый, а серые не летают!","My kite won't fly! It's grey, and grey kites don't fly!"),("Серые яблоки… Хмарь пряталась в кроне.","Grey apples… the Gloom hid in this tree."),("Змей в небе! Выше всех! Срочно смотрите!","My kite's up! Highest ever! Look, quick!")],
"yard":[("Хмарь сломала даже флюгер. Аккуратно сломала, кстати.","The Gloom broke even my weathervane. Neatly, mind you."),("Флюгер указывает на горы. Она улетела туда.","The vane points to the mountains. That's where it went."),("Держи деревянную лису. Сделал сам, ровно.","Here's a wooden fox. Made it myself. Straight edges.")],
"cave":[("…","…"),("Рисунок облачка, изнутри. Пряталась тут от грозы.","A little cloud drawing, from inside. It hid here from a storm."),("Ха… ха-ха! Светится!","Ha… ha-ha! It glows!")],
"teagarden":[("Чаепитие без цвета? Какой ужас, дорогая!","A tea party without colour? How dreadful, darling!"),("Пустая чашка… Хмарь приходила на чай, но её не позвали.","An empty cup… the Gloom came for tea, but no one invited it."),("Я поставлю лишнюю чашку. Для гостьи.","I'll set one extra cup. For our guest.")],
"harbor":[("Тысяча медуз! Лодки не видят дороги домой.","Thousand jellyfish! The boats can't find their way home."),("Я видел, как она плакала над морем по ночам.","I saw it cry over the sea at night."),("Цветные паруса! Все дома, юнга!","Coloured sails! Everyone's home, deckhand!")],
"lighthouse":[("Если зажечь маяк, свет дойдёт до самых гор.","Light the lighthouse and the beam will reach the mountains."),("Луч ищет её… Хмарь, не бойся!","The beam is looking for it… don't be afraid, Gloom!"),("Красиво…","Beautiful…")],
}
for loc,(a,b,c) in CH.items():
    for k,(ru,en) in zip(["enter","clue","finale"],[a,b,c]): L.append((f"ch.{loc}.{k}",ru,en))
L += [
("ch.end","Продолжение следует: за горами есть ещё серые края.","To be continued: beyond the mountains lie more grey lands."),
("gloom.peek","Тссс… кажется, это Хмарь! Тапни!","Psst… that's the Gloom! Tap it!"),
("gloom.gift","Хмарь уронила подарок и спряталась.","The Gloom dropped a gift and hid."),
]
VIL = {
"willow":[("Не спеши, у меня впереди ещё сто лет.","No rush, I've got another hundred years."),("Вот это я понимаю, работа!","Now that's what I call work!")],
"mira":[("Мне бы что-нибудь… красивое.","I'd love something… pretty."),("Ах, какая прелесть!","Oh, how lovely!")],
"bun":[("Деточка, мне бы для пирога.","Dear, I need this for a pie."),("Держи пирожок, ты молодец!","Have a bun, you earned it!")],
"pip":[("Срочно-срочно-срочно!","Quick-quick-quick!"),("Есть! Ты лучший!","Yes! You're the best!")],
"toby":[("Нужно ровно это. Не криво.","I need exactly this. Not crooked."),("Ровно. Одобряю.","Straight. Approved.")],
"brick":[("…надо.","…need."),("Спасибо.","Thanks.")],
"plume":[("Дорогая, мне к чаю, будь любезна.","Darling, something for tea, if you please."),("Восхитительно! Просто восхитительно!","Delightful! Simply delightful!")],
"gus":[("Юнга! Мне это к отплытию!","Deckhand! I need this before we sail!"),("Полный вперёд! Отлично!","Full speed ahead! Splendid!")],
}
for v,((ra,ea),(rb,eb)) in VIL.items():
    L += [(f"order.{v}.ask",ra,ea),(f"order.{v}.thanks",rb,eb)]
PLUM=[("plum.merge5","Пятёрка! Бонус!","Five at once! Bonus!"),("plum.lucky","Ого, повезло! Прыгнул через ступень!","Whoa, lucky! It skipped a step!"),("plum.frenzy","Радужный раж! Сливай всё подряд!","Rainbow Rush! Merge everything!"),("plum.noEnergy","Энергия кончилась. Отдохни, я посторожу.","Out of energy. Take a break, I'll keep watch."),("plum.boardFull","Тесно! Продай или убери что-нибудь на склад.","It's crowded! Sell something or move it to storage."),("plum.chapterAlmost","Ещё чуть-чуть, и глава раскрашена!","Just a little more and the chapter is in colour!"),("plum.levelAlmost","Почти новый уровень!","Almost a new level!"),("plum.welcomeBack","С возвращением! Энергия уже готова.","You're back! Your energy is ready."),("plum.idle","Видишь пару? Она мигает!","See that pair? It's twinkling!")]
L += PLUM
def esc(s): return s.replace('\\','\\\\').replace('"','\\"')
out = ['// Сгенерировано из docs/story.md. Реплики сюжета, обучения и жителей (ru, en).','// Перевод на 20+ языков добавляется сюда же по ключам.','','public enum StoryLines {','    public static let ru: [String: String] = [']
out += [f'        "{k}": "{esc(r)}",' for k,r,e in L]
out += ['    ]','','    public static let en: [String: String] = [']
out += [f'        "{k}": "{esc(e)}",' for k,r,e in L]
out += ['    ]','','    /// Реплика по ключу на нужном языке (английский как запасной).','    public static func line(_ key: String, lang: String) -> String {','        let table = lang.hasPrefix("ru") ? ru : en','        return table[key] ?? en[key] ?? key','    }','}','']
open('Sources/HueCore/StoryLines.swift','w').write("\n".join(out))
print(len(L))
