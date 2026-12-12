#import "@preview/fletcher:0.6.0": cetz

#let clock-structure() = {
  set text(font: "New Computer Modern", size: 9pt)
  show math.equation: set text(font: "New Computer Modern Math")
  set par(justify: false, first-line-indent: 0pt, leading: 0.26em)

  import cetz.draw: circle, content, line, rect
  let ink = luma(25)
  let outline = 0.55pt + ink
  let wire = line.with(stroke: 0.55pt + ink)
  let arrow = wire.with(mark: (end: ">", scale: 0.62))
  let branch(at) = circle(at, radius: 0.59, stroke: none, fill: ink)
  let terminal(at) = circle(at, radius: 0.62, stroke: outline, fill: white)

  let note(at, body, anchor: "center") = content(
    at, text(8pt, body), anchor: anchor,
  )

  let unit((left, bottom), (right, top), title) = {
    rect((left, bottom), (right, top), stroke: outline, fill: luma(248))
    content(((left + right) / 2, (bottom + top) / 2), align(center, title))
  }

  let group((left, bottom), (right, top), title) = {
    rect((left, bottom), (right, top), stroke: (
      paint: luma(95), thickness: 0.55pt, dash: "dashed",
    ))
    let caption = box(fill: white, inset: (x: 1.5mm), strong(title))
    content(((left + right) / 2, top), caption)
  }

  let indicator(x) = {
    rect((x - 7, 6), (x + 7, 21), stroke: outline, fill: white)
    let segment = line.with(stroke: 0.68pt + ink)
    for y in (8.7, 13.5, 18.3) {
      segment((x - 3.7, y), (x + 3.1, y))
    }
    for side in (-4.2, 3.6) {
      segment((x + side, 9.2), (x + side, 13))
      segment((x + side, 14), (x + side, 17.8))
    }
    circle((x + 5.3, 8), radius: 0.65, stroke: outline, fill: white)
  }

  align(center, cetz.canvas(length: 1mm, {
    // Управление: событие, следующее состояние, память и микрокоманды.
    group((72, 126), (157, 180), [Управляющий автомат])
    unit((1, 156), (28, 173), [Кнопки \ и клавиатура])
    unit((35, 156), (65, 173), [Формирование \ событий])
    unit((76, 155), (115, 173), [Кодирование события \ Функции $delta$ и $lambda$])
    unit((130, 155), (153, 173), [Регистр \ состояния])
    unit((77, 129), (100, 142), [Дешифратор \ команд])
    unit((115, 129), (153, 142), [Признаки $m$ и останова])

    arrow((28, 164), (35, 164))
    arrow((65, 164), (76, 164))
    arrow((115, 164), (130, 164))
    note((68.5, 168), [$a,b,c$])
    note((122.5, 168), [$Q$])
    wire((141, 155), (141, 149), (155, 149))
    terminal((155, 149))
    note((151, 152), [$q$])
    arrow((141, 149), (105, 149), (105, 155))
    arrow((141, 149), (141, 142))
    branch((141, 149))
    arrow((118, 142), (118, 146), (97, 146), (97, 155))
    note((111, 143.5), [$m$])
    arrow((88, 155), (88, 142))
    note((85, 150), [$y$])
    arrow((100, 135), (115, 135))
    note((107, 139), [$z_1,z_4,z_5$])
    wire((130, 129), (130, 123))
    terminal((130, 123))
    note((133, 123), [Останов], anchor: "west")

    // Тактирование и распределение секундных импульсов и команд.
    unit((1, 128), (26, 145), [Тактовый \ генератор])
    unit((35, 128), (65, 145), [Делитель на 128 \ и ручной шаг])
    arrow((26, 136), (35, 136))
    arrow((50, 151), (50, 145))
    note((50, 153), [Авто, ручной шаг])
    wire((44, 128), (44, 122))
    wire((13, 122), (74, 122), (74, 117.2))
    arrow((13, 122), (13, 104))
    arrow((74, 114.8), (74, 94), (76, 94))
    branch((44, 122))
    note((57, 125), [Секундный импульс])

    wire((89, 129), (89, 116), (55, 116))
    wire((89, 116), (151, 116))
    branch((89, 116))
    arrow((55, 116), (55, 90))
    arrow((55, 92.5), (36, 92.5), (36, 90))
    branch((55, 92.5))
    arrow((103, 116), (103, 104), (96, 104), (96, 101))
    branch((103, 116))
    arrow((151, 116), (151, 105), (142, 105), (142, 101))
    note((63, 113), [$z_2$–$z_5$])
    note((104, 119), [$z_6,z_(14),z_(15)$])
    note((143, 119), [$z_7$–$z_(11)$])

    // Три независимых узла отсчёта и хранения.
    group((3, 69), (67, 110), [Текущее время])
    group((72, 69), (105, 110), [Секундомер])
    group((113, 69), (155, 110), [Будильник])
    unit((6, 95), (40, 104), [Разрешение счёта])
    arrow((20, 114), (20, 107), (33, 107), (33, 104))
    terminal((20, 114))
    note((23, 114), [Останов], anchor: "west")

    unit((6, 77), (22, 90), [Секунды \ $k = 60$])
    unit((28, 77), (44, 90), [Минуты \ $k = 60$])
    unit((50, 77), (64, 90), [Часы \ $k = 24$])
    arrow((13, 95), (13, 90))
    arrow((22, 83.5), (28, 83.5))
    arrow((44, 83.5), (50, 83.5))

    unit((76, 90), (101, 101), [Секунды, $k = 60$])
    unit((76, 73), (101, 84), [Минуты, $k = 60$])
    arrow((88, 90), (88, 84))

    unit((119, 89), (150, 101), [Время, включение \ и выбор мелодий])
    unit((119, 73), (150, 84), [Сравнение времени])
    arrow((137, 89), (137, 84))

    // Короткие разрывы показывают пересечения без соединения.
    arrow((38, 69), (38, 46))
    note((38, 58), [Текущее время], anchor: "west")
    arrow((56, 69), (56, 64), (111, 64), (111, 78), (119, 78))
    note((84, 60.5), [Время и начало минуты], anchor: "east")
    wire((86, 69), (86, 65.3))
    arrow((86, 62.7), (86, 46))
    note((84, 56), [Отсчёт], anchor: "east")
    arrow((120, 69), (120, 53), (100, 53), (100, 46))
    note((110, 55.5), [Установки])
    wire((14, 69), (14, 60))
    terminal((14, 60))
    note((15, 62), [Начало часа], anchor: "west")
    arrow((151, 53), (151, 46))
    terminal((151, 53))
    note((155, 55.5), [Начало часа], anchor: "east")
    arrow((134, 69), (134, 46))
    note((135.5, 63), [Запуск \ и мелодии], anchor: "west")

    // Выходные устройства.
    unit((4, 33), (105, 46), [Выбор показаний и выделение разрядов])
    arrow((14, 52), (14, 46))
    terminal((14, 52))
    note((17, 51), [$q$], anchor: "west")

    unit((116, 33), (153, 46), [Воспроизведение \ мелодий])
    unit((121, 6), (148, 21), [Зуммер])
    arrow((134, 33), (134, 21))
    note((132.5, 27), [Частота и разрешение], anchor: "east")

    wire((54, 33), (54, 26))
    wire((18, 26), (90, 26))
    branch((54, 26))
    note((55, 29.5), [Цифры и точки], anchor: "west")
    for x in (18, 42, 66, 90) {
      arrow((x, 26), (x, 21))
      indicator(x)
    }
    for x in (42, 66) {
      branch((x, 26))
    }
    note((54, 2), [Четыре индикатора])
  }))
}

#set page(width: 168mm, height: auto, margin: 5mm)
#clock-structure()
