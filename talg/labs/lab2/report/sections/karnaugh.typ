= Минимизация логики управляющего автомата

Карты Карно построены в #link("https://sublime.tools/karnaugh-map/")[Sublime Tools].

Карту Карно для $Q_i$ заполняют значениями разряда $i$ кода следующего
состояния, а для $y_i$ используют разряд $i$ кода импульсной микрокоманды.
#context if query(<tab:clock-transitions>).len() > 0 [
  Эти коды приведены в табл.~#ref(<tab:clock-transitions>, supplement: none)
  и #ref(<tab:clock-outputs>, supplement: none) соответственно.
]

#let solver-result(name, output, formula) = block(width: 100%, breakable: false)[
  #let target = label("fig:karnaugh-" + name)
  Карта Карно для #output приведена на рис.~#ref(target, supplement: none).

  #align(center)[
    #figure(
      image("../figures/karnaugh-site/" + name + ".png", width: 55%),
      caption: [Карта Карно для #output],
      kind: image,
    ) #target
  ]
  #formula
]

== Функции переходов

Функции $Q_0$ и $Q_2$ минимизированы отдельно для каждого значения $m$.
Через $Q_i^(0)$ обозначена функция при $m=0$, через $Q_i^(1)$ –
при $m=1$. Итоговая формула выбирает нужную функцию по значению $m$.
$
Q_i = overline(m) Q_i^(0) or m Q_i^(1), quad i in {0, 2}.
$

#solver-result("Q0-m0", [$Q_0$, $m = 0$])[
$
Q_0^(0) = & overline(q_2) thin overline(q_0) e_1 overline(e_0) or overline(q_2) q_0 e_0 \
  & or overline(q_2) q_0 overline(e_1) or overline(q_3) thin overline(q_1) q_0 overline(e_1) \
  & or overline(q_3) q_2 q_0 overline(e_0) or overline(q_3) q_2 q_1 overline(q_0) e_1 e_0
$
]

#solver-result("Q0-m1", [$Q_0$, $m = 1$])[
$
Q_0^(1) = & overline(q_2) thin overline(q_0) e_1 overline(e_0) or overline(q_2) q_0 e_0 \
  & or overline(q_2) q_0 overline(e_1) or overline(q_3) thin overline(q_1) thin overline(q_0) e_1 overline(e_0) \
  & or overline(q_3) thin overline(q_1) q_0 overline(e_1) or overline(q_3) q_2 q_0 overline(e_0) \
  & or overline(q_3) q_2 q_1 overline(q_0) e_1 e_0
$
]

#solver-result("Q1", $Q_1$)[
$
Q_1 = & overline(q_2) thin overline(q_1) q_0 e_1 overline(e_0) or overline(q_2) q_1 e_0 \
    & or overline(q_2) q_1 overline(e_1) or overline(q_2) q_1 overline(q_0) \
    & or overline(q_3) q_1 overline(e_1) thin overline(e_0) or overline(q_3) thin overline(q_2) thin overline(q_0) thin overline(e_1) e_0 \
    & or overline(q_3) q_2 q_1 e_1
$
]

#solver-result("Q2-m0", [$Q_2$, $m = 0$])[
$
Q_2^(0) = & overline(q_2) thin overline(q_1) thin overline(q_0) thin overline(e_1) e_0 or q_2 overline(q_1) thin overline(q_0) e_1 e_0 \
  & or overline(q_3) q_1 q_0 e_1 overline(e_0) or overline(q_3) q_2 overline(e_1) thin overline(e_0) \
  & or overline(q_3) q_2 overline(q_1) thin overline(e_1) or overline(q_3) q_2 q_1 e_1 \
  & or q_3 q_2 overline(q_1) thin overline(q_0) thin overline(e_0)
$
]

#solver-result("Q2-m1", [$Q_2$, $m = 1$])[
$
Q_2^(1) = & overline(q_2) thin overline(q_1) thin overline(q_0) thin overline(e_1) e_0 or q_2 overline(q_1) thin overline(q_0) thin overline(e_0) \
  & or q_2 overline(q_1) thin overline(q_0) e_1 or overline(q_3) q_1 q_0 e_1 overline(e_0) \
  & or overline(q_3) q_2 overline(e_1) thin overline(e_0) or overline(q_3) q_2 overline(q_1) thin overline(e_1) \
  & or overline(q_3) q_2 q_1 e_1
$
]

#solver-result("Q3", $Q_3$)[
$
Q_3 = & overline(q_3) q_2 q_1 overline(q_0) thin overline(e_1) e_0 or q_3 overline(q_1) thin overline(q_0) thin overline(e_0) \
    & or q_3 overline(q_1) thin overline(q_0) e_1 or q_3 overline(q_2)
$
]

== Функции кода микрокоманды

#solver-result("y0", $y_0$)[
$
y_0 = & overline(q_2) q_1 overline(q_0) e_1 e_0 or q_2 overline(q_1) thin overline(q_0) e_1 e_0 \
    & or overline(q_3) thin overline(q_2) thin overline(q_1) thin overline(q_0) e_1 overline(e_0) or overline(q_3) q_2 q_1 q_0 e_0 \
    & or q_3 overline(q_1) thin overline(q_0) e_1 e_0
$
]

#solver-result("y1", $y_1$)[
$
y_1 = & overline(q_3) thin overline(q_2) thin overline(q_1) q_0 e_1 e_0 or overline(q_3) thin overline(q_2) q_1 overline(q_0) e_1 e_0 \
    & or overline(q_3) q_2 q_1 overline(q_0) e_1 overline(e_0) or q_3 overline(q_1) thin overline(q_0) e_1 e_0 \
    & or q_3 overline(q_2) q_1 q_0 e_1 e_0
$
]

#solver-result("y2", $y_2$)[
$
y_2 = & overline(q_3) q_1 q_0 e_1 e_0 or overline(q_3) q_2 overline(q_0) e_1 e_0 \
    & or overline(q_3) q_2 q_1 overline(q_0) e_1 or overline(q_3) q_2 q_1 q_0 e_0 \
    & or q_3 overline(q_2) thin overline(q_1) thin overline(q_0) e_1 e_0
$
]

#solver-result("y3", $y_3$)[
$
y_3 = & overline(q_3) q_2 q_1 e_1 e_0 or overline(q_3) q_2 q_1 q_0 e_0 \
    & or q_3 overline(q_2) q_0 e_1 e_0 or q_3 overline(q_2) q_1 e_1 e_0 \
    & or q_3 q_2 overline(q_1) thin overline(q_0) e_1 e_0
$
]
