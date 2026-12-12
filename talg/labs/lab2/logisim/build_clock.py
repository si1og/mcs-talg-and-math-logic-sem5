"""Generate the editable Logisim-evolution schematic for variant 37."""

from dataclasses import dataclass
from itertools import product
from pathlib import Path
import xml.etree.ElementTree as ET


LIBRARIES = {
    library: str(index)
    for index, library in enumerate(
        ("Base", "Wiring", "Gates", "Plexers", "Arithmetic", "Memory",
         "I/O", "Input/Output-Extra")
    )
}


@dataclass(frozen=True)
class Net:
    name: str
    width: int = 1


def attr(node, name, value):
    ET.SubElement(node, "a", name=name, val=str(value))


def point(position):
    return f"({position[0]},{position[1]})"


class Circuit:
    def __init__(self, project, name, inputs=(), outputs=(), *, output_x=230,
                 columns=4, spacing=(280, 150)):
        self.name = name
        self.node = ET.SubElement(project, "circuit", name=name)
        self.position = 0
        self.signals = 0
        self.constants = {}
        self.tunnel_connections = {}
        self.output_x = output_x
        self.columns = columns
        self.spacing = spacing
        self.inputs = tuple(inputs)
        self.outputs = tuple(outputs)
        if self.inputs or self.outputs:
            self.interface()

    def interface(self):
        # The appearance anchor is at the uppermost output port.
        attr(self.node, "appearance", "custom")
        appearance = ET.SubElement(self.node, "appear")
        ET.SubElement(appearance, "rect", x="50", y="50", width="160",
                      height=str(40 + 20 * max(len(self.inputs), len(self.outputs))),
                      fill="#f3f5fa", stroke="#20252f")
        self.svg_text(appearance, 130, 67, self.name.replace("_", " "),
                      anchor="middle", size=13)
        for nets, x, pin_x, is_output in (
            (self.inputs, 50, 150, False),
            (self.outputs, 210, self.output_x, True),
        ):
            for index, net in enumerate(nets):
                y = 80 + 20 * index
                self.pin(net, (pin_x, y), output=is_output)
                ET.SubElement(appearance, "circ-port", x=str(x - 4), y=str(y - 4),
                              width="8", height="8", pin=f"{pin_x},{y}",
                              dir="out" if is_output else "in")
                label_x, align = (202, "end") if is_output else (58, "start")
                self.svg_text(appearance, label_x, y + 4, net.name, anchor=align)
        ET.SubElement(appearance, "circ-anchor", x="207", y="77",
                      width="6", height="6", facing="east")

    @staticmethod
    def svg_text(appearance, x, y, label, *, anchor, size=11):
        text = ET.SubElement(appearance, "text", x=str(x), y=str(y),
                             fill="#20252f", **{"text-anchor": anchor,
                             "font-family": "SansSerif", "font-size": str(size)})
        text.text = label

    def place(self, *, rows=1):
        if rows > 1:
            self.next_row()
            self.position += (rows - 1) * self.columns
        row, column = divmod(self.position, self.columns)
        self.position += 1
        return 420 + column * self.spacing[0], 190 + row * self.spacing[1]

    def next_row(self):
        remainder = self.position % self.columns
        if remainder:
            self.position += self.columns - remainder

    def section(self, name):
        self.next_row()
        row = self.position // self.columns
        self.label((340, 125 + row * self.spacing[1]), name)

    def unnamed(self, width=1):
        self.signals += 1
        return Net(f"n{self.signals}", width)

    def component(self, library, kind, loc, **attrs):
        component = ET.SubElement(self.node, "comp", name=kind, loc=point(loc))
        if library is not None:
            component.set("lib", LIBRARIES[library])
        for name, value in attrs.items():
            attr(component, name, value)
        return component

    def wire(self, start, end):
        assert (start[0] == end[0]) != (start[1] == end[1])
        return ET.SubElement(self.node, "wire", {"from": point(start), "to": point(end)})

    def attach(self, net, loc, side, *, distance=10):
        dx, dy, facing = {
            "left": (-distance, 0, "east"), "right": (distance, 0, "west"),
            "above": (0, -distance, "south"), "below": (0, distance, "north"),
        }[side]
        end = loc[0] + dx, loc[1] + dy
        wire = self.wire(loc, end)
        tunnel = self.component("Wiring", "Tunnel", end, label=net.name, width=net.width,
                                facing=facing, labelfont="SansSerif plain 10")
        self.tunnel_connections[loc] = (net, end, wire, tunnel)

    def connect(self, source, target, *bends, keep_source_tunnel=False):
        source_net, anchor, source_wire, source_tunnel = self.tunnel_connections[source]
        target_net, _, target_wire, target_tunnel = self.tunnel_connections.pop(target)
        assert source_net == target_net
        self.node.remove(target_wire)
        self.node.remove(target_tunnel)
        if keep_source_tunnel:
            source = anchor
        else:
            self.node.remove(source_wire)
            self.node.remove(source_tunnel)
        path = (source, *bends, target)
        for start, end in zip(path, path[1:]):
            self.wire(start, end)

    def label(self, pos, caption):
        self.component("Base", "Text", pos, text=caption, font="SansSerif bold 14",
                       halign="left")

    def pin(self, net, loc, *, output=False, initial=0):
        self.component("Wiring", "Pin", loc, label=net.name, width=net.width,
                       type="output" if output else "input",
                       facing="west" if output else "east",
                       labelloc="east" if output else "west",
                       labelfont="SansSerif plain 12", initial=initial,
                       radix=16 if net.width > 1 else 2)
        self.attach(net, loc, "left" if output else "right")

    def constant(self, value, width=1, *, loc=None):
        key = value, width
        if key not in self.constants:
            net = Net(f"K{width}_{value}", width)
            loc = loc or self.place()
            self.component("Wiring", "Constant", loc, width=width, value=hex(value))
            self.attach(net, loc, "right")
            self.constants[key] = net
        return self.constants[key]

    def gate(self, kind, *inputs, into=None, loc=None):
        width = inputs[0].width
        assert all(net.width == width for net in inputs)
        out = into or self.unnamed(width)
        assert out.width == width
        x, y = loc or self.place()
        self.component("Gates", kind, (x, y), width=width)
        if len(inputs) == 1:
            length = 30 if kind == "NOT Gate" else 20
            self.attach(inputs[0], (x - length, y), "left")
        else:
            assert len(inputs) == 2
            length = 60 if kind == "XOR Gate" else 50
            for net, offset in zip(inputs, (-20, 20)):
                self.attach(net, (x - length, y + offset), "left")
        self.attach(out, (x, y), "right")
        return out

    def invert(self, net):
        return self.gate("NOT Gate", net)

    def alias(self, net, destination):
        if net != destination:
            self.gate("Buffer", net, into=destination)

    def combine(self, kind, nets, *, width=1):
        if not nets:
            return self.constant(0 if kind == "OR Gate" else 2**width - 1, width)
        result = nets[0]
        for net in nets[1:]:
            result = self.gate(kind, result, net)
        return result

    def all(self, *nets):
        return self.combine("AND Gate", nets)

    def any(self, *nets, width=1):
        return self.combine("OR Gate", nets, width=width)

    def mux(self, select, when_zero, when_one, *, into=None, loc=None):
        assert select.width == 1 and when_zero.width == when_one.width
        out = into or self.unnamed(when_zero.width)
        x, y = loc or self.place()
        self.component("Plexers", "Multiplexer", (x, y), width=out.width, select=1)
        self.attach(when_zero, (x - 30, y - 10), "left")
        self.attach(when_one, (x - 30, y + 10), "left")
        self.attach(select, (x - 20, y + 20), "below")
        self.attach(out, (x, y), "right")
        return out

    def add(self, lhs, rhs, *, carry=None, loc=None):
        assert lhs.width == rhs.width
        carry = carry or self.constant(0)
        out = self.unnamed(lhs.width)
        x, y = loc or self.place()
        self.component("Arithmetic", "Adder", (x, y), width=out.width)
        self.attach(lhs, (x - 40, y - 10), "left")
        self.attach(rhs, (x - 40, y + 10), "left")
        self.attach(carry, (x - 20, y - 20), "above")
        self.attach(out, (x, y), "right")
        return out

    def equals(self, lhs, rhs, *, loc=None):
        return self.compare(lhs, rhs, 0, loc=loc)

    def greater(self, lhs, rhs):
        return self.compare(lhs, rhs, -10)

    def compare(self, lhs, rhs, port_y, *, loc=None):
        if isinstance(rhs, int):
            rhs = self.constant(rhs, lhs.width)
        assert lhs.width == rhs.width
        out = self.unnamed()
        x, y = loc or self.place()
        self.component("Arithmetic", "Comparator", (x, y),
                       width=lhs.width, mode="unsigned")
        self.attach(lhs, (x - 40, y - 10), "left")
        self.attach(rhs, (x - 40, y + 10), "left")
        self.attach(out, (x, y + port_y), "right")
        return out

    def split(self, bus, *widths, outputs=None, loc=None):
        assert sum(widths) == bus.width
        parts = outputs or tuple(self.unnamed(width) for width in widths)
        assert tuple(net.width for net in parts) == widths
        x, y = loc or self.place(rows=1 + (len(widths) - 1) // 7)
        mapping = [port for port, width in enumerate(widths) for _ in range(width)]
        attrs = {f"bit{bit}": port for bit, port in enumerate(mapping)}
        self.component("Wiring", "Splitter", (x, y), fanout=len(widths),
                       incoming=bus.width, appear="left", spacing=2, **attrs)
        self.attach(bus, (x, y), "left")
        for index, net in enumerate(parts):
            self.attach(net, (x + 20, y - 10 - 20 * (len(parts) - 1 - index)), "right")
        return parts

    def join(self, *parts, into=None, loc=None):
        widths = tuple(net.width for net in parts)
        out = into or self.unnamed(sum(widths))
        self.split(out, *widths, outputs=parts, loc=loc)
        return out

    def dff(self, data, out, *, clock=Net("Clk"), reset=Net("Reset"), loc=None):
        zero = self.constant(0)
        x, y = loc or self.place()
        self.component("Memory", "D Flip-Flop", (x, y), label=out.name,
                       appearance="logisim_evolution", trigger="rising")
        self.attach(data, (x - 10, y + 10), "left")
        self.attach(clock, (x - 10, y + 50), "left")
        self.attach(out, (x + 50, y + 10), "right")
        self.attach(reset, (x + 20, y + 60), "below")
        self.attach(zero, (x + 20, y), "above")
        return out

    def register(self, data, out, *, enable=None, reset=Net("Reset"), loc=None):
        assert data.width == out.width
        enable = enable or self.constant(1)
        x, y = loc or self.place()
        self.component("Memory", "Register", (x, y), width=out.width,
                       label=out.name, appearance="logisim_evolution", trigger="rising")
        self.attach(data, (x, y + 30), "left")
        self.attach(enable, (x, y + 50), "left")
        self.attach(Net("Clk"), (x, y + 70), "left")
        self.attach(reset, (x + 30, y + 90), "below")
        self.attach(out, (x + 60, y + 30), "right")
        return out

    def module(self, child, loc, *, wired=(), **signals):
        x, y = loc
        self.component(None, child.name, loc)
        for nets, dx, side in ((child.inputs, -160, "left"), (child.outputs, 0, "right")):
            for index, port in enumerate(nets):
                if port not in wired:
                    net = signals.get(port.name, port)
                    assert port.width == net.width
                    self.attach(net, (x + dx, y + 20 * index), side)


CLK, RESET = Net("Clk"), Net("Reset")
A, B, C = (Net(name) for name in "ABC")
EVENTS = tuple(Net(f"Key{letter}") for letter in "ABC")
EVENT, EVENT_CODES = Net("Event", 2), {"A": 1, "B": 3, "C": 2}
STATE, NEXT = Net("State", 4), Net("Next", 4)
M, STOPPED = Net("M"), Net("Stopped")
COMMAND, Z = Net("Command", 4), Net("Z", 16)
COMMANDS = tuple(Net(f"Z{i}") for i in range(16))
SEC, AUTO, MANUAL = Net("Second"), Net("Auto"), Net("ManualSec")
TIME, STOPWATCH, ALARM = (Net(name, 16) for name in ("Time", "Stopwatch", "AlarmTime"))
ALARM_ON = Net("AlarmOn")
ALARM_MELODY, HOUR_MELODY = Net("AlarmTune", 2), Net("HourTune", 2)
MIN_EVENT, HOUR_EVENT = Net("NewMinute"), Net("NewHour")
ALARM_EVENT = Net("AlarmEvent")
PLAY, ALARM_SOUND, HOUR_SOUND = Net("Playing"), Net("AlarmSound"), Net("HourSound")
HZ = Net("ToneHz", 14)
DISPLAY, SELECT = Net("Display", 16), Net("Selected", 4)
DIGITS = (4, 4, 4, 4)

# Entries absent from the table hold the state and emit z0.
# The optional last field is the guard on m.
TRANSITIONS = (
    (0, "A", 6, 0), (0, "C", 1, 1),
    (1, "B", 1, 2), (1, "C", 2, 0),
    (2, "B", 2, 3), (2, "C", 3, 0),
    (3, "B", 3, 4), (3, "C", 4, 0),
    (4, "B", 4, 5), (4, "C", 0, 0, 0), (4, "C", 5, 0, 1),
    (5, "B", 0, 0), (5, "C", 1, 0),
    (6, "A", 8, 0), (6, "B", 7, 12), (6, "C", 6, 6),
    (7, "A", 0, 13), (7, "B", 6, 13),
    (8, "A", 12, 0), (8, "B", 8, 7), (8, "C", 9, 0),
    (9, "B", 9, 8), (9, "C", 10, 0),
    (10, "B", 10, 9), (10, "C", 11, 0),
    (11, "B", 11, 10), (11, "C", 8, 0),
    (12, "A", 0, 0), (12, "B", 12, 11),
)
ACTIVE_COMMANDS = tuple(sorted({row[3] for row in TRANSITIONS} - {0}))


def button_edge(project):
    raw, pulse = Net("Raw"), Net("Pulse")
    c = Circuit(project, "Button_Edge", (raw, CLK, RESET), (pulse,))
    # Accept a changed level after two consecutive samples.
    sample = c.dff(raw, Net("Sample"))
    stable = Net("Stable")
    agree = c.invert(c.gate("XOR Gate", raw, sample))
    c.dff(c.mux(agree, stable, sample), stable)
    delayed = c.dff(stable, Net("Previous"))
    c.alias(c.all(stable, c.invert(delayed)), pulse)
    return c


def buttons(project, edge):
    c = Circuit(project, "Buttons", (CLK, RESET, A, B, C), EVENTS, output_x=1260)
    pulses = tuple(Net(f"Pulse{button.name}") for button in (A, B, C))
    for index, (button, pulse) in enumerate(zip((A, B, C), pulses)):
        c.module(edge, (530, 180 + 150 * index), Raw=button, Pulse=pulse)
    c.position = 12
    a, b, control = pulses
    # Resolve coincident edges in A, B, C order; C only comes from its own button.
    c.alias(a, EVENTS[0])
    c.alias(c.all(b, c.invert(a)), EVENTS[1])
    c.alias(c.all(control, c.invert(c.any(a, b))), EVENTS[2])
    return c


def event_table():
    table = [(state if state < 13 else 0, 0)
             for state, _, _ in product(range(16), range(4), range(2))]
    for before, button, after, code, *guard in TRANSITIONS:
        for m in guard or (0, 1):
            table[(before << 3) | (EVENT_CODES[button] << 1) | m] = after, code
    return table


# Product terms transcribed from report/sections/karnaugh.typ.
TRANSITION_TERMS = {
    "Q0_m0": (
        "~q2 ~q0 e1 ~e0",
        "~q2 q0 e0",
        "~q2 q0 ~e1",
        "~q3 ~q1 q0 ~e1",
        "~q3 q2 q0 ~e0",
        "~q3 q2 q1 ~q0 e1 e0",
    ),
    "Q0_m1": (
        "~q2 ~q0 e1 ~e0",
        "~q2 q0 e0",
        "~q2 q0 ~e1",
        "~q3 ~q1 ~q0 e1 ~e0",
        "~q3 ~q1 q0 ~e1",
        "~q3 q2 q0 ~e0",
        "~q3 q2 q1 ~q0 e1 e0",
    ),
    "Q1": (
        "~q2 ~q1 q0 e1 ~e0",
        "~q2 q1 e0",
        "~q2 q1 ~e1",
        "~q2 q1 ~q0",
        "~q3 q1 ~e1 ~e0",
        "~q3 ~q2 ~q0 ~e1 e0",
        "~q3 q2 q1 e1",
    ),
    "Q2_m0": (
        "~q2 ~q1 ~q0 ~e1 e0",
        "q2 ~q1 ~q0 e1 e0",
        "~q3 q1 q0 e1 ~e0",
        "~q3 q2 ~e1 ~e0",
        "~q3 q2 ~q1 ~e1",
        "~q3 q2 q1 e1",
        "q3 q2 ~q1 ~q0 ~e0",
    ),
    "Q2_m1": (
        "~q2 ~q1 ~q0 ~e1 e0",
        "q2 ~q1 ~q0 ~e0",
        "q2 ~q1 ~q0 e1",
        "~q3 q1 q0 e1 ~e0",
        "~q3 q2 ~e1 ~e0",
        "~q3 q2 ~q1 ~e1",
        "~q3 q2 q1 e1",
    ),
    "Q3": (
        "~q3 q2 q1 ~q0 ~e1 e0",
        "q3 ~q1 ~q0 ~e0",
        "q3 ~q1 ~q0 e1",
        "q3 ~q2",
    ),
    "y0": (
        "~q2 q1 ~q0 e1 e0",
        "q2 ~q1 ~q0 e1 e0",
        "~q3 ~q2 ~q1 ~q0 e1 ~e0",
        "~q3 q2 q1 q0 e0",
        "q3 ~q1 ~q0 e1 e0",
    ),
    "y1": (
        "~q3 ~q2 ~q1 q0 e1 e0",
        "~q3 ~q2 q1 ~q0 e1 e0",
        "~q3 q2 q1 ~q0 e1 ~e0",
        "q3 ~q1 ~q0 e1 e0",
        "q3 ~q2 q1 q0 e1 e0",
    ),
    "y2": (
        "~q3 q1 q0 e1 e0",
        "~q3 q2 ~q0 e1 e0",
        "~q3 q2 q1 ~q0 e1",
        "~q3 q2 q1 q0 e0",
        "q3 ~q2 ~q1 ~q0 e1 e0",
    ),
    "y3": (
        "~q3 q2 q1 e1 e0",
        "~q3 q2 q1 q0 e0",
        "q3 ~q2 q0 e1 e0",
        "q3 ~q2 q1 e1 e0",
        "q3 q2 ~q1 ~q0 e1 e0",
    ),
}


def sop_gate(c, kind, inputs, out, loc, *, spread=False, stagger=False):
    """Place a medium Logisim gate with optional inverted input ports."""
    count = len(inputs)
    properties = {f"negate{i}": "true" for i, (_, inverted) in enumerate(inputs) if inverted}
    c.component("Gates", kind, loc, inputs=count, **properties)
    x, y = loc
    for i, (net, inverted) in enumerate(inputs):
        if count <= 3:
            offset = 20 * (i - count // 2 + (count == 2 and i == 1))
        else:
            offset = 10 * (i - count // 2 + (count % 2 == 0 and i >= count // 2))
        port = (x - 50 - (10 if inverted else 0), y + offset)
        if spread and i in (0, count - 1):
            bend = (x - 70, y + offset)
            lead = (bend[0], bend[1] + (-10 if i == 0 else 10))
            c.wire(port, bend)
            c.wire(bend, lead)
            c.attach(net, lead, "left", distance=20)
        else:
            distance = 55 if i % 2 else 10
            c.attach(net, port, "left", distance=distance if stagger else (40 if spread else 10))
    c.attach(out, loc, "right")


def logic(project):
    c = Circuit(project, "Transition_Logic", (STATE, EVENT, M), (NEXT, COMMAND), output_x=1750)
    state_bits = tuple(Net(f"q{i}") for i in range(4))
    event_bits = (Net("e0"), Net("e1"))
    c.label((290, 45), "Разряды состояния и события")
    c.split(STATE, 1, 1, 1, 1, outputs=state_bits, loc=(390, 150))
    c.split(EVENT, 1, 1, outputs=event_bits, loc=(610, 150))

    nets = {}
    for column, bit in enumerate((*state_bits, *event_bits)):
        nets[bit.name] = bit
        nets["~" + bit.name] = c.gate("NOT Gate", bit, into=Net(f"Not_{bit.name}"),
                                      loc=(800 + 150 * column, 135))

    def realize(name, x, y):
        out = Net(name)
        c.label((x - 125, y - 55), name)
        products = []
        for i, term in enumerate(TRANSITION_TERMS[name], 1):
            product_net = Net(f"{name}_{i}")
            pins = [(nets[token], False) for token in term.split()]
            sop_gate(c, "AND Gate", pins, product_net, (x, y + 100 * (i - 1)),
                     spread=True, stagger=True)
            products.append((product_net, False))
        sop_gate(c, "OR Gate", products, out, (x + 20, y + 100 * len(products) + 15),
                 stagger=True)
        return out

    c.label((150, 225), "Код следующего состояния")
    q0_m0, q0_m1, q1, q2_m0, q2_m1, q3 = (
        realize(name, 290 + 310 * column, 340)
        for column, name in enumerate(("Q0_m0", "Q0_m1", "Q1", "Q2_m0", "Q2_m1", "Q3"))
    )
    c.label((150, 1200), "Выбор при m = 0 и m = 1")
    q0 = c.mux(M, q0_m0, q0_m1, into=Net("Q0"), loc=(415, 1250))
    q2 = c.mux(M, q2_m0, q2_m1, into=Net("Q2"), loc=(1310, 1250))
    c.join(q0, q1, q2, q3, into=NEXT, loc=(1810, 1250))

    c.label((150, 1360), "Код импульсной микрокоманды")
    command_bits = tuple(realize(f"y{i}", 290 + 310 * i, 1470) for i in range(4))
    c.join(*command_bits, into=COMMAND, loc=(1610, 1710))
    return c


def encode_event(c, *, x, y):
    # The upstream arbiter forwards at most one key pulse.
    key_a, key_b, key_c = EVENTS
    low = c.gate("OR Gate", key_a, key_b, into=Net("E0"), loc=(x, y))
    high = c.gate("OR Gate", key_b, key_c, into=Net("E1"), loc=(x, y + 90))
    c.join(low, high, into=EVENT, loc=(x + 140, y + 60))
    c.label((x - 100, y - 55), "Код кнопки: a=01, b=11, c=10")


def command_decoder(project):
    c = Circuit(project, "Command_Decoder", (COMMAND,), (Z,), output_x=1190)
    c.label((280, 45), "Разряды кода микрокоманды")
    bits = tuple(Net(f"Y{i}") for i in range(4))
    c.split(COMMAND, 1, 1, 1, 1, outputs=bits, loc=(410, 150))
    negated = tuple(c.gate("NOT Gate", bit, into=Net(f"Not{bit.name}"),
                           loc=(580 + 170 * i, 120)) for i, bit in enumerate(bits))
    c.label((150, 225), "Импульсные выходы")
    for i, code in enumerate(ACTIVE_COMMANDS):
        row, column = divmod(i, 3)
        pins = [(bit if code & (1 << position) else negated[position], False)
                for position, bit in enumerate(bits)]
        sop_gate(c, "AND Gate", pins, COMMANDS[code],
                 (320 + 270 * column, 290 + 100 * row), spread=True)
    zero = c.constant(0, loc=(1010, 240))
    c.join(*(net if code in ACTIVE_COMMANDS else zero for code, net in enumerate(COMMANDS)),
           into=Z, loc=(1040, 630))
    return c


def controller(project, transition_logic, decoder):
    c = Circuit(project, "Controller", (CLK, RESET, *EVENTS), (STATE, Z, M, STOPPED),
                output_x=1500)
    c.module(transition_logic, (490, 180))
    encode_event(c, x=440, y=350)
    c.module(decoder, (1080, 365))
    c.constant(0, loc=(590, 150))
    c.label((680, 120), "Four D flip-flops store the state")
    c.position = 8
    current = tuple(Net(f"Q{i}") for i in range(4))
    to_d = c.split(NEXT, 1, 1, 1, 1, outputs=tuple(Net(f"D{i}") for i in range(4)))
    for index, (data, out) in enumerate(zip(to_d, current)):
        c.dff(data, out, loc=(690 + 190 * index, 180))
    c.join(*current, into=STATE)
    z = c.split(Z, *([1] * 16))
    c.dff(c.all(c.any(M, z[4], z[5]), c.invert(z[1])), M)
    enter_stop = c.all(c.equals(STATE, 4), EVENTS[2], M)
    start = c.all(c.equals(STATE, 5), EVENTS[1])
    c.dff(c.all(c.any(STOPPED, enter_stop), c.invert(start)), STOPPED)
    return c


def timebase(project):
    c = Circuit(project, "Timebase", (CLK, RESET, AUTO, MANUAL), (SEC,))
    divider = Net("Divider", 10)
    c.register(c.add(divider, c.constant(1, 10)), divider)
    manual_before = c.dff(MANUAL, Net("ManualPrev"))
    manual_edge = c.all(MANUAL, c.invert(manual_before))
    c.alias(c.any(c.all(AUTO, c.equals(divider, 1023)), manual_edge), SEC)
    return c


COUNT, EDIT, CLEAR, CARRY = (Net(name) for name in ("Count", "Edit", "Clear", "Carry"))
LIMIT, VALUE = Net("Limit", 4), Net("Digit", 4)
HT, HU, MT, MU, ST, SU = (Net(name, 4) for name in ("HT", "HU", "MT", "MU", "ST", "SU"))


def decimal_digit(project):
    c = Circuit(project, "Decimal_Digit", (COUNT, CLK, RESET, EDIT, CLEAR, LIMIT),
                (CARRY, VALUE), output_x=1120)
    zero = c.constant(0, 4, loc=(270, 420))
    one = c.constant(1, 4, loc=(270, 340))
    c.constant(0, loc=(270, 290))
    added = c.add(VALUE, one, loc=(420, 340))
    at_limit = c.equals(VALUE, LIMIT, loc=(420, 460))
    incremented = c.mux(at_limit, added, zero, loc=(590, 340))
    data = c.mux(CLEAR, incremented, zero, loc=(760, 340))
    count_or_edit = c.gate("OR Gate", COUNT, EDIT, loc=(590, 230))
    enable = c.gate("OR Gate", count_or_edit, CLEAR, loc=(760, 230))
    c.gate("AND Gate", COUNT, at_limit, into=CARRY, loc=(760, 460))
    c.register(data, VALUE, enable=enable, loc=(930, 310))
    c.connect((420, 340), (560, 330), (490, 340), (490, 330))
    c.connect((420, 460), (570, 360), (570, 460), keep_source_tunnel=True)
    c.connect((590, 340), (730, 330), (660, 340), (660, 330))
    c.connect((760, 340), (930, 340))
    c.connect((590, 230), (710, 210), (650, 230), (650, 210))
    c.label((380, 280), "Increment")
    c.label((370, 520), "Compare with limit")
    c.label((550, 280), "Wrap")
    c.label((720, 280), "Clear")
    c.label((925, 270), "Digit register")
    return c


EDIT_HT, EDIT_HU = Net("EditHT"), Net("EditHU")


def hours(project, digit):
    c = Circuit(project, "Hours24", (COUNT, CLK, RESET, EDIT_HT, EDIT_HU), (HT, HU),
                output_x=1310)
    zero = c.constant(0)
    units_limit = c.mux(c.equals(HT, 2), c.constant(9, 4), c.constant(3, 4))
    tens_edit_limit = c.mux(c.greater(HU, 3), c.constant(2, 4), c.constant(1, 4))
    tens_limit = c.mux(EDIT_HT, c.constant(2, 4), tens_edit_limit)
    # The units cell's carry is true only on an ordinary hour tick.
    c.module(digit, (680, 570), wired=(CARRY,),
             Count=COUNT, Edit=EDIT_HU, Clear=zero, Limit=units_limit, Digit=HU)
    c.module(digit, (1010, 570), wired=(COUNT, CARRY),
             Edit=EDIT_HT, Clear=zero, Limit=tens_limit, Digit=HT)
    c.wire((680, 570), (850, 570))
    c.label((520, 510), "Hours units")
    c.label((850, 510), "Hours tens")
    return c


def bcd_chain(c, digit, first_tick, cells, *, left=480, y=190, clear=None,
              last_target=None, taps=()):
    """Lay out a left-to-right ripple-enable chain on a shared clock."""
    clear = clear or c.constant(0)
    stride = 270
    for index, (caption, value, limit, edit) in enumerate(cells):
        x = left + index * stride
        is_last = index == len(cells) - 1
        wired = (CARRY,) if index == 0 else (COUNT, CARRY)
        c.module(digit, (x, y), wired=wired, Count=first_tick, Edit=edit or c.constant(0),
                 Clear=clear, Limit=c.constant(limit, 4), Digit=value)
        c.label((x - 160, y - 55), caption)
        target = last_target if is_last else x + stride - 160
        tap = dict(taps).get(index)
        if tap is not None:
            branch = (x + 50, y)
            c.wire((x, y), branch)
            c.attach(tap, branch, "above", distance=30)
            c.wire(branch, (target, y))
        elif target is not None:
            c.wire((x, y), (target, y))


def clock_time(project, digit, hours24):
    z2, z3, z4, z5 = COMMANDS[2:6]
    c = Circuit(project, "Clock_Time", (CLK, RESET, SEC, STOPPED, z2, z3, z4, z5),
                (TIME, MIN_EVENT, HOUR_EVENT), output_x=1720)
    c.label((320, 365), "Enable normal time counting")
    hours_edit = c.gate("OR Gate", z2, z3, loc=(400, 440))
    minutes_edit = c.gate("OR Gate", z4, z5, loc=(400, 530))
    editing = c.gate("OR Gate", hours_edit, minutes_edit, loc=(560, 480))
    blocked = c.gate("OR Gate", editing, STOPPED, loc=(730, 500))
    allowed = c.gate("NOT Gate", blocked, loc=(820, 500))
    normal = c.gate("AND Gate", allowed, SEC, into=Net("CountSecond"), loc=(960, 520))
    c.connect((400, 440), (510, 460), (450, 440), (450, 460))
    c.connect((400, 530), (510, 500), (450, 530), (450, 500))
    c.connect((560, 480), (680, 480))
    c.connect((730, 500), (790, 500))
    c.connect((820, 500), (910, 500))
    minute, hour = Net("MinuteCarry"), Net("HourCarry")
    cells = (("Seconds units", SU, 9, None), ("Seconds tens", ST, 5, None),
             ("Minutes units", MU, 9, z5), ("Minutes tens", MT, 5, z4))
    bcd_chain(c, digit, normal, cells, last_target=1400, taps=((1, minute), (3, hour)))
    c.module(hours24, (1560, 190), wired=(COUNT,), EditHT=z2, EditHU=z3)
    c.label((1400, 135), "Hours")
    c.label((970, 360), "Time and carry outputs")
    c.join(MU, MT, HU, HT, into=TIME, loc=(1030, 490))
    # These pulses follow the digit update, so the alarm compares the new time.
    c.dff(minute, MIN_EVENT, loc=(1240, 420))
    c.dff(hour, HOUR_EVENT, loc=(1440, 420))
    return c


def stopwatch(project, digit):
    z6, z12, z13 = (COMMANDS[index] for index in (6, 12, 13))
    c = Circuit(project, "Stopwatch", (CLK, RESET, SEC, z6, z12, z13), (STOPWATCH,),
                output_x=1450)
    c.position = 8
    running = Net("Running")
    c.dff(c.all(c.any(running, z12), c.invert(z13)), running)
    enable = c.all(SEC, running, c.invert(z13))
    cells = (("Seconds units", SU, 9, None), ("Seconds tens", ST, 5, None),
             ("Minutes units", MU, 9, None), ("Minutes tens", MT, 5, None))
    bcd_chain(c, digit, enable, cells, clear=z6)
    c.join(SU, ST, MU, MT, into=STOPWATCH)
    return c


def alarm_setup(project, digit, hours24):
    z7, z8, z9, z10, z11 = COMMANDS[7:12]
    c = Circuit(project, "Alarm_Setup", (CLK, RESET, z7, z8, z9, z10, z11, TIME, MIN_EVENT),
                (ALARM, ALARM_ON, ALARM_MELODY, HOUR_MELODY, ALARM_EVENT), output_x=1280)
    c.position = 8
    c.dff(c.gate("XOR Gate", ALARM_ON, z7), ALARM_ON)
    zero = c.constant(0)
    c.module(hours24, (480, 190), Count=z8, EditHT=zero, EditHU=zero)
    c.label((320, 135), "Alarm hours")
    bcd_chain(c, digit, z9, (("Minutes units", MU, 9, None),
                            ("Minutes tens", MT, 5, None)), left=780)
    for tune, command in ((ALARM_MELODY, z10), (HOUR_MELODY, z11)):
        c.register(c.add(tune, c.constant(1, 2)), tune, enable=command)
    c.join(MU, MT, HU, HT, into=ALARM)
    c.alias(c.all(MIN_EVENT, ALARM_ON, c.equals(TIME, ALARM)), ALARM_EVENT)
    return c


def display(project):
    c = Circuit(project, "Display_Driver", (STATE, TIME, STOPWATCH, ALARM, ALARM_MELODY, HOUR_MELODY),
                (DISPLAY, SELECT))
    in_state = [c.equals(STATE, state) for state in range(13)]
    stop_screen = c.any(*in_state[6:8])
    alarm_screen = c.any(*in_state[8:11])
    tune_screen = c.any(*in_state[11:13])
    digits = c.mux(alarm_screen, c.mux(stop_screen, TIME, STOPWATCH), ALARM)
    tune = c.mux(in_state[12], ALARM_MELODY, HOUR_MELODY)
    tune_bcd = c.add(c.join(tune, c.constant(0, 2)), c.constant(1, 4))
    tune_screen_digits = c.join(tune_bcd, c.constant(0, 12))
    c.mux(tune_screen, digits, tune_screen_digits, into=DISPLAY)
    c.join(c.any(in_state[4], in_state[10]), c.any(in_state[3], in_state[10]),
           c.any(in_state[2], in_state[9]), c.any(in_state[1], in_state[9]), into=SELECT)
    return c


# Each tune contains four pitches in Hz; the counter advances every 256 clocks.
MELODIES = ((523, 659, 784, 1047), (784, 659, 523, 392),
            (440, 523, 587, 659), (659, 784, 659, 523))


def audio(project):
    c = Circuit(project, "Melody_Player", (CLK, RESET, ALARM_EVENT, HOUR_EVENT, ALARM_ON,
                                          ALARM_MELODY, HOUR_MELODY),
                (HZ, PLAY, ALARM_SOUND, HOUR_SOUND))
    is_alarm = Net("AlarmSource")
    counter = Net("NoteClock", 10)
    tune = Net("LatchedTune", 2)
    allow_hour = c.invert(c.any(ALARM_EVENT, c.all(PLAY, is_alarm, ALARM_ON)))
    start = c.any(ALARM_EVENT, c.all(HOUR_EVENT, allow_hour))
    c.dff(c.mux(start, is_alarm, ALARM_EVENT), is_alarm)
    c.register(c.mux(ALARM_EVENT, HOUR_MELODY, ALARM_MELODY), tune, enable=start)
    finish = c.equals(counter, 1023)
    cancel = c.all(is_alarm, c.invert(ALARM_ON))
    c.dff(c.any(start, c.all(PLAY, c.invert(c.any(finish, cancel)))), PLAY)
    time = c.mux(start, c.add(counter, c.constant(1, 10)), c.constant(0, 10))
    c.register(time, counter, enable=c.any(PLAY, start))
    _, pos = c.split(counter, 8, 2)
    key = c.join(pos, tune)
    selected_notes = []
    for index, frequency in enumerate(note for sequence in MELODIES for note in sequence):
        selected_notes.append(c.mux(c.equals(key, index), c.constant(0, 14),
                                    c.constant(frequency, 14)))
    c.alias(c.any(*selected_notes, width=14), HZ)
    c.alias(c.all(PLAY, is_alarm), ALARM_SOUND)
    c.alias(c.all(PLAY, c.invert(is_alarm)), HOUR_SOUND)
    return c


def top_level(c, keys, control, timer, rtc, chrono, settings, driver, player):
    attr(c.node, "simulationFrequency", "2048.0")
    c.module(keys, (450, 100), wired=(A, B, C))
    for index, button in enumerate((A, B, C)):
        y = 130 + 40 * index
        input_y = 140 + 20 * index
        c.component("I/O", "Button", (150, y), label=button.name.lower(),
                    press="active", labelloc="west", labelfont="SansSerif bold 14")
        c.wire((150, y), (220, y))
        c.wire((220, y), (220, input_y))
        c.wire((220, input_y), (290, input_y))
    for net, y in ((RESET, 250), (MANUAL, 330)):
        c.component("I/O", "Button", (150, y), label=net.name,
                    press="active", labelloc="west", labelfont="SansSerif plain 12")
        c.attach(net, (150, y), "right")
    c.pin(AUTO, (150, 290), initial=1)
    c.pin(Net("Audio"), (150, 370), initial=1)
    c.component("Wiring", "Clock", (150, 410), label="Clk", labelfont="SansSerif plain 12")
    c.attach(CLK, (150, 410), "right")
    for child, pos in ((control, (730, 100)),
                       (timer, (450, 270)), (rtc, (730, 280)),
                       (chrono, (1010, 100)), (driver, (1010, 310))):
        c.module(child, pos)
    c.module(settings, (730, 500), wired=(ALARM_EVENT,))
    c.module(player, (1010, 540), wired=(ALARM_EVENT,))
    c.wire((730, 580), (850, 580))
    # Place unboxed helper gates below the block-level diagram.
    c.position = 20
    c.split(Z, *([1] * 16), outputs=COMMANDS)
    digits = tuple(Net(f"Digit{i}", 4) for i in range(4))
    dots = tuple(Net(f"Select{i}") for i in range(4))
    c.split(DISPLAY, *DIGITS, outputs=digits)
    c.split(SELECT, 1, 1, 1, 1, outputs=dots)
    for index, (digit, dot) in enumerate(zip(reversed(digits), reversed(dots))):
        x, y = 1170 + 80 * index, 180
        c.component("I/O", "Hex Digit Display", (x, y), decimalPoint="true")
        c.attach(digit, (x, y), "below")
        c.attach(dot, (x + 20, y), "below", distance=30)
    for index, net in enumerate((ALARM_ON, ALARM_SOUND, HOUR_SOUND, STOPPED)):
        loc = 1400, 300 + 50 * index
        c.component("I/O", "LED", loc, label=net.name, labelfont="SansSerif plain 12")
        c.attach(net, loc, "left")
    for index, net in enumerate((STATE, DISPLAY, TIME, STOPWATCH, ALARM, Z, HZ)):
        c.pin(net, (1400, 530 + 40 * index), output=True)
    audible = c.all(PLAY, Net("Audio"))
    volume, duty = c.constant(48, 7), c.constant(128, 8)
    c.component("Input/Output-Extra", "Buzzer", (1230, 540), label="Audio")
    c.attach(HZ, (1230, 530), "left")
    c.attach(audible, (1230, 540), "left", distance=80)
    c.attach(volume, (1230, 550), "left")
    c.attach(duty, (1250, 560), "below")


def main():
    project = ET.Element("project", source="5.1.0", version="1.0")
    for library, number in LIBRARIES.items():
        ET.SubElement(project, "lib", desc=f"#{library}", name=number)
    ET.SubElement(project, "main", name="Clock37")
    top = Circuit(project, "Clock37")
    keys = buttons(project, button_edge(project))
    f = logic(project)
    control = controller(project, f, command_decoder(project))
    timer = timebase(project)
    digit = decimal_digit(project)
    hours24 = hours(project, digit)
    rtc = clock_time(project, digit, hours24)
    chrono = stopwatch(project, digit)
    settings = alarm_setup(project, digit, hours24)
    driver = display(project)
    player = audio(project)
    top_level(top, keys, control, timer, rtc, chrono, settings, driver, player)
    ET.indent(project, space="  ")
    ET.ElementTree(project).write(Path(__file__).with_name("clock37.circ"),
                                  encoding="UTF-8", xml_declaration=True)


if __name__ == "__main__":
    main()
