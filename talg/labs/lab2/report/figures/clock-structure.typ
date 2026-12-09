#import "@preview/fletcher:0.6.0": cetz, edge, node

#let clock-structure() = {
  set text(size: 10pt)
  let unit(pos, id, title) = node(
    pos, align(center, title), name: label(id),
    width: 39mm, height: 11mm, fill: luma(247), stroke: 0.6pt + black,
  )
  let signal = edge.with(marks: "-|>", stroke: 0.6pt + black)
  cetz.canvas(length: 1mm, {
    unit((23, 99), "buttons", [Кнопки \ и клавиатура])
    unit((76, 99), "input", [Формирователь \ событий])
    unit((129, 99), "control", [Управляющий \ автомат])
    unit((23, 71), "tick", [Генератор \ секундных импульсов])
    unit((76, 71), "time", [Счётчик \ текущего времени])
    unit((129, 71), "alarm", [Настройка \ будильника])
    unit((23, 43), "stopwatch", [Секундомер])
    unit((76, 43), "display", [Выбор показаний])
    unit((129, 43), "sound", [Формирователь \ мелодий])
    unit((76, 18), "digits", [Четыре индикатора])
    unit((129, 18), "buzzer", [Зуммер])
    signal(<buttons>, <input>)
    signal(<input>, <control>)
    signal(<control>, (104, 86), (76, 86), <time>)
    signal(<control>, <alarm>)
    signal(<tick>, <time>)
    signal(<tick>, <stopwatch>)
    signal(<time>, <display>)
    signal(<time>, <alarm>)
    signal(<stopwatch>, <display>)
    signal(<alarm>, <sound>)
    signal(<display>, <digits>)
    signal(<sound>, <buzzer>)
  })
}
