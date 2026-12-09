#import "../figures/clock-structure.typ": clock-structure

= Математическое описание

#[
  #set heading(offset: 1)
  #include "controller.typ"
]

#pagebreak(weak: true)
== Структурная схема часов

На рисунке~#ref(<fig:clock-structure>, supplement: none) показаны
основные потоки данных. Общие линии #raw("Clk") и #raw("Reset") подаются
на синхронные блоки. Состояние #raw("State") управляет выбором показаний,
а отдельные биты шины #raw("Z") передают команды на исполнительные блоки.

#figure(clock-structure(), caption: [Структурная схема электронных часов]) <fig:clock-structure>

#figure(
  text(size: 12pt, table(
    columns: (42%, 58%),
    inset: 4pt,
    align: (left, left),
    table.header([Сигналы], [Назначение]),
    [Импульсные $a, b, c$], [События от кнопок на входе управляющего автомата.],
    [Импульсные $z_1$–$z_(11)$, $z_(14)$, $z_(15)$],
    [Корректировка, управление секундомером, будильником и выбор мелодий.],
    [Импульсные #raw("Second"), #raw("NewMinute"), #raw("NewHour")],
    [Шаг отсчёта, проверка будильника при смене минуты и запуск ежечасного сигнала.],
    [Потенциальные #raw("Stopped"), #raw("Running"), #raw("AlarmOn")],
    [Признаки останова часов, работы секундомера и включения будильника.],
    [Потенциальные #raw("Selected"), #raw("Playing")],
    [Выделение редактируемых цифр и разрешение звукового сигнала.],
  )),
  kind: table,
  caption: [Импульсные и потенциальные сигналы],
)

#pagebreak(weak: true)
#[
  #set heading(offset: 1)
  #include "karnaugh.typ"
]
