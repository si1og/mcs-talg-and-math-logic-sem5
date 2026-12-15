#import "@local/poly-report:0.1.2": small
#import "../figures/clock-automaton.typ": clock-automaton

= Управляющий автомат

== Конечный автомат Мили

Конечный автомат Мили задаётся набором
$ A = (S, Sigma, Y, s_0, delta, lambda). $

- $S$ – конечное множество состояний.
- $Sigma$ – конечный входной алфавит.
- $Y$ – конечный выходной алфавит.
- $s_0 in S$ – начальное состояние.
- $delta colon S times Sigma arrow.r S$ – функция переходов.
- $lambda colon S times Sigma arrow.r Y$ – функция выходов.

Текущее состояние и входной символ определяют выход автомата
и его следующее состояние.

== Модель часов

Множество состояний имеет вид
$
S = {S_0, S_1, S_2, S_3, S_4, S_5, S_6, S_7, S_8, S_9, S_10, S_11, S_12}.
$
После сброса автомат находится в состоянии $s_0 = S_0$ и показывает текущее время. Входной алфавит автомата задан множеством
$
Sigma = {emptyset, a, b, c} times {0, 1}.
$

Во входном символе $(e, m) in Sigma$ первая компонента $e$ указывает
нажатую кнопку ($a$, $b$ или $c$) либо отсутствие нажатия ($emptyset$).
$m$ показывает, менялись ли минуты при корректировке. По входу $(e, m)$ в состоянии $s$ автомат
формирует выход $lambda(s, (e, m))$ и переходит в состояние
$delta(s, (e, m))$.

Выходной алфавит $Y = {z_0, z_1, z_2, z_3, z_4, z_5, z_6, z_7, z_8, z_9, z_10, z_11, z_12, z_13}$
содержит микрокоманды. Символ $z_0$ означает отсутствие команды.

Граф переходов автомата приведён на
рис.~#ref(<fig:clock-automaton>, supplement: none).

#page("a3", flipped: true, margin: 15mm, numbering: "1")[
  #align(horizon)[
    #figure(
      clock-automaton(),
      kind: image,
      caption: [Конечный автомат управления],
    ) <fig:clock-automaton>
  ]
]

== Состояния и действия кнопок

В таблице~#ref(<tab:clock-states>, supplement: none) представлены
состояния управляющего автомата, их назначение и действия при нажатии
кнопок $a$, $b$ и $c$.
Тире означает отсутствие действия.

#figure(
  text(size: 11pt, table(
    columns: (auto, 1.15fr, 1.1fr, 1fr, 1.15fr),
    align: (center, left, left, left, left),
    inset: (x: 5pt, y: 4pt),
    table.header([Состояние], [Назначение], [$a$], [$b$], [$c$]),
    [$S_0$], [Отображение текущего времени], [Открыть экран секундомера], [–],
    [Начать корректировку с десятков часов],
    [$S_1$], [Корректировка десятков часов], [–], [Увеличить цифру на 1],
    [Выбрать единицы часов],
    [$S_2$], [Корректировка единиц часов], [–], [Увеличить цифру на 1],
    [Выбрать десятки минут],
    [$S_3$], [Корректировка десятков минут], [–], [Увеличить цифру на 1],
    [Выбрать единицы минут],
    [$S_4$], [Корректировка единиц минут], [–], [Увеличить цифру на 1],
    [Завершить корректировку времени],
    [$S_5$], [Часы остановлены], [–], [Возобновить отсчёт времени],
    [Снова начать корректировку с десятков часов],
    [$S_6$], [Секундомер остановлен], [Показать время будильника],
    [Запустить или продолжить отсчёт], [Сбросить показание до `00:00`],
    [$S_7$], [Секундомер ведёт отсчёт], [Остановить отсчёт и вернуться к часам],
    [Остановить отсчёт, сохранив показание], [–],
    [$S_8$], [Время и состояние будильника],
    [Открыть выбор ежечасной мелодии], [Включить или выключить будильник],
    [Начать настройку часов будильника],
    [$S_9$], [Установка часов будильника], [–], [Увеличить часы на 1],
    [Перейти к настройке минут будильника],
    [$S_(10)$], [Установка минут будильника], [–], [Увеличить минуты на 1],
    [Открыть выбор мелодии будильника],
    [$S_(11)$], [Выбор мелодии будильника], [–], [Установить следующую мелодию],
    [Показать время будильника],
    [$S_(12)$], [Выбор мелодии ежечасного сигнала], [Вернуться к текущему времени],
    [Установить следующую мелодию], [–],
  )),
  kind: table,
  caption: [Состояния управляющего автомата и действия кнопок],
) <tab:clock-states>

