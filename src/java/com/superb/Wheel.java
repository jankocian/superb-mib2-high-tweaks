package com.superb;

import de.vw.mib.asl.api.carplay.ASLCarPlayFactory;
import de.vw.mib.asl.internal.carplay.common.CarPlayGlobalProperies;
import de.vw.mib.asl.internal.carplay.target.HsmTarget;
import de.vw.mib.asl.internal.system.AslTargetSystemKeyPanelHandling;
import de.vw.mib.asl.internal.system.keypanel.lock.KeyLockService;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.lang.reflect.Field;
import org.dsi.ifc.carplay.DSICarplay;

/**
 * Logs steering-wheel keys to RAM. Keys 36 and 37 (car codes 0x02 and 0x03) arrive
 * on K3343 without remapping. The extended codes arrive as 256 + car code after
 * wheelmem opens the radio board's table.
 * In "bap" mode the arrows show or hide the CarPlay route on the cluster.
 * The unit's physical NAV, PHONE and MEDIA buttons are handled separately by panel().
 */
public final class Wheel {
    static String log = "/ramdisk/superb-wheel.log";
    static String buttons = "/mnt/persist/superb/buttons";
    static String shortcut = "/mnt/persist/superb/shortcut";
    static String wmenu = "/mnt/persist/superb/wheelmenu";
    private static final boolean HEATING_ENABLED = true;
    private static final int PANEL = 13, MEDIA = 1, PHONE = 3, NAV = 4;
    private static final int HOLD_MS = 1500;
    private static final long[] since = new long[5];   // by key: when it went down, 0 = not kept from the car
    private static boolean passOn;
    private static int left = 400;   // about 10 KB, then silent until the next start

    private static volatile long heatPress;
    private static int selectedHeat = -1;

    // Called after K3343 updates the climate display. A key press is not a state.
    public static boolean heatFeedback(boolean selected, int validity) {
        if (validity != 1) {
            selectedHeat = -1;
            heatPress = 0;
            return false;
        }
        int next = selected ? 1 : 0;
        if (next == selectedHeat) return false;
        selectedHeat = next;
        long pressed = heatPress;
        heatPress = 0;
        long age = System.currentTimeMillis() - pressed;
        if (pressed == 0 || age < 0 || age > 2500) return false;
        try { write(selected ? "wheel heat selected" : "wheel heat off"); } catch (Exception ignored) { }
        return true;
    }

    private Wheel() {
    }

    /** True = handled here, the factory code must not see the key. Never throws. */
    static String voice = "/mnt/persist/superb/voice";
    private static boolean swapVoice;

    // After K3343 classifies the gesture. Keep the original down, touch filter,
    // multipress detection and key lock. Only the wheel uses keyboard 4.
    public static boolean voice(KeyLockService lock, int keyboard, int key, int state) {
        if (key != 50 || keyboard != 4) return false;
        if (state == 1) {
            swapVoice = enabled(voice, "on") && carplayActive();
            return false;
        }
        if (!swapVoice) return false;
        if (state == 3 || state == 4) return true; // hold and ultra-hold thresholds
        swapVoice = false;
        if (state == 100) {
            lock.processKeyEvent(4, 50, 0); // held, send normal Columbus release
            return true;
        }
        if (state != 0 || !carplayActive()) return false;
        lock.processKeyEvent(4, 50, 3);     // request factory CarPlay speech
        lock.processKeyEvent(4, 50, 100);   // release the Siri button
        return true;
    }

    public static boolean key(AslTargetSystemKeyPanelHandling t, int keyboard, int key, int state) {
        if (keyboard == PANEL && (key == NAV || key == PHONE || key == MEDIA)) return !passOn && panel(t, key, state);
        if (keyboard != 4) return false;
        // Keep logging independent of the action, including for keys handled by the factory.
        if (state <= 2) { try { log(key, state); } catch (Throwable e) { } }
        boolean heat = HEATING_ENABLED && key == 256 + 0x25;
        boolean arrow = (key == 36 || key == 37) && enabled(wmenu, "bap");
        boolean resume = key == 256 + 0x74 && enabled(shortcut, "on");
        if (state == 1 || state == 2) {   // 2 = pressed again quickly
            try {
                if (heat) {
                    heatPress = System.currentTimeMillis();
                    t.getServiceRegister().triggerObserver(0x400000F4);
                }
                else if (arrow) clusterNav(key == 36);
                else if (resume) {
                    if (carplayActive()) open(t, 0);
                    else Class.forName("com.wlcp.hmi.WlRuntime").getMethod("userOpen", new Class[0]).invoke(null, new Object[0]);
                }
            } catch (Throwable e) { }
        }
        return heat || arrow || resume;
    }

