import java.lang.reflect.*;
import java.nio.file.*;
import java.util.*;
import de.vw.mib.asl.internal.system.AslTargetSystemKeyPanelHandling;
import de.vw.mib.genericevents.*;

/** Runs the patched factory class of K3343. "Reached the factory code" is seen by the exception it throws on an empty object. */
public class TestWheel {
    static List<String> seen = new ArrayList<>();
    static AslTargetSystemKeyPanelHandling t;

    public static void main(String[] a) throws Exception {
        Field u = Class.forName("sun.misc.Unsafe").getDeclaredField("theUnsafe"); u.setAccessible(true);
        t = (AslTargetSystemKeyPanelHandling) ((sun.misc.Unsafe) u.get(null)).allocateInstance(AslTargetSystemKeyPanelHandling.class);
        if (a[0].equals("nohelper")) { check("missing helper = factory", factory(4, 36, 1) && factory(4, 42, 1) && factory(13, 4, 1)); return; }
        // a service register that only writes down what is triggered
        for (Class<?> c = t.getClass(); c != null; c = c.getSuperclass()) for (Field f : c.getDeclaredFields()) {
            if (Modifier.isStatic(f.getModifiers())) continue;
            f.setAccessible(true);
            if (f.getType() == ServiceRegister.class) f.set(t, reg());
            else if (f.getType().isInterface() && f.getType().getName().endsWith("GenericEvents")) f.set(t, Proxy.newProxyInstance(TestWheel.class.getClassLoader(), new Class[]{f.getType()}, (p, m, x) -> m.getReturnType() == ServiceRegister.class ? reg() : null));
        }
        Path log = Paths.get(a[0], "wheel.log");
        set("log", log);
        set("wmenu", Paths.get(a[0], "wheelmenu"));
        set("buttons", Paths.get(a[0], "buttons"));
        boolean keysOnly = a.length > 1 && a[1].equals("keys");
        check("known wheel, unit and other keys stay factory", factory(4, 42, 1) && factory(4, 42, 0) && factory(4, 45, 1) && factory(13, 4, 1) && factory(1, 36, 1) && factory(9, 300, 1));
        seen.clear();
        check("automatic heat has no popup", !com.superb.Wheel.heatFeedback(true, 1));
        check("heating interception", factory(4, 293, 1) == keysOnly);
        check("same state ignored", !com.superb.Wheel.heatFeedback(true, 1));
        check("confirmed OFF after press", com.superb.Wheel.heatFeedback(false, 1) == !keysOnly);
        check("one popup only", !com.superb.Wheel.heatFeedback(true, 1));
        factory(4, 293, 3); factory(4, 293, 4); factory(4, 293, 0);
        check("heating once per press " + seen, seen.size() == (keysOnly ? 0 : 1)
              && (keysOnly || seen.get(0).equals("1073742068")));
        factory(4, 293, 1); factory(4, 293, 0); factory(4, 293, 2); factory(4, 293, 0);
        check("invalid state cancels feedback", !com.superb.Wheel.heatFeedback(false, 2) && !com.superb.Wheel.heatFeedback(false, 1));
        check("two quick presses " + seen, seen.size() == (keysOnly ? 0 : 3));
        seen.clear();
        for (int k : new int[]{36, 37, 268, 372, 256 + 0x55})
            check("key " + k + " passes through with no shortcut", factory(4, k, 1) && seen.isEmpty());
        Files.write(Paths.get(a[0], "wheelmenu"), "bap\n".getBytes());
        for (int k : new int[]{36, 37})
            check("enabled arrow is handled safely without a route tracker", !factory(4, k, 1) && seen.isEmpty());
        List<String> logged = Files.readAllLines(log);
        for (String line : Arrays.asList("Menu/OK (0x2) down", "Back (0x3) down",
                "Assist (0xc, left to the car) down", "Travel Assist (0x74) down", "Heating (0x25) down"))
            check("logged " + line, logged.contains(line));
        for (int i = 0; i < 1000; i++) factory(4, 38, 1);
        check("log limit", Files.readAllLines(log).size() == 400);
        System.out.println(String.join("\n", Files.readAllLines(log).subList(0, 14)));
    }
    static ServiceRegister reg() {
        return (ServiceRegister) Proxy.newProxyInstance(TestWheel.class.getClassLoader(), new Class[]{ServiceRegister.class},
            (p, m, x) -> { if (m.getName().equals("triggerObserver")) { seen.add("" + x[0]); return true; } return null; });
    }
    static boolean factory(int k, int key, int s) {
        try { t.updateKey2(k, key, s, 0, 1); return false; } catch (Throwable e) { return true; }
    }
    static void set(String f, Path p) throws Exception {
        Files.deleteIfExists(p);
        Field x = Class.forName("com.superb.Wheel").getDeclaredField(f); x.setAccessible(true); x.set(null, p.toString());
    }
    static void check(String what, boolean ok) { if (!ok) throw new Error("FAIL " + what); System.out.println("PASS " + what); }
}
