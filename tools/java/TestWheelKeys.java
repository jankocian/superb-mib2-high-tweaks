import java.lang.reflect.*;
import java.nio.file.*;
import java.util.*;
import de.vw.mib.asl.framework.internal.framework.ServiceManager;
import de.vw.mib.asl.internal.system.AslTargetSystemKeyPanelHandling;
import de.vw.mib.asl.internal.system.util.SystemKeyUtil;
import de.vw.mib.asl.internal.system.util.keymapping.HardKeyReader;
import de.vw.mib.genericevents.EventGeneric;

/** A new wheel button through K3343's own key code and its own key table, down to the event the factory screens get.  TestWheelKeys WORK_DIR KEYTABLE */
public class TestWheelKeys {
    static List<String> seen = new ArrayList<>();
    static sun.misc.Unsafe un;
    static AslTargetSystemKeyPanelHandling setUp(String[] a) throws Exception {
        Field u = Class.forName("sun.misc.Unsafe").getDeclaredField("theUnsafe"); u.setAccessible(true); un = (sun.misc.Unsafe) u.get(null);
        for (Field f : ServiceManager.class.getDeclaredFields()) if (Modifier.isStatic(f.getModifiers()) && f.getType().isInterface()) { f.setAccessible(true); try { f.set(null, any(f.getType())); } catch (IllegalAccessException e) { } }
        int[] table = Arrays.stream(new String(Files.readAllBytes(Paths.get(a[1]))).trim().split(" ")).mapToInt(Integer::parseInt).toArray();
        SystemKeyUtil keys = (SystemKeyUtil) un.allocateInstance(SystemKeyUtil.class); fill(keys);
        put(keys, "hardKeyReader", new HardKeyReader(table, (de.vw.mib.log4mib.Logger) any(de.vw.mib.log4mib.Logger.class)));
        SystemKeyUtil.setSystemKeyUtil(keys);
        AslTargetSystemKeyPanelHandling t = (AslTargetSystemKeyPanelHandling) un.allocateInstance(AslTargetSystemKeyPanelHandling.class); fill(t);
        Field l = Class.forName("com.superb.Wheel").getDeclaredField("log"); l.setAccessible(true); l.set(null, a[0] + "/wheel2.log");
        // the lock service hands an allowed key on like this
        lock = (k) -> keys.createAndSubmitHardkeyEvent(k[0], k[1], k[2]);
        return t;
    }
    public static void main(String[] a) throws Exception {
        AslTargetSystemKeyPanelHandling t = setUp(a);
        t.updateKey2(13, 4, 1, 0, 1); t.updateKey2(13, 4, 0, 0, 1);   // the unit's own NAV key, uncaught
        // button, HK_..._PRESSED, HK_..._RELEASED (names in ASLSystemHKEventConstants): main menu twice, navigation
        for (int[] x : new int[][]{{36, 320, 319}, {37, 320, 319}, {372, 361, 360}}) {
            boolean phone = a.length > 2 && x[0] == 36;   // run again with a CarPlay service that says "active", see build_wheel.sh
            seen.clear(); t.updateKey2(4, x[0], 1, 0, 1); t.updateKey2(4, x[0], 3, 0, 1); t.updateKey2(4, x[0], 0, 0, 1);
            if (!seen.equals(phone ? Arrays.asList("6100008") : Arrays.asList("" + x[1], "" + x[2]))) throw new Error("FAIL " + x[0] + " " + seen);
            System.out.println("PASS key " + x[0] + " -> factory events " + seen + (phone ? " (CarPlay)" : ""));
        }
        // Assist (268 = 256 + 0x0C) is swallowed but mapped to nothing: it keeps its native assist-toggle function on its own bus
        seen.clear(); t.updateKey2(4, 268, 1, 0, 1); t.updateKey2(4, 268, 3, 0, 1); t.updateKey2(4, 268, 0, 0, 1);
        if (!seen.isEmpty()) throw new Error("FAIL Assist must stay native, no factory event: " + seen);
        System.out.println("PASS key 268 -> Assist left to the car, no factory event");
        seen.clear(); t.updateKey2(4, 44, 1, 0, 1); t.updateKey2(4, 44, 0, 0, 1);
        if (!seen.equals(Arrays.asList("309", "308"))) throw new Error("FAIL volume press " + seen);
        System.out.println("PASS volume press still mutes " + seen);
    }
    interface Lock { void key(int[] k); }
    static Lock lock;
    /** a stand-in for any interface: counts hard key events, passes keys on, answers everything else with an empty value */
    static Object any(Class<?> c) {
        return Proxy.newProxyInstance(TestWheelKeys.class.getClassLoader(), new Class[]{c}, (p, m, x) -> {
            if (m.getName().equals("createAndSubmitHardkeyEvent")) seen.add("" + x[0]);
            if (m.getName().equals("triggerObserver") && (Integer) x[0] == 6100008) seen.add("" + x[0]);
            if (m.getName().equals("processKeyEvent")) lock.key(new int[]{(Integer) x[0], (Integer) x[1], (Integer) x[2]});
            Class<?> r = m.getReturnType();
            if (r == boolean.class) return false; if (r == int.class) return 0; if (r == long.class) return 0L; if (r == short.class) return (short) 0; if (r == float.class) return 0f;
            if (r.isInterface()) return any(r);
            if (r == EventGeneric.class) { Object e = un.allocateInstance(r); return e; }
            return null; });
    }
    static void fill(Object o) throws Exception {
        for (Class<?> c = o.getClass(); c != null; c = c.getSuperclass()) for (Field f : c.getDeclaredFields()) {
            if (Modifier.isStatic(f.getModifiers()) || f.getType().isPrimitive()) continue;
            Object v = f.getType().isInterface() ? any(f.getType()) : null;
            if (v == null) try { Constructor<?> k = f.getType().getDeclaredConstructor(); k.setAccessible(true); v = k.newInstance(); } catch (Throwable e) { continue; }
            un.putObject(o, un.objectFieldOffset(f), v);
        }
    }
    static void put(Object o, String n, Object v) throws Exception { un.putObject(o, un.objectFieldOffset(o.getClass().getDeclaredField(n)), v); }
}
