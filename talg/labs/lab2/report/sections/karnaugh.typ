#let gray = ("00", "01", "11", "10")

#let kmap(title, values, marked: ()) = block(breakable: false)[
  #set text(size: 11pt)
  #set par(justify: false, first-line-indent: 0pt)
  #show table: set block(spacing: 0pt)
  #align(center, strong(title))
  #v(3pt)
  #table(
    columns: (auto, 1fr, 1fr, 1fr, 1fr),
    align: center + horizon,
    stroke: 0.5pt,
    inset: (x: 3pt, y: 2.5pt),
    table.header(
      [$q_3 q_2$ / $q_1 q_0$],
      ..gray.map(code => strong(code)),
    ),
    ..gray.enumerate().map(((row, code)) => (
      strong(code),
      ..range(4).map(col => {
        let index = 4 * row + col
        table.cell(
          fill: if index in marked { luma(225) } else { none },
          values.at(index),
        )
      }),
    )).flatten(),
  )
]

= Минимизация логики управляющего автомата

Код текущего состояния состоит из четырёх разрядов $q_3 q_2 q_1 q_0$.
Каждая булева функция $D_i$ задаёт один разряд кода следующего
состояния по текущему состоянию, событию $e$ и признаку $m$.

Событие $e$ кодируется двумя битами $e_1 e_0$. Код $00$ означает
отсутствие нажатия, $01$ соответствует $a$, $11$ – $b$, $10$ – $c$.
Все четыре кода определены. Коды состояния $1101$, $1110$ и $1111$
соответствуют переходу в $S_0$ без микрокоманды.

== Карты Карно функции переходов

Значения $D_3 D_2 D_1 D_0$ из двоичной таблицы переходов
располагаются в клетках карт Карно. Строки и столбцы упорядочены
по коду Грея. Для карты отдельной функции $D_i$ берётся
соответствующий разряд каждой клетки.

#grid(
  columns: (1fr, 1fr),
  gutter: 10pt,
  kmap([Нет события, $e_1 e_0 = 00$], (
    "0000", "0001", "0011", "0010",
    "0100", "0101", "0111", "0110",
    "1100", "0000", "0000", "0000",
    "1000", "1001", "1011", "1010",
  )),
  kmap([Кнопка $a$, $e_1 e_0 = 01$], (
    "0110", "0001", "0011", "0010",
    "0100", "0101", "0000", "1000",
    "0000", "0000", "0000", "0000",
    "1100", "1001", "1011", "1010",
  )),
  kmap([Кнопка $b$, $e_1 e_0 = 11$], (
    "0000", "0001", "0011", "0010",
    "0100", "0000", "0110", "0111",
    "1100", "0000", "0000", "0000",
    "1000", "1001", "1011", "1010",
  )),
  kmap([Кнопка $c$, $e_1 e_0 = 10$], (
    "0001", "0010", "0100", "0011",
    "0000*", "0001", "0111", "0110",
    "1100", "0000", "0000", "0000",
    "1001", "1010", "1000", "1011",
  ), marked: (0, 3, 12, 15)),
)

В первых трёх картах оба слоя по $m$ совпадают. Звёздочкой отмечена
клетка $S_4$ для кнопки $c$. При $m = 0$ она содержит $0000$, при
$m = 1$ – $0101$. Заливкой отмечена группа угловых клеток для $D_0$.

#pagebreak(weak: true)
== Построение и минимизация ДНФ

В совершенной ДНФ каждой единичной клетке соответствует конъюнкция
всех семи входов. Например, при $S_0$, коде кнопки $10$ и $m = 0$
для $D_0$ получаем слагаемое
$overline(q_3) overline(q_2) overline(q_1) overline(q_0) e_1 overline(e_0) overline(m)$.

Единицы объединяются в группы размером $2^k$. Соседними считаются
клетки, у которых меняется один бит, в том числе на краях карты
и между слоями. В слагаемом остаются постоянные разряды группы.
Для $D_0$ четыре угла карты кнопки $c$ и оба слоя по $m$ дают
$overline(q_2) overline(q_0) e_1 overline(e_0)$. Для $D_3$ состояния
с $q_3 q_2 = 10$ дают единицу при любом событии и значении $m$.

$
D_3 = & overline(q_3) q_2 q_1 overline(q_0) overline(e_1) e_0 + q_3 overline(q_1) overline(q_0) overline(e_0) \
    & + q_3 overline(q_1) overline(q_0) e_1 + q_3 overline(q_2), \
D_2 = & overline(q_2) overline(q_1) overline(q_0) overline(e_1) e_0 + q_2 overline(q_1) overline(q_0) overline(e_0) m \
    & + q_2 overline(q_1) overline(q_0) e_1 e_0 + overline(q_3) q_1 q_0 e_1 overline(e_0) \
    & + overline(q_3) q_2 overline(e_1) overline(e_0) + overline(q_3) q_2 overline(q_1) overline(e_1) \
    & + overline(q_3) q_2 q_1 e_1 + q_3 q_2 overline(q_1) overline(q_0) overline(e_0), \
