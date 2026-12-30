import java.lang.reflect.*;
import java.nio.file.*;
import java.util.*;
import de.vw.mib.asl.api.carplay.ASLCarPlayFactory;
import de.vw.mib.asl.internal.carplay.api.impl.ASLCarplayServicesImpl;
import de.vw.mib.asl.internal.carplay.common.*;
import de.vw.mib.asl.internal.carplay.target.HsmTarget;
import de.vw.mib.asl.internal.system.AslTargetSystemKeyPanelHandling;
import org.dsi.ifc.carplay.*;

/** NAV, PHONE and MEDIA through K3343's own key code, CarPlay state and mode handling; only the phone is a stand-in.  TestButtons WORK_DIR KEYTABLE */
public class TestButtons {
    static int n;
    static AslTargetSystemKeyPanelHandling t;
    static void is(String what, String... want) {
        if (!TestWheelKeys.seen.equals(Arrays.asList(want))) throw new Error("FAIL " + what + ": " + TestWheelKeys.seen + ", want " + Arrays.asList(want));
        TestWheelKeys.seen.clear(); n++;
    }
    static void key(int k, int state) { t.updateKey2(13, k, state, 0, 1); }
    static void timer(int id) throws Exception {
        de.vw.mib.genericevents.EventGeneric e = new de.vw.mib.genericevents.EventGeneric();
        e.setReceiverEventId(id);
        t.gotEvent(e);
    }
    static void tap(int k) { key(k, 1); key(k, 0); }
    static void held(int k, long ms) throws Exception {   // as if it went down ms ago
        key(k, 1); Field f = Class.forName("com.superb.Wheel").getDeclaredField("since"); f.setAccessible(true);
        long[] s = (long[]) f.get(null); if (s[k] != 0) s[k] -= ms; key(k, 0);
    }
    public static void main(String[] a) throws Exception {
        t = TestWheelKeys.setUp(a);
        Path f = Paths.get(a[0], "buttons"); Files.deleteIfExists(f);
        Field b = Class.forName("com.superb.Wheel").getDeclaredField("buttons"); b.setAccessible(true); b.set(null, f.toString());
        HsmTarget target = (HsmTarget) TestWheelKeys.un.allocateInstance(HsmTarget.class); TestWheelKeys.fill(target);
        DSICarplay phone = (DSICarplay) Proxy.newProxyInstance(TestButtons.class.getClassLoader(), new Class[]{DSICarplay.class}, (p, m, x) -> {
            if (m.getName().equals("requestUI")) TestWheelKeys.seen.add("ui" + x[0]); return null; });
        TestWheelKeys.put(target, "dsiCarplay", phone);
        CarPlayGlobalProperies p = new CarPlayGlobalProperies(target);
        ASLCarplayServicesImpl services = new ASLCarplayServicesImpl();
        Field api = ASLCarPlayFactory.class.getDeclaredField("apiInstance"); api.setAccessible(true);
        api.set(null, Proxy.newProxyInstance(TestButtons.class.getClassLoader(), new Class[]{api.getType()}, (q, m, x) -> m.getName().equals("getServices") ? services : null));
        int[][] keys = {{4, 361, 360, 3}, {3, 341, 342, 2}, {1, 326, 325, 5}};   // key, the car's press and release, CarPlay's app
        for (int[] k : keys) {
            String down = "" + k[1], up = "" + k[2], ui = "ui" + k[3];
            Files.deleteIfExists(f); services.setGlobalProperties(p); p.setConnectionState(3); p.setCurrentScreenSource(1); p.setCanvasVisible(false);
            tap(k[0]); is("switched off", down, up);
            Files.write(f, "3\n".getBytes());
            services.setGlobalProperties(null); tap(k[0]); is("CarPlay part not started yet", down, up); services.setGlobalProperties(p);
            p.setConnectionState(2); tap(k[0]); is("no phone", down, up);
            p.setConnectionState(3); tap(k[0]); is("the app", ui);
            held(k[0], 1400); is("still short", ui);
            held(k[0], 2000); is("held: the car's", down, up);
            held(k[0], -5000); is("clock set back: the car's", down, up);
            key(k[0], 1); p.setConnectionState(2); key(k[0], 0); p.setConnectionState(3); is("phone gone meanwhile: asked, nothing else", ui);
            key(k[0], 0); is("release alone is the car's", up);
            p.setCurrentScreenSource(2); tap(k[0]); is("phone has the screen, menus elsewhere", ui, "6100008");
            p.setCanvasVisible(true); tap(k[0]); is("CarPlay on the screen", ui);
            TestWheelKeys.put(target, "dsiCarplay", null); tap(k[0]); is("no connection object: the car's", down, up); TestWheelKeys.put(target, "dsiCarplay", phone);
            Files.write(f, "x".getBytes()); tap(k[0]); is("damaged setting: the car's", down, up);
            Files.write(f, new byte[0]); tap(k[0]); is("empty setting: the car's", down, up);
        }
        Files.write(f, "0\n".getBytes()); tap(4); is("NAV as it was left", "ui0"); tap(3); is("PHONE the same", "ui2"); tap(1); is("MEDIA the same", "ui5");
        key(4, 1); key(1, 1); key(4, 0); key(1, 0); is("two at once", "ui0", "ui5");
        Path wheelMenu = Paths.get(a[0], "wheelmenu");
        TestWheel.set("wmenu", wheelMenu);
        p.setCurrentScreenSource(2); p.setCanvasVisible(false);
        for (boolean arrows : new boolean[]{false, true}) {
            if (arrows) Files.write(wheelMenu, "bap\n".getBytes());
            for (int k : new int[]{36, 37, 268, 372}) {
                t.updateKey2(4, k, 1, 0, 1); t.updateKey2(4, k, 0, 0, 1);
                is("wheel key " + k + " with active CarPlay, arrows " + arrows);
            }
        }
        Files.delete(wheelMenu);
        Path shortcut = Paths.get(a[0], "shortcut");
        TestWheel.set("shortcut", shortcut);
        Files.write(shortcut, "on\n".getBytes());
        t.updateKey2(4, 268, 1, 0, 1);
        t.updateKey2(4, 268, 0, 0, 1);
        is("Assist unchanged");
        t.updateKey2(4, 372, 1, 0, 1);
        t.updateKey2(4, 372, 0, 0, 1);
        is("resume once", "ui0", "6100008");
        Files.delete(shortcut);
        Path voice = Paths.get(a[0], "voice");
        TestWheel.set("voice", voice);
        Method send = t.getClass().getDeclaredMethod("submitHardkeyFilteredWithTouchInteractionCheck", int.class, int.class, int.class);
        send.setAccessible(true);
        for (int state : new int[]{1,0}) send.invoke(t,4,50,state);
        is("stock wheel voice", "352","353");
        Files.write(voice, "on\n".getBytes());
        for (int state : new int[]{1,0}) send.invoke(t,4,50,state);
        is("tap Siri", "352","349","350");
        for (int state : new int[]{1,3,100}) send.invoke(t,4,50,state);
        is("hold Columbus", "352","353");
        for (int state : new int[]{1,3,4,100}) send.invoke(t,4,50,state);
        is("longer hold Columbus", "352","353");
        for (int state : new int[]{1,0}) send.invoke(t,13,50,state);
        is("panel voice unchanged", "352","353");
        send.invoke(t,4,50,1);
        p.setConnectionState(2);
        send.invoke(t,4,50,0);
        is("phone dropped", "352","353");
        for (int state : new int[]{1,3,100}) send.invoke(t,4,50,state);
        is("disconnected hold unchanged", "352","349","350");
        p.setConnectionState(3);
        // Deliver the timer events K3343 schedules for a physical wheel press.
        int holdTimer = 4 * 256 + 50;
        t.updateKey2(4,50,1,0,1);
        t.updateKey2(4,50,0,0,1);
        is("waiting for multipress", "352");
        timer(100300);
        is("tap timeout requests Siri", "349","350");
        t.updateKey2(4,50,1,0,1);
        timer(100300);
        timer(holdTimer);
        t.updateKey2(4,50,0,0,1);
        is("hold timer gives Columbus", "352","353");
        t.updateKey2(4,50,1,0,1);
        t.updateKey2(4,50,0,0,1);
        timer(100300);
        is("tap after hold", "352","349","350");
        t.updateKey2(4,50,1,0,1);
        t.updateKey2(4,50,0,0,1);
        t.updateKey2(4,50,2,0,1);
        t.updateKey2(4,50,0,0,1);
        timer(100300);
        is("factory double press", "352","351");
        Files.delete(voice);
        for (int[] k : new int[][]{{15, 282, 281}, {78, 320, 319}, {6, 303, 304}}) { tap(k[0]); is("other buttons", "" + k[1], "" + k[2]); }
        // the phone answers a request by taking the screen: the factory's own code then shows CarPlay
        CarPlayModeHandling modes = (CarPlayModeHandling) TestWheelKeys.un.allocateInstance(CarPlayModeHandling.class); TestWheelKeys.fill(modes);
        TestWheelKeys.put(modes, "target", target); TestWheelKeys.put(modes, "properties", p);
        p.setCurrentScreenSource(1); p.setCanvasVisible(false);
        Resource r = new Resource(); r.resourceID = DSICarplay.RESOURCE_MAIN_SCREEN; r.owner = DSICarplay.RESOURCEOWNER_DEVICE;
        modes.handleModeChanges(new Resource[]{r}, new AppState[0]); is("the phone takes the screen", "6100008");
        System.out.println("PASS CarPlay buttons: " + n + " checks");
    }
}
