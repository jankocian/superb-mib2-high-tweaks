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
        TestWheel.set("buttons", Paths.get(a[0], "buttons"));
        TestWheel.set("wmenu", Paths.get(a[0], "wheelmenu"));
        t.updateKey2(13, 4, 1, 0, 1); t.updateKey2(13, 4, 0, 0, 1);   // the unit's own NAV key, uncaught
        if (!seen.equals(Arrays.asList("361", "360"))) throw new Error("FAIL physical NAV " + seen);
        for (int k : new int[]{36, 37, 268, 372, 256 + 0x55}) {
            seen.clear();
            t.updateKey2(4, k, 1, 0, 1); t.updateKey2(4, k, 2, 0, 1);
            t.updateKey2(4, k, 3, 0, 1); t.updateKey2(4, k, 0, 0, 1);
            if (!seen.isEmpty()) throw new Error("FAIL wheel key " + k + " emitted MMI events " + seen);
            System.out.println("PASS wheel key " + k + " has no MMI shortcut");
        }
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