    /**
     * Short press: the iPhone is asked for the app, as the factory does for calls (dio_manager: 2 mobilephone:, 3 maps:,
     * 5 nowplaying:, 0 = CarPlay as it was left). When the phone takes the screen, the factory shows CarPlay by itself.
     * Held, or anything unexpected: the car's own press, then its release.
     */
    private static boolean panel(AslTargetSystemKeyPanelHandling t, int key, int state) {
        try {
            if (state == 1 || state == 2) {
                since[key] = 0;
                if (navApp() < 0 || !carplayActive()) return false;
                since[key] = System.currentTimeMillis();
                return true;
            }
            if (state != 0 || since[key] == 0) return false;
            long held = System.currentTimeMillis() - since[key];
            since[key] = 0;
            if (held >= 0 && held < HOLD_MS && open(t, key)) return true;
            passOn = true;
            try { t.updateKey2(PANEL, key, 1, 0, 1); } finally { passOn = false; }
        } catch (Throwable e) {
            // the car's own button
        }
        return false;
    }

    private static boolean open(AslTargetSystemKeyPanelHandling t, int key) {
        try {
            int ui = key == 0 ? 0 : key == PHONE ? DSICarplay.UI_PHONE : key == MEDIA ? DSICarplay.UI_MEDIA_NOWPLAYING : navApp();
            CarPlayGlobalProperies p = (CarPlayGlobalProperies) get(ASLCarPlayFactory.getCarPlayApi().getServices(), "properties");
            ((HsmTarget) get(p, "target")).getDSICarPlay().requestUI(ui);
            // the phone has the screen already, so no change will come that makes the factory do this
            if (p.getCurrentScreenSource() == DSICarplay.RESOURCEOWNER_DEVICE && !p.isCanvasVisible())
                t.getServiceRegister().triggerObserver(6100008, null);
            write("panel button ".concat(String.valueOf(key)).concat(" -> CarPlay ").concat(String.valueOf(ui)));
            return true;
        } catch (Throwable e) {
            return false;
        }
    }

    private static Object get(Object owner, String field) throws Exception {
        Field f = owner.getClass().getDeclaredField(field);
        f.setAccessible(true);
        return f.get(owner);
    }

    /** What NAV opens: 3 = maps, 0 = CarPlay as it was left, -1 = the option is off. */
    private static int navApp() throws Exception {
        if (!new File(buttons).exists()) return -1;
        FileInputStream in = new FileInputStream(buttons);
        try {
            int c = in.read();
            return c == '3' || c == '0' ? c - '0' : -1;
        } finally { in.close(); }
    }

    /** True only when the wheelmenu file is exactly "bap" (optionally one newline); anything else = off. */
    private static boolean enabled(String path, String value) {
        try {
            if (!new File(path).exists()) return false;
            byte[] b = new byte[8];
            FileInputStream in = new FileInputStream(path);
            int n; try { n = in.read(b); } finally { in.close(); }
            if (n <= 0) return false;
            String mode = new String(b, 0, n, "UTF-8");
            return value.equals(mode) || value.concat("\n").equals(mode);
        } catch (Throwable e) { return false; }
    }

    /** The route tracker owns cluster visibility. The wheel jar can also run by itself. */
    private static void clusterNav(boolean show) {
        try {
            Class.forName("cpnav.RouteTracker").getMethod("setClusterVisible", new Class[] {boolean.class})
                 .invoke(null, new Object[] {show ? Boolean.TRUE : Boolean.FALSE});
            write("cluster nav ".concat(show ? "show" : "back"));
        } catch (Throwable e) {
            // The route tracker is optional.
        }
    }

    private static boolean carplayActive() {
        try {
            return ASLCarPlayFactory.getCarPlayApi().getServices().isCarPlayActive();
        } catch (Throwable e) {
            return false;
        }
    }

    private static void log(int key, int state) throws Exception {
        write(name(key).concat(state == 0 ? " up" : " down"));
    }

    private static synchronized void write(String line) throws Exception {
        if (left <= 0) return;
        left--;
        FileOutputStream out = new FileOutputStream(log, true);
        try { out.write(line.concat("\n").getBytes()); } finally { out.close(); }
    }

    static String name(int key) {
        switch (key) {
            case 36: return "Menu/OK (0x2)";
            case 37: return "Back (0x3)";
            case 256 + 0x0C: return "Assist (0xc, left to the car)";
            case 256 + 0x25: return "Heating (0x25)";
            case 256 + 0x74: return "Travel Assist (0x74)";
            // concat, not +: the unit's class library is Java 1.2 and has no StringBuilder
            default: return key >= 256 ? "new button 0x".concat(Integer.toHexString(key - 256)) : "known key ".concat(String.valueOf(key));
        }
    }
}
