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
    // Actual wireless sample lines -> PPS -> route tracker -> K3343 BAP serializers.
    static void wireless(Path dir) throws Exception {
        Path box = dir.resolve("latest.bin"), lines = dir.resolve("sample"), rg = dir.resolve("rg");
        Class<?> reader = Class.forName("cpnav.WirelessRoute");
        Constructor<?> ctor = reader.getDeclaredConstructors()[0];
        ctor.setAccessible(true);
        Object w = ctor.newInstance(box.toFile(), lines.toFile(), rg.toFile());
        Method poll = reader.getDeclaredMethod("poll", int.class);
        poll.setAccessible(true);
        Method parse = Class.forName("cpnav.RgParser").getMethod("parse", byte[].class, int.class);
        byte[] head = new byte[32];
        System.arraycopy("RGM1".getBytes(), 0, head, 0, 4);
        head[24] = 1;
        String route = "00050001010008000a0000015e0006000d0007000800034f6c6400";
        String[] cases = {
            "5201 " + route,
            "5202 0006000100070005000301000800044e657700",
            "5202 0006000100170005000302", // index 23 formerly evicted index 7
            "5202 00060001000700050003020008000244310000",
            "5202 000600010007000500031e0006000b005a",
            "5202 000600010007000500031d",
            "5201 0005000103",
            "5201 0005000104",
            "5201 0005000106",
            "5201 0005000105", // recalculating
            "5201 0005000100"
        };
        String[] arrows = {"0/0","13/64","13/64","13/192","21/192","29/0","29/0","29/0","29/0", "0/0","0/0"};
        String[] labels = {"","New","New","D1","3. výjezd","2. výjezd","2. výjezd","2. výjezd","2. výjezd","Přepočet","Přepočet"};
        for (int i=0; i<cases.length; i++) {
            String[] parts = cases[i].split(" ");
            String line = "t=" + i + " " + parts[0] + " len=" + parts[1].length()/2 + " | hex " + parts[1] + "\n";
            Files.write(lines, line.getBytes("UTF-8"));
            head[12]++;
            Files.write(box, head);
            poll.invoke(w, 100);
            poll.invoke(w, 100);
            byte[] data = Files.readAllBytes(rg);
            Object result = parse.invoke(null, data, data.length);
            update.invoke(tracker, result, true, false, 500L * ++sequence);
            expect("guidance", "1");
            if (i >= cases.length - 2) expect("next", "none");
            expect("turnTo", labels[i]);
            expect("arrow", arrows[i]);
            if (i == cases.length-1) {
                for (int tick=1; tick<=4; tick++) {
                    update.invoke(tracker, result, true, false, 500L * ++sequence);
                    expect("guidance", tick == 4 ? "0" : "1");
                }
            }
        }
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
        Path dir = Files.createTempDirectory(Paths.get(args[0]), "turns-");
        Field trace = Class.forName("cpnav.ManeuverInfo").getDeclaredField("path");
        trace.setAccessible(true);
        trace.set(null, dir.resolve("trace").toString());
        feed(0, 1, -1);
        tap(36); tap(37);
        feed(1, 1, 30000); expect("guidance", "1"); expect("arrow", "13/192");
        rg.getField("exit").set(reading, "Praha centrum sever západ");
        feed(1, 1, 30000); expect("turnTo", "Praha centrum");
        rg.getField("exit").set(reading, "");
        rg.getField("nextRoad").set(reading, "A B C D");
        feed(1, 1, 30000); expect("turnTo", "A B C");
        rg.getField("nextRoad").set(reading, "");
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
        Files.write(mode, "bap\n".getBytes());
        feed(0, 1, -1); expect("guidance","1"); expect("turnTo","Přepočet"); expect("arrow","0/0");
        feed(1, 1, 500); expect("guidance","1"); expect("arrow","13/192");
        feed(5, 1, 500); expect("turnTo","Přepočet"); expect("next","none");
        tap(37); feed(5, 1, -1); expect("guidance","0");
        tap(36); feed(1, 1, 350); expect("guidance","1");
        feed(2, 1, -1); expect("guidance","0");
        try {
            wireless(dir);
            for (String line : Files.readAllLines(dir.resolve("trace")))
                if (!line.matches("-?[0-9]+( -?[0-9]+){10}")) throw new AssertionError(line);
        } finally {
            for (java.io.File file : dir.toFile().listFiles()) Files.delete(file.toPath());
            Files.delete(dir);
        }
        System.out.println("PASS MaxiDot hide, stay hidden, replay latest turn and distance, route reset, no MMI events");
    }
}
