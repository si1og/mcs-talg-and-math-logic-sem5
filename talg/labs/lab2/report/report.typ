#import "@local/poly-report:0.1.2": report, report-outline

#show: report
#set document(title: "Лабораторная работа № 2. Синтез электронных часов")
#show figure.where(kind: table): set align(center)

#set page(numbering: none)
#include "tex/pages/title.typ"

#set page(numbering: "1")
#counter(page).update(1)
#report-outline()
#pagebreak()

#include "sections/introduction.typ"
#pagebreak(weak: true)
#include "sections/task-statement.typ"
#pagebreak(weak: true)
#include "sections/mathematical-description.typ"
#pagebreak()
#include "sections/implementation.typ"
#pagebreak(weak: true)
#include "sections/results.typ"
#pagebreak(weak: true)
#include "sections/analysis.typ"
#pagebreak(weak: true)
#include "sections/conclusion.typ"
#pagebreak(weak: true)
#include "sections/sources.typ"

#page("a3", margin: 15mm, numbering: "1")[
  #heading(numbering: none)[Приложение А. Функциональная схема часов]
  #metadata(none) <fig:clock37-logisim>
  #align(center + horizon, image("figures/clock37-logisim.png", width: 100%))
]