- В состояниях $S_1$–$S_4$ цифра после допустимого максимума возвращается
  к нулю без переноса. Часы и минуты остаются в пределах 00–23 и 00–59.
- Из $S_4$ кнопка $c$ переводит автомат в $S_0$ при $m = 0$ и в $S_5$
  при $m = 1$. В $S_5$ часы остановлены. Кнопка $b$ возобновляет ход.
- При остановке секундомера накопленное время сохраняется до сброса.

== Кодирование состояний и входных сигналов

#let binary(value, width) = {
  let bits = str(value, base: 2)
  raw("0" * (width - bits.len()) + bits)
}
#let code(state) = binary(state, 4)

Для 13 состояний нужны четыре бита.
Код $q_3 q_2 q_1 q_0$ соответствует номеру состояния
(табл.~#ref(<tab:state-codes>, supplement: none)). Из резервного кода
автомат переходит в $S_0$ с выходом $z_0$.

#figure(
  small(table(
    columns: (1fr, 1fr),
    align: center,
    stroke: none,
    table.hline(),
    table.hline(y: 1),
    table.header([Состояние], [Двоичный код]),
    ..range(13).map(i => ($S_#i$, code(i))).flatten(),
    [Резервные коды], [`1101`, `1110`, `1111`],
  )),
  kind: table,
  caption: [Кодирование состояний],
) <tab:state-codes>

В таблице~#ref(<tab:input-codes>, supplement: none) приведён
двухбитный код $e_1 e_0$ для нажатия каждой кнопки и для случая,
когда нажатия нет. Вместе с битом $m$ он образует трёхбитный код
входного символа $(e, m)$.

#figure(
  small(table(
    columns: (auto, 1fr, auto),
    align: (center, left, center),
    stroke: none,
    table.hline(),
    table.hline(y: 1),
    table.header([Символ $e$], [Кнопочный ввод], [Двоичный код $e_1 e_0$]),
    [$emptyset$], [Нет нажатия], [`00`],
    [$a$], [Нажатие кнопки $a$], [`01`],
    [$b$], [Нажатие кнопки $b$], [`11`],
    [$c$], [Нажатие кнопки $c$], [`10`],
  )),
  kind: table,
  caption: [Кодирование нажатий кнопок],
) <tab:input-codes>

Выходному символу $z_i$ соответствует четырёхбитный код
$y_3 y_2 y_1 y_0$, равный двоичной записи индекса $i$.

#figure(
  small(table(
    columns: (1fr, 1fr),
    align: center,
    stroke: none,
    table.hline(),
    table.hline(y: 1),
    table.header([Выходной символ], [Двоичный код]),
    ..range(14).map(i => ($z_#i$, binary(i, 4))).flatten(),
    [Резервные коды], [`1110`, `1111`],
  )),
  kind: table,
  caption: [Кодирование выходных символов автомата],
) <tab:output-codes>

== Функции переходов и выходов

Функция $delta(S_i, (e, m))$ задаёт следующее состояние, а функция
$lambda(S_i, (e, m))$ – выходную микрокоманду. Их значения приведены
в табл.~#ref(<tab:clock-functions>, supplement: none), коды команд –
в табл.~#ref(<tab:output-codes>, supplement: none). Значение $m$ влияет
только на переход из $S_4$ по кнопке $c$.

// Пары (следующее состояние, выход) по возрастанию кода кнопки: a, c, b.
// Для S_4 по c два следующих состояния перечислены в порядке m = 0, 1.
#let button-events = ($a$, $c$, $b$)
#let button-functions = (
  ((6, 0), (1, 1), (0, 0)),
  ((1, 0), (2, 0), (1, 2)),
  ((2, 0), (3, 0), (2, 3)),
  ((3, 0), (4, 0), (3, 4)),
  ((4, 0), ((0, 5), 0), (4, 5)),
  ((5, 0), (1, 0), (0, 0)),
  ((8, 0), (6, 6), (7, 12)),
  ((0, 13), (7, 0), (6, 13)),
  ((12, 0), (9, 0), (8, 7)),
  ((9, 0), (10, 0), (9, 8)),
  ((10, 0), (11, 0), (10, 9)),
  ((11, 0), (8, 0), (11, 10)),
  ((0, 0), (12, 0), (12, 11)),
)

#let next-symbol(next) = if type(next) == array {
  let (without-change, with-change) = next
  [$S_#without-change$ при $m = 0$ \ $S_#with-change$ при $m = 1$]
} else {
  $S_#next$
}

#figure(
  small(table(
    columns: (auto, 1fr, 1fr, 2.8fr, 1fr, 1fr, 1fr, 1fr, 1fr),
    align: center + horizon,
    inset: (x: 4pt, y: 4pt),
    table.header(
      table.cell(rowspan: 2)[Состояние],
      table.cell(colspan: 4)[$delta$],
      table.cell(colspan: 4)[$lambda$],
      [$emptyset$], ..button-events,
      [$emptyset$], ..button-events,
    ),
    ..button-functions.enumerate().map(((state, row)) => (
      $S_#state$,
      $S_#state$, ..row.map(pair => next-symbol(pair.first())),
      $z_0$, ..row.map(pair => $z_#(pair.last())$),
    )).flatten(),
  )),
  kind: table,
  caption: [Табличное представление функций $delta$ и $lambda$],
) <tab:clock-functions>

Двоичная запись функции $delta$ приведена в
табл.~#ref(<tab:clock-transitions>, supplement: none).
В каждой строке указаны вход, код текущего состояния и код следующего
состояния. Символ $times$ допускает оба значения.

#let transition-rows(state, row) = {
  let targets = (state,) + row.map(pair => pair.first())
  targets.enumerate().map(((event, next)) => {
    let bits = binary(event, 2)
    if type(next) == array {
      next.enumerate().map(((m, target)) => (bits, $#m$, code(state), code(target)))
    } else {
      ((bits, $times$, code(state), code(next)),)
    }
  }).flatten()
}

#let transition-groups = button-functions.enumerate().map(((state, row)) => {
  transition-rows(state, row)
})
#let reserve-rows = range(13, 16).map(state => ([$times times$], [$times$], code(state), code(0)))

#let transition-cells = (transition-groups + (reserve-rows,)).enumerate().map(((index, rows)) => (
  table.hline(stroke: 1pt),
  ..rows.flatten().map(cell => table.cell(
    fill: if calc.odd(index) { luma(241) } else { none },
    cell,
  )),
)).flatten()

#[
  #show figure.where(kind: table): set block(breakable: true)
  #figure(
    small(table(
      columns: (1fr, 0.7fr, 1.6fr, 1.6fr),
      align: center + horizon,
      inset: (x: 6pt, y: 2.7pt),
      table.header(
        table.cell(colspan: 2)[Вход],
        [Текущее состояние], [Следующее состояние],
        [$e_1 e_0$], [$m$], [$q_3 q_2 q_1 q_0$], [$Q_3 Q_2 Q_1 Q_0$],
      ),
      ..transition-cells,
    )),
    kind: table,
    caption: [Двоичная таблица переходов],
  ) <tab:clock-transitions>
]