D_1 = & overline(q_2) overline(q_1) q_0 e_1 overline(e_0) + overline(q_2) q_1 e_0 \
    & + overline(q_2) q_1 overline(e_1) + overline(q_2) q_1 overline(q_0) \
    & + overline(q_3) q_1 overline(e_1) overline(e_0) + overline(q_3) overline(q_2) overline(q_0) overline(e_1) e_0 \
    & + overline(q_3) q_2 q_1 e_1, \
D_0 = & overline(q_2) overline(q_0) e_1 overline(e_0) + overline(q_2) q_0 e_0 \
    & + overline(q_2) q_0 overline(e_1) + overline(q_3) overline(q_1) overline(q_0) e_1 overline(e_0) m \
    & + overline(q_3) overline(q_1) q_0 overline(e_1) + overline(q_3) q_2 q_0 overline(e_0) \
    & + overline(q_3) q_2 q_1 overline(q_0) e_1 e_0.
$

Для $D_3$, $D_2$, $D_1$ и $D_0$ получено 4, 8, 7 и 7 слагаемых
соответственно.

#pagebreak(weak: true)
== Минимизация кода выходной микрокоманды

В клетке записан четырёхбитный код микрокоманды $y_3 y_2 y_1 y_0$.
Для каждого $y_i$ группируются клетки с единицей в соответствующем разряде.
Оба слоя по $m$ совпадают, поэтому $m$ исключается из всех четырёх функций.

#grid(
  columns: (1fr, 1fr),
  gutter: 8pt,
  kmap([Нет события, $e_1 e_0 = 00$], (
    "0000", "0000", "0000", "0000",
    "0000", "0000", "0000", "0000",
    "0000", "0000", "0000", "0000",
    "0000", "0000", "0000", "0000",
  )),
  kmap([Кнопка $a$, $e_1 e_0 = 01$], (
    "0000", "0000", "0000", "0000",
    "0000", "0000", "1111", "0000",
    "0000", "0000", "0000", "0000",
    "0000", "0000", "0000", "0000",
  )),
  kmap([Кнопка $b$, $e_1 e_0 = 11$], (
    "0000", "0010", "0100", "0011",
    "0101", "0000", "1111", "1110",
    "1011", "0000", "0000", "0000",
    "0111", "1000", "1010", "1001",
  )),
  kmap([Кнопка $c$, $e_1 e_0 = 10$], (
    "0001", "0000", "0000", "0000",
    "0000", "0000", "0000", "0110",
    "0000", "0000", "0000", "0000",
    "0000", "0000", "0000", "0000",
  )),
)

В состоянии $S_7$ кнопки $a$ и $b$ дают один и тот же код `1111`.
Коды событий `01` и `11` различаются только разрядом $e_1$.
Эти клетки дают общее для всех четырёх выходов слагаемое
$overline(q_3) q_2 q_1 q_0 e_0$.

$
y_3 = & overline(q_3) q_2 q_1 e_1 e_0 + overline(q_3) q_2 q_1 q_0 e_0 \
    & + q_3 overline(q_2) q_0 e_1 e_0 + q_3 overline(q_2) q_1 e_1 e_0 \
    & + q_3 q_2 overline(q_1) overline(q_0) e_1 e_0, \
y_2 = & overline(q_3) q_1 q_0 e_1 e_0 + overline(q_3) q_2 overline(q_0) e_1 e_0 \
    & + overline(q_3) q_2 q_1 overline(q_0) e_1 + overline(q_3) q_2 q_1 q_0 e_0 \
    & + q_3 overline(q_2) overline(q_1) overline(q_0) e_1 e_0, \
y_1 = & overline(q_3) q_1 overline(q_0) e_1 e_0 + overline(q_3) overline(q_2) overline(q_1) q_0 e_1 e_0 \
    & + overline(q_3) q_2 q_1 overline(q_0) e_1 + overline(q_3) q_2 q_1 q_0 e_0 \
    & + q_3 overline(q_1) overline(q_0) e_1 e_0 + q_3 overline(q_2) q_1 q_0 e_1 e_0, \
y_0 = & overline(q_2) q_1 overline(q_0) e_1 e_0 + q_2 overline(q_1) overline(q_0) e_1 e_0 \
    & + overline(q_3) overline(q_2) overline(q_1) overline(q_0) e_1 overline(e_0) + overline(q_3) q_2 q_1 q_0 e_0 \
    & + q_3 overline(q_1) overline(q_0) e_1 e_0.
$

Для $y_3$, $y_2$, $y_1$ и $y_0$ получено 5, 5, 6 и 5 слагаемых
соответственно.
