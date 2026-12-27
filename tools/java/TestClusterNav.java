import java.lang.reflect.*;
import java.nio.file.*;
import de.vw.mib.asl.internal.system.AslTargetSystemKeyPanelHandling;

/** The "bap" wheel-menu mode on K3343's own classes plus the real nav.jar CarPlayRoute: an arrow press re-pokes the
 *  overlay's navigation focus, nothing new on the bus.  TestClusterNav WORK_DIR KEYTABLE   (needs nav.jar on the classpath) */
public class TestClusterNav {
    static int focus = -9, focusCount;   // last navigationFocus() argument seen, and how many times

    /** Stand-in for the overlay's NavigationHandler: records the focus the Wheel asks for. */
    public static final class Recorder {
        public void navigationFocus(int f) { focus = f; focusCount++; }
    }

    static void route(Object handler, boolean guiding) throws Exception {
        Class c = Class.forName("cpnav.CarPlayRoute");
        Object inst = TestWheelKeys.un.allocateInstance(c);
        TestWheelKeys.un.putObject(inst, TestWheelKeys.un.objectFieldOffset(c.getDeclaredField("handler")), handler);
        set(c, "instance", inst);
        set(c, "guiding", Boolean.valueOf(guiding));
    }
    static void set(Class c, String f, Object v) throws Exception {
        Field x = c.getDeclaredField(f); x.setAccessible(true); x.set(null, v);
    }
    static void is(boolean ok, String m) { if (!ok) throw new Error("FAIL " + m + " (focus=" + focus + " seen=" + TestWheelKeys.seen + ")"); System.out.println("PASS " + m); }

    static java.util.List<String> MAIN = java.util.Arrays.asList("320", "319");   // big-screen main menu events
    static AslTargetSystemKeyPanelHandling t;
    static void reset() { focus = -9; focusCount = 0; TestWheelKeys.seen.clear(); }
    static void tap(int key) { t.updateKey2(4, key, 1, 0, 1); }

    public static void main(String[] a) throws Exception {
        t = TestWheelKeys.setUp(a);
        Path wm = Paths.get(a[0], "wheelmenu");
        set(Class.forName("com.superb.Wheel"), "wmenu", wm.toString());
        Object rec = new Recorder();

        // bap mode, a CarPlay route on screen: Menu -> map (2), Back -> trip view (1); never a big-screen event
        Files.write(wm, "bap\n".getBytes()); route(rec, true);
        reset(); tap(36); is(focus == 2 && focusCount == 1 && TestWheelKeys.seen.isEmpty(), "Menu + route -> map, no big-screen");
        reset(); tap(37); is(focus == 1 && focusCount == 1 && TestWheelKeys.seen.isEmpty(), "Back + route -> trip view, no big-screen");

        // bap mode, NO route: Back still resets the cluster (native focus); Menu is the big-screen main menu
        route(rec, false);
        reset(); tap(37); is(focus == 1 && focusCount == 1 && TestWheelKeys.seen.isEmpty(), "Back, no route -> reset to trip view, no big-screen");
        reset(); tap(36); is(focusCount == 0 && TestWheelKeys.seen.equals(MAIN), "Menu, no route -> main menu");

        // bap mode, route flagged but the handler is gone: both arrows are no-ops, nothing thrown
        route(null, true);
        reset(); tap(36); is(focusCount == 0 && TestWheelKeys.seen.isEmpty(), "Menu, null handler -> no-op");
        reset(); tap(37); is(focusCount == 0 && TestWheelKeys.seen.isEmpty(), "Back, null handler -> no-op");

        if (a.length > 2 && a[2].equals("panel")) {
            Files.delete(wm);
            reset(); tap(36); tap(37);
            is(focusCount == 0 && TestWheelKeys.seen.isEmpty(), "no arrows or remap without setting");
            return;
        }
        // malformed mode files are treated as OFF (-> today's behaviour), never as bap
        route(rec, true);
        for (String bad : new String[] {"carrier\n", "b", "bad\n", "bap x", ""}) {
            Files.write(wm, bad.getBytes());
            reset(); tap(36); is(focusCount == 0 && TestWheelKeys.seen.equals(MAIN), "file '" + bad.trim() + "' -> off: Menu is main menu");
        }

        // mode off (no file): both arrows behave exactly as before, cluster untouched
        Files.delete(wm);
        reset(); tap(36); is(focusCount == 0 && TestWheelKeys.seen.equals(MAIN), "off -> Menu is main menu");
        reset(); tap(37); is(focusCount == 0 && TestWheelKeys.seen.equals(MAIN), "off -> Back is main menu");

        System.out.println("TestClusterNav: all passed");
    }
}
