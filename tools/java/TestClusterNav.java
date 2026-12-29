import java.lang.reflect.*;
import java.nio.file.*;
import de.vw.mib.asl.internal.system.AslTargetSystemKeyPanelHandling;

/** Run the actual wheel handler, tracker, CarPlayRoute and K3343 cluster
 * functions together. Drive the tracker directly, without writing /ramdisk. */
public class TestClusterNav {
    static AslTargetSystemKeyPanelHandling t;
    static Class<?> cluster;
    static Object tracker, reading;
    static Method update;
    static int sequence;

    static Object call(String name) throws Exception {
        Method m = cluster.getDeclaredMethod(name);
        m.setAccessible(true);
        return m.invoke(null);
    }
    static Object field(Class<?> type, Object instance, String name) throws Exception {
        Field f = type.getDeclaredField(name);
        f.setAccessible(true);
        return f.get(instance);
    }
    static void expect(String name, String expected) throws Exception {
        String actual = String.valueOf(call(name));
        if (!expected.equals(actual)) throw new Error(name + ": expected " + expected + ", got " + actual);
    }
    static void tap(int key) {
        TestWheelKeys.seen.clear();
        t.updateKey2(4, key, 1, 0, 1);
        t.updateKey2(4, key, 0, 0, 1);
        if (!TestWheelKeys.seen.isEmpty()) throw new Error("MMI event from " + key + ": " + TestWheelKeys.seen);
    }
    static void feed(int state, int turn, long distance) throws Exception {
        Class<?> c = reading.getClass();
        c.getField("seq").setLong(reading, ++sequence);
        c.getField("state").setInt(reading, state);
        c.getField("manIndex").setInt(reading, turn);
        c.getField("manType").setInt(reading, turn == 1 ? 2 : 29);
        c.getField("side").setInt(reading, 1);
        c.getField("angle").setInt(reading, turn == 1 ? 90 : 0);
        c.getField("distNext").setLong(reading, distance);
        update.invoke(tracker, reading, true, false, 500L * sequence);
    }
    public static void main(String[] args) throws Exception {
        t = TestWheelKeys.setUp(args);
        Path mode = Paths.get(args[0], "wheelmenu");
        Field setting = Class.forName("com.superb.Wheel").getDeclaredField("wmenu");
        setting.setAccessible(true);
        setting.set(null, mode.toString());
        cluster = Class.forName("cpnav.ClusterCheck");
        call("setUp");
        Object route = field(cluster, null, "route");
        tracker = field(route.getClass(), route, "tracker");
        Class<?> rg = Class.forName("cpnav.RgState");
        reading = rg.getConstructor().newInstance();
        update = tracker.getClass().getMethod("update", rg, boolean.class, boolean.class, long.class);
        Files.write(mode, "bap\n".getBytes());
        feed(0, 1, -1);
        tap(36); tap(37);
        feed(1, 1, 30000); expect("guidance", "1"); expect("arrow", "13/192");
        tap(37); feed(1, 1, 29000); expect("guidance", "0"); expect("next", "none");
        feed(1, 2, 150); expect("guidance", "0");
        tap(36); feed(1, 2, 150); expect("guidance", "1"); expect("arrow", "22/0");
        expect("next", "2000 unit 0 bar 75");
        tap(37); feed(1, 2, 100); expect("guidance", "0");
        feed(0, 2, -1); feed(1, 1, 30000); expect("guidance", "1");
        for (String bad : new String[] {"b", "bad\n", "bap x", ""}) {
            Files.write(mode, bad.getBytes()); tap(37); feed(1, 1, 30000); expect("guidance", "1");
        }
        Files.delete(mode); tap(37); tap(36); feed(1, 1, 30000); expect("guidance", "1");
        System.out.println("PASS MaxiDot hide, stay hidden, replay latest turn and distance, route reset, no MMI events");
    }
}
