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

#let circuit-panel(name) = {
  let file = if name == "Clock37" {
    "figures/clock37-logisim.png"
  } else {
    "figures/logisim/" + name + ".png"
  }
  block(width: 100%, breakable: false)[
    #align(center, strong(name))
    #v(2mm)
    #image(file, width: 100%)
  ]
}

#let circuit-column(..names) = stack(
  dir: ttb,
  spacing: 7mm,
  ..names.pos().map(circuit-panel),
)

#page("a1", margin: 15mm, numbering: "1")[
  #heading(numbering: none)[Приложение] <fig:clock37-logisim>
  #align(center, strong[Функциональная схема часов])
  #v(7mm)
  #grid(
    columns: (1fr, 1fr, 1fr),
    column-gutter: 8mm,
    circuit-column("Clock37", "Clock_Time", "Timebase", "Button_Edge", "Decimal_Digit", "Buttons"),
    circuit-column("Controller", "Transition_Logic", "Command_Decoder", "Input_Events", "Hours24"),
    circuit-column("Display_Driver", "Alarm_Setup", "Melody_Player", "Stopwatch_Counter"),
  )
]
