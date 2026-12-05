import com.cburch.logisim.Main;
import com.cburch.logisim.circuit.CircuitState;
import com.cburch.logisim.comp.Component;
import com.cburch.logisim.data.Value;
import com.cburch.logisim.file.Loader;
import com.cburch.logisim.file.LogisimFile;
import com.cburch.logisim.instance.InstanceDataSingleton;
import com.cburch.logisim.instance.StdAttr;
import com.cburch.logisim.proj.Project;
import com.cburch.logisim.std.wiring.Pin;
import com.cburch.logisim.std.io.Button;

import java.io.File;
import java.util.HashMap;
import java.util.Map;

/** Checks the XML using Logisim's own propagation and clock engine. */
public class VerifyClock {
    private static final int[][] NEXT = {
        {6, 0, 1}, {1, 1, 2}, {2, 2, 3}, {3, 3, 4}, {4, 4, 0},
        {5, 0, 1}, {8, 7, 6}, {0, 6, 7}, {12, 8, 9},
        {9, 9, 10}, {10, 10, 11}, {11, 11, 8}, {0, 12, 12}
    };

    private static final int[][] OUTPUT = {
        {0, 0, 1}, {0, 2, 0}, {0, 3, 0}, {0, 4, 0}, {0, 5, 0},
        {0, 0, 0}, {0, 14, 6}, {15, 15, 0}, {0, 7, 0},
        {0, 8, 0}, {0, 9, 0}, {0, 10, 0}, {0, 11, 0}
    };

    private final CircuitState state;
    private final Map<String, Component> pins = new HashMap<>();
    private final Map<String, Component> buttons = new HashMap<>();

    private VerifyClock(Project project, String circuitName) {
        var circuit = project.getLogisimFile().getCircuit(circuitName);
        if (circuit == null) {
            throw new IllegalArgumentException("Missing circuit: " + circuitName);
        }
        state = CircuitState.createRootState(project, circuit, Thread.currentThread());
        for (var component : circuit.getNonWires()) {
            if (component.getFactory() instanceof Pin) {
                pins.put(component.getAttributeSet().getValue(StdAttr.LABEL), component);
            } else if (component.getFactory() instanceof Button) {
                String label = component.getAttributeSet().getValue(StdAttr.LABEL);
                buttons.put(label.length() == 1 ? label.toUpperCase(java.util.Locale.ROOT) : label,
                        component);
            }
        }
        propagate();
    }

    private void propagate() {
        var propagator = state.getPropagator();
        propagator.propagate();
        if (propagator.isOscillating()) {
            throw new AssertionError("Oscillation in " + state.getCircuit().getName());
        }
    }

    private void set(String name, int value) {
        var button = buttons.get(name);
        if (button != null) {
            state.setData(button, new InstanceDataSingleton(value == 0 ? Value.FALSE : Value.TRUE));
            state.markComponentAsDirty(button);
            return;
        }
        var component = pins.get(name);
        if (component == null || !(component.getFactory() instanceof Pin pin)) {
            throw new IllegalArgumentException("Missing pin: " + name);
        }
        pin.driveInputPin(state.getInstanceState(component),
                Value.createKnown(component.getEnd(0).getWidth(), value));
        state.markComponentAsDirty(component);
    }

    private void expect(String name, int expected, String scenario) {
        var component = pins.get(name);
        checkValue(state.getValue(component.getLocation()), expected, name, scenario);
    }

    private void expectLed(String name, int expected, String scenario) {
        for (var component : state.getCircuit().getNonWires()) {
            if (component.getFactory().getName().equals("LED")
                    && name.equals(component.getAttributeSet().getValue(StdAttr.LABEL))) {
                checkValue(state.getValue(component.getEnd(0).getLocation()), expected, name, scenario);
                return;
            }
        }
        throw new AssertionError("Missing LED " + name);
    }

    private static void checkValue(Value value, int expected, String name, String scenario) {
        if (!value.isFullyDefined() || value.toLongValue() != expected) {
            throw new AssertionError(scenario + ": " + name + " expected "
                    + Integer.toHexString(expected) + ", got " + value.toHexString());
        }
    }

    private void cycles(int count) {
        for (int i = 0; i < 2 * count; i++) {
            state.getPropagator().toggleClocks();
            propagate();
        }
    }

    private void key(char button) {
        String input = String.valueOf(button);
        set(input, 1);
        propagate();
        cycles(5);
        set(input, 0);
        propagate();
        cycles(5);
    }

    private void keys(String buttons) {
        for (char button : buttons.toCharArray()) {
            key(button);
        }
    }

    private void pressB(int times) {
        for (int j = 0; j < times; j++) {
            key('B');
        }
    }

    private void seconds(int seconds) {
        for (int i = 0; i < seconds; i++) {
            set("ManualSec", 1);
            propagate();
            cycles(1);
            set("ManualSec", 0);
            propagate();
            cycles(1);
        }
    }

    private void reset() {
        set("Reset", 1);
        set("Audio", 0);
        set("Auto", 0);
        set("A", 0);
        set("B", 0);
        set("C", 0);
        set("ManualSec", 0);
        propagate();
        cycles(3);
        set("Reset", 0);
        propagate();
        expect("State", 0, "power-on reset");
        expect("Display", 0, "power-on display");
    }

    private void setTimeFromZero(int hours, int minutes) {
        key('C');
        pressB(hours / 10);
        key('C');
        pressB(hours % 10);
        key('C');
        pressB(minutes / 10);
        key('C');
        pressB(minutes % 10);
        key('C');
    }

