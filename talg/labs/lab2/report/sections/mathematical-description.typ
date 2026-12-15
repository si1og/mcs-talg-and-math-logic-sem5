#import "controller.typ": binary, button-functions

= Математическое описание

#[
  #set heading(offset: 1)
  #include "controller.typ"
]

== Управляющие воздействия

=== Импульсные микрокоманды

Импульсная микрокоманда – управляющий сигнал длительностью один такт,
который запускает однократное действие исполнительного блока.
- $z_(0)$ – импульс отсутствует.
- $z_(1)$ – обнулить $m$.
- $z_(2)$ – увеличить десятки часов на 1.
- $z_(3)$ – увеличить единицы часов на 1.
- $z_(4)$ – увеличить десятки минут на 1 и установить $m = 1$.
- $z_(5)$ – увеличить единицы минут на 1 и установить $m = 1$.
- $z_(6)$ – обнулить показание секундомера.
- $z_(7)$ – включить или выключить будильник.
- $z_(8)$ – увеличить часы будильника на 1 по модулю 24.
- $z_(9)$ – увеличить минуты будильника на 1 по модулю 60.
- $z_(10)$ – выбрать следующую мелодию будильника.
- $z_(11)$ – выбрать следующую мелодию ежечасного сигнала.
- $z_(12)$ – запустить или продолжить отсчёт секундомера.
- $z_(13)$ – остановить секундомер и сохранить показание.

Соответствие команд двоичным кодам приведено в табл.~#ref(<tab:output-codes>, supplement: none).
Условия выдачи команд приведены в табл.~#ref(<tab:clock-outputs>, supplement: none).

#let output-cells = button-functions.enumerate().map(((state, row)) => (
  table.hline(stroke: 1pt),
  table.cell(rowspan: 4)[$S_#state$],
  ..((0,) + row.map(pair => pair.last())).enumerate().map(((event, command)) => (
    binary(event, 2), binary(state, 4), binary(command, 4),
  )).flatten(),
)).flatten()

#[
  #show figure.where(kind: table): set block(breakable: true)
  #figure(
    text(size: 11pt, table(
      columns: (0.65fr, 0.85fr, 1.4fr, 1.4fr),
      align: center + horizon,
      inset: (x: 5pt, y: 2pt),
      table.header(
        table.cell(rowspan: 2)[$S$], [Вход], [Код состояния], [Код команды],
        [$e_1 e_0$], [$q_3 q_2 q_1 q_0$], [$y_3 y_2 y_1 y_0$],
      ),
      ..output-cells,
      table.hline(stroke: 1pt),
      ..range(13, 16).map(state => ([–], [$times times$], binary(state, 4), binary(0, 4))).flatten(),
    )),
    kind: table,
    caption: [Двоичная таблица выходов импульсных микрокоманд],
  ) <tab:clock-outputs>
]

=== Потенциальные микрокоманды

Потенциальная микрокоманда – управляющий сигнал, который равен 1,
пока выполняется условие управления, и 0 в остальных случаях.

#let potential-codes = (0, 8, 4, 2, 1, 0, 16, 16, 32, 44, 35, 64, 64)

- $P_0$ – включить точку у крайнего правого разряда.
- $P_1$ – включить точку у второго разряда справа.
- $P_2$ – включить точку у второго разряда слева.
- $P_3$ – включить точку у крайнего левого разряда.
- $P_4$ – вывести показание секундомера.
- $P_5$ – вывести заданное время будильника.
- $P_6$ – вывести номер мелодии. В $S_(11)$ показывается номер
  мелодии будильника, в $S_(12)$ – ежечасного сигнала.

Если $P_4 = P_5 = P_6 = 0$, индикаторы показывают текущее время.
Сигналы $P_3$–$P_0$ соответствуют разрядам шины `Selected`.
Их значения и сигналы выбора показаний приведены в табл.~#ref(<tab:display-control>, supplement: none).

#figure(
  text(size: 11pt, table(
    columns: (auto, 1fr, ..(auto,) * 7),
    align: center,
    stroke: none,
    table.hline(),
    table.hline(y: 1),
    table.header(
      [Состояние], [$q_3 q_2 q_1 q_0$],
      ..range(7).rev().map(i => $P_#i$),
    ),
    ..range(13).map(i => (
      $S_#i$, binary(i, 4),
      ..range(7).rev().map(j => binary(calc.rem(calc.floor(potential-codes.at(i) / calc.pow(2, j)), 2), 1)),
    )).flatten(),
    [Резерв], [`1101`, `1110`, `1111`], ..( [`0`], ) * 7,
  )),
  kind: table,
  caption: [Двоичная таблица потенциальных микрокоманд],
) <tab:display-control>

По данным таблицы~#ref(<tab:display-control>, supplement: none) для сигналов
$P_0$–$P_6$ получены следующие выражения.
#[
#show math.equation.where(block: true): set align(left)
$
P_0 & = overline(q_3) q_2 overline(q_1) thin overline(q_0) or q_3 overline(q_2) q_1 overline(q_0),
$

$
P_1 & = overline(q_3) thin overline(q_2) q_1 q_0 or q_3 overline(q_2) q_1 overline(q_0),
$

$
P_2 & = overline(q_3) thin overline(q_2) q_1 overline(q_0) or q_3 overline(q_2) thin overline(q_1) q_0,
$

$
P_3 & = overline(q_3) thin overline(q_2) thin overline(q_1) q_0 or q_3 overline(q_2) thin overline(q_1) q_0 = (overline(q_3) or q_3) overline(q_2) thin overline(q_1) q_0 = overline(q_2) thin overline(q_1) q_0,
$

$
P_4 & = overline(q_3) q_2 q_1 overline(q_0) or overline(q_3) q_2 q_1 q_0 = overline(q_3) q_2 q_1 (overline(q_0) or q_0) = overline(q_3) q_2 q_1,
$

$
P_5 & = q_3 overline(q_2) thin overline(q_1) thin overline(q_0) or q_3 overline(q_2) thin overline(q_1) q_0 or q_3 overline(q_2) q_1 overline(q_0)
    = q_3 overline(q_2) [
          (overline(q_1) thin overline(q_0) or overline(q_1) q_0)
          or (overline(q_1) thin overline(q_0) or q_1 overline(q_0))
        ] = \
    & = q_3 overline(q_2) [
          overline(q_1) overbrace((overline(q_0) or q_0), 1)
          or overbrace((overline(q_1) or q_1), 1) overline(q_0)
        ]
    = q_3 overline(q_2) [overline(q_1) or overline(q_0)]
    = q_3 overline(q_2) thin overline(q_1) or q_3 overline(q_2) thin overline(q_0),
$

$
P_6 & = q_3 overline(q_2) q_1 q_0 or q_3 q_2 overline(q_1) thin overline(q_0).
$
]

Уровни `Stopped`, `Running`, `AlarmOn` и `Playing` хранятся
в отдельных триггерах. Они разрешают или запрещают отсчёт,
срабатывание будильника и воспроизведение звука.

#[
  #set heading(offset: 1)
  #include "karnaugh.typ"
]
