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

  let group((left, bottom), (right, top), title, caption-at-top: true) = {
    rect((left, bottom), (right, top), stroke: (
      paint: luma(95), thickness: 0.55pt, dash: "dashed",
    ))
    let caption = box(fill: white, inset: (x: 1.5mm), strong(title))
    content(((left + right) / 2, if caption-at-top { top } else { bottom }), caption)
  }

  let indicator(x, bottom) = {
    rect((x - 7, bottom), (x + 7, bottom + 15), stroke: outline, fill: white)
    let segment = line.with(stroke: 0.68pt + ink)
    for y in (bottom + 2.7, bottom + 7.5, bottom + 12.3) {
      segment((x - 3.7, y), (x + 3.1, y))
    }
    for side in (-4.2, 3.6) {
      segment((x + side, bottom + 3.2), (x + side, bottom + 7))
      segment((x + side, bottom + 8), (x + side, bottom + 11.8))
    }
    circle((x + 5.3, bottom + 2), radius: 0.65, stroke: outline, fill: white)
  }

  align(center, cetz.canvas(length: 1mm, {
    // Управление: код кнопки, следующее состояние, память и микрокоманды.
    group((72, 0), (157, 54), [Управляющий автомат], caption-at-top: false)
    unit((1, 7), (28, 24), [Кнопки \ и клавиатура])
    unit((35, 7), (65, 24), [Формирование \ кода нажатия])
    unit((76, 7), (115, 25), [Логика переходов \ и выходов ($delta$, $lambda$)])
    unit((130, 7), (153, 25), [Регистр \ состояния])
    unit((77, 38), (100, 51), [Дешифратор \ команд])
    unit((115, 38), (153, 51), [Триггеры $m$ и останова])

    arrow((28, 16), (35, 16))
    arrow((65, 16), (76, 16))
    arrow((115, 16), (130, 16))
    note((70.5, 12), [$e$])
    note((122.5, 12), [$Q$])
    wire((141, 25), (141, 31), (155, 31))
    terminal((155, 31))
    note((151, 28), [$q$])
    arrow((141, 31), (105, 31), (105, 25))
    arrow((141, 31), (141, 38))
    branch((141, 31))
    arrow((118, 38), (118, 34), (97, 34), (97, 25))
    note((111, 36.5), [$m$])
    arrow((88, 25), (88, 38))
    note((85, 30), [$y$])
    arrow((100, 45), (115, 45))
    note((107, 41), [$z_1,z_4,z_5$])
    wire((130, 51), (130, 57))
    terminal((130, 57))
    note((133, 57), [Останов], anchor: "west")

    // Тактирование и распределение секундных импульсов и команд.
    unit((1, 35), (26, 52), [Тактовый \ генератор])
    unit((35, 35), (65, 52), [Делитель на 128 \ и ручной шаг])
    arrow((26, 44), (35, 44))
    arrow((50, 29), (50, 35))
    note((50, 27), [Авто, ручной шаг])
    wire((44, 52), (44, 58))
    wire((13, 58), (74, 58), (74, 62.8))
    arrow((13, 58), (13, 76))
    arrow((74, 65.2), (74, 86), (76, 86))
    branch((44, 58))
    note((57, 55), [Секундный импульс])

    wire((89, 51), (89, 64), (55, 64))
    wire((89, 64), (151, 64))
    branch((89, 64))
    arrow((55, 64), (55, 90))
    arrow((55, 87.5), (36, 87.5), (36, 90))
    branch((55, 87.5))
    arrow((103, 64), (103, 76), (96, 76), (96, 79))
    branch((103, 64))
    arrow((151, 64), (151, 75), (142, 75), (142, 79))
    note((63, 67), [$z_2$–$z_5$])
    note((104, 61), [$z_6,z_(12),z_(13)$])
    note((143, 61), [$z_7$–$z_(11)$])

    // Три независимых узла отсчёта и хранения.
    group((3, 70), (67, 111), [Текущее время], caption-at-top: false)
    group((72, 70), (105, 111), [Секундомер], caption-at-top: false)
    group((113, 70), (155, 111), [Будильник], caption-at-top: false)
    unit((6, 76), (40, 85), [Разрешение счёта])
    arrow((20, 66), (20, 73), (33, 73), (33, 76))
    terminal((20, 66))
    note((23, 66), [Останов], anchor: "west")

    unit((6, 90), (22, 103), [Секунды \ $k = 60$])
    unit((28, 90), (44, 103), [Минуты \ $k = 60$])
    unit((50, 90), (64, 103), [Часы \ $k = 24$])
    arrow((13, 85), (13, 90))
    arrow((22, 96.5), (28, 96.5))
    arrow((44, 96.5), (50, 96.5))

    unit((76, 79), (101, 90), [Секунды, $k = 60$])
    unit((76, 96), (101, 107), [Минуты, $k = 60$])
    arrow((88, 90), (88, 96))

    unit((119, 79), (150, 91), [Время, включение \ и выбор мелодий])
    unit((119, 96), (150, 107), [Сравнение времени])
    arrow((137, 91), (137, 96))

    // Короткие разрывы показывают пересечения без соединения.
    arrow((38, 111), (38, 134))
    note((38, 122), [Текущее время], anchor: "west")
    arrow((56, 111), (56, 116), (111, 116), (111, 102), (119, 102))
    note((84, 119.5), [Время и начало минуты], anchor: "east")
    wire((86, 111), (86, 114.7))
    arrow((86, 117.3), (86, 134))
    note((84, 124), [Отсчёт], anchor: "east")
    arrow((120, 111), (120, 127), (100, 127), (100, 134))
    note((110, 124.5), [Установки])
    wire((14, 111), (14, 120))
    terminal((14, 120))
    note((15, 118), [Начало часа], anchor: "west")
    arrow((151, 127), (151, 134))
    terminal((151, 127))
    note((155, 124.5), [Начало часа], anchor: "east")
    arrow((134, 111), (134, 134))
    note((135.5, 117), [Запуск \ и мелодии], anchor: "west")

    // Выходные устройства.
    group((3, 156), (155, 184), [Выходные устройства])
    unit((4, 134), (105, 147), [Выбор показаний и выделение разрядов])
    arrow((14, 128), (14, 134))
    terminal((14, 128))
    note((17, 129), [$q$], anchor: "west")

    unit((116, 134), (153, 147), [Воспроизведение \ мелодий])
    unit((121, 159), (148, 174), [Звуковой выход])
    arrow((134, 147), (134, 159))
    note((132.5, 153), [Частота и разрешение], anchor: "east")

    wire((54, 147), (54, 154))
    wire((18, 154), (90, 154))
    branch((54, 154))
    note((55, 150.5), [Цифры и точки], anchor: "west")
    for x in (18, 42, 66, 90) {
      arrow((x, 154), (x, 159))
      indicator(x, 159)
    }
    for x in (42, 66) {
      branch((x, 154))
    }
    note((54, 178), [Четыре индикатора])
  }))
}

#set page(width: 168mm, height: auto, margin: 5mm)
#clock-structure()