    private void verifyTransitions() {
        for (int s = 0; s < 16; s++) {
            for (int m = 0; m <= 1; m++) {
                for (int button = -1; button < 3; button++) {
                    set("State", s);
                    set("M", m);
                    for (int i = 0; i < 3; i++) {
                        set("Key" + "ABC".charAt(i), i == button ? 1 : 0);
                    }
                    propagate();
                    int next = s > 12 ? 0 : button == -1 ? s : NEXT[s][button];
                    if (s == 4 && m == 1 && button == 2) {
                        next = 5;
                    }
                    int z = button == -1 || s > 12 ? 0 : OUTPUT[s][button];
                    String context = "transition S" + s + ", event " + button + ", m=" + m;
                    expect("Next", next, context);
                    expect("Z", z == 0 ? 0 : 1 << z, context);
                }
            }
        }
        System.out.println("Transition Logic: all 128 state/condition/input cases passed.");
    }

    private void verifyCorrection() {
        reset();
        set("A", 1);
        set("B", 1);
        propagate();
        cycles(5);
        expect("State", 6, "simultaneous A+B prioritizes A and does not create C");
        reset();
        key('C');
        expect("State", 1, "separate C button enters correction");
        set("B", 1);
        propagate();
        cycles(25);
        expect("Time", 0x1000, "held key has no autorepeat");
        set("B", 0);
        propagate();
        cycles(5);
        expect("Time", 0x1000, "release does not add another increment");
        key('C');
        pressB(9);
        keys("CCC");
        expect("State", 0, "hours-only correction remains running");
        expect("Time", 0x1900, "hours edited independently");
        keys("CBCCCC");
        expect("Time", 0x0900, "invalid 29:00 wraps the tens digit to zero");

        reset();
        setTimeFromZero(23, 59);
        expect("State", 5, "stop after editing minutes");
        expectLed("Stopped", 1, "clock enable cleared on exit");
        seconds(75);
        expect("Time", 0x2359, "stopped clock holds 23:59");
        keys("CCCCC");
        expect("State", 5, "re-edit returns to S5 even with no new minute edit");
        expectLed("Stopped", 1, "re-edit keeps clock stopped");
        key('B');
        expect("State", 0, "B restarts the time counter");
        expectLed("Stopped", 0, "time clock enabled");
        seconds(59);
        expect("Time", 0x2359, "23:59 before the final second");
        seconds(1);
        expect("Time", 0, "23:59:59 rolls to midnight");
        System.out.println("Buttons and time: physical A/B/C, one event, digit limits, F=3 and midnight passed.");
    }

    private void verifyStopwatch() {
        reset();
        keys("AB");
        expect("State", 7, "start stopwatch");
        seconds(65);
        expect("Display", 0x0105, "stopwatch minute carry");
        key('B');
        expect("State", 6, "pause stays on stopwatch");
        seconds(12);
        expect("Stopwatch", 0x0105, "pause preserves the stopwatch");
        key('B');
        seconds(2);
        key('A');
        expect("State", 0, "A pauses and returns to time");
        expect("Stopwatch", 0x0107, "resume and A pause preserve accumulated time");
        keys("AC");
        expect("Stopwatch", 0, "C resets the stopped stopwatch");
        key('B');
        set("Auto", 1);
        propagate();
        cycles(2048);
        expect("Stopwatch", 0x0002, "automatic divider produces two seconds per 2048 rising edges");
        System.out.println("Stopwatch: reset, run, pause, resume, return and automatic timebase passed.");
    }

    private void verifySound() {
        reset();
        setTimeFromZero(23, 59);
        keys("BAABCCCBCA");
        expect("State", 12, "hourly tune menu");
        keys("BBA");
        expect("State", 0, "return to clock for alarm");
        seconds(60);
        cycles(2);
        expectLed("AlarmSound", 1, "enabled alarm at midnight");
        expectLed("HourSound", 0, "alarm overrides the hourly melody");
        expect("ToneHz", 784, "alarm melody 2, first pitch");
        cycles(256);
        expect("ToneHz", 659, "alarm melody 2, second pitch");
        cycles(512);
        expect("ToneHz", 392, "alarm melody 2, last pitch");
        cycles(256);
        expectLed("AlarmSound", 0, "alarm sound ends");

        reset();
        setTimeFromZero(0, 59);
        keys("BAAABA");
        seconds(60);
        cycles(2);
        expect("Time", 0x0100, "first hour after midnight");
        expectLed("AlarmSound", 0, "alarm disabled");
        expectLed("HourSound", 1, "hourly melody on the hour");
        expect("ToneHz", 784, "selected hourly melody at 01:00");

        reset();
        keys("AACC");
        pressB(60);
        expect("AlarmTime", 0, "alarm minutes wrap at sixty");
        pressB(59);
        expect("AlarmTime", 0x0059, "alarm minutes can be set independently");
        keys("CCC");
        expect("State", 9, "return to alarm hour setting");
        pressB(24);
        expect("AlarmTime", 0x0059, "alarm hours wrap at twenty-four");
        pressB(23);
        expect("AlarmTime", 0x2359, "alarm hour and minute settings persist");
        System.out.println("Alarm: setting, wraparound, both tunes and alarm priority passed.");
    }

    public static void main(String[] args) {
        Main.headless = true;
        try {
            var loader = new Loader(null) {
                @Override public void showError(String message) {
                    throw new IllegalArgumentException(message);
                }
            };
            LogisimFile file = loader.openLogisimFile(new File(args[0]));
            var project = new Project(file);
            new VerifyClock(project, "Transition_Logic").verifyTransitions();
            var clock = new VerifyClock(project, "Clock37");
            clock.verifyCorrection();
            clock.verifyStopwatch();
            clock.verifySound();
            System.exit(0);
        } catch (Exception | AssertionError error) {
            error.printStackTrace();
            System.exit(1);
        }
    }
}
