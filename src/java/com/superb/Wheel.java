package com.superb;

import de.vw.mib.asl.api.carplay.ASLCarPlayFactory;
import de.vw.mib.asl.internal.carplay.common.CarPlayGlobalProperies;
import de.vw.mib.asl.internal.carplay.target.HsmTarget;
import de.vw.mib.asl.internal.system.AslTargetSystemKeyPanelHandling;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.lang.reflect.Field;
import org.dsi.ifc.carplay.DSICarplay;

/**
 * Gives the buttons of the 2021 steering wheel a function in the unit, and logs every wheel key to a RAM file.
 * Key 36 and 37 (car codes 0x02, 0x03) reach the screen software of K3343 by themselves but have no function there.
 * All other new codes arrive as 256 + car code, after wheelmem has opened the radio board's table.
 * Optional: the unit's own NAV, PHONE and MEDIA buttons open CarPlay's app while an iPhone is connected, see panel().
 * Optional: in "bap" menu mode the two arrows drive the cluster's CarPlay navigation page instead of the big screen,
 * by re-poking the overlay's own navigation focus (no new CAN frame); see arrows(). Off unless superb.sh wrote it.
 */
public final class Wheel {
    static String log = "/ramdisk/superb-wheel.log";
    static String buttons = "/mnt/persist/superb/buttons";   // superb.sh writes it; no file = the car's own buttons
    static String wmenu = "/mnt/persist/superb/wheelmenu";   // "bap" = arrows drive the cluster nav page; absent = big screen
    // org.dsi.ifc.androidauto2.Constants: NAVFOCUS_NATIVE = 1 (back to the previous page), NAVFOCUS_PROJECTED = 2 (nav page)
    private static final int NAVFOCUS_NATIVE = 1, NAVFOCUS_PROJECTED = 2;
    private static final int PANEL = 13, MEDIA = 1, PHONE = 3, NAV = 4;
    private static final int HOLD_MS = 1500;
    private static final long[] since = new long[5];   // by key: when it went down, 0 = not kept from the car
    private static boolean passOn;
    private static int left = 400;   // about 10 KB, then silent until the next start

    private Wheel() {
    }

    /** True = handled here, the factory code must not see the key. Never throws. */
    public static boolean key(AslTargetSystemKeyPanelHandling t, int keyboard, int key, int state) {
        if (keyboard == PANEL && (key == NAV || key == PHONE || key == MEDIA)) return !passOn && panel(t, key, state);
        if (keyboard != 4) return false;
        boolean ours = key == 36 || key == 37 || key >= 256;
        // log and act in separate guards, so a logging hiccup never skips the action
        if (state <= 2) { try { log(key, state); } catch (Throwable e) { } }
        if (ours && (state == 1 || state == 2)) {   // 2 = pressed again quickly
            try { run(t, key); } catch (Throwable e) { }   // a button without effect is all that may happen
        }
        return ours;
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
            int ui = key == PHONE ? DSICarplay.UI_PHONE : key == MEDIA ? DSICarplay.UI_MEDIA_NOWPLAYING : navApp();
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

    private static void run(AslTargetSystemKeyPanelHandling t, int key) {
        // "bap" menu mode: the two arrows move the cluster's CarPlay nav page, nothing new on the bus.
        if ((key == 36 || key == 37) && bapMode()) {
            if (key == 37) { clusterNav(false); return; }                  // Back: always reset the cluster to the trip view
            if (clusterGuiding()) { clusterNav(true); return; }            // Menu: show the CarPlay map while a route runs
            t.updateKey2(13, 78, 1, 0, 1); t.updateKey2(13, 78, 0, 0, 1);  // Menu, no route: the big-screen main menu
            return;
        }
        int k;   // the unit's own keys (keyboard 13), pressed and released at once, so its key lock and all else apply
        switch (key) {
            case 256 + 0x25:   // TOGGLE_STEERING_WHEEL_HEATER, as the climate popup does
                t.getServiceRegister().triggerObserver(0x400000F4);
                return;
            case 36:
                if (carplayActive()) {
                    t.getServiceRegister().triggerObserver(6100008, null);   // CARPLAY_TRIGGERED_CONTEXTSWITCH_TO_CARPLAY
                    return;
                }
                k = 78; break;                  // main menu
            case 37: k = 78; break;             // main menu
            // 256 + 0x0C (Assist) is left alone: it already toggles the driver-assist systems over its own bus path
            case 256 + 0x74: k = 4; break;      // navigation
            default: return;
        }
        t.updateKey2(13, k, 1, 0, 1);
        t.updateKey2(13, k, 0, 0, 1);
    }

    /** True only when the wheelmenu file is exactly "bap" (optionally one newline); anything else = off. */
    private static boolean bapMode() {
        try {
            if (!new File(wmenu).exists()) return false;
            byte[] b = new byte[8];
            FileInputStream in = new FileInputStream(wmenu);
            int n; try { n = in.read(b); } finally { in.close(); }
            boolean bap = n >= 3 && b[0] == 'b' && b[1] == 'a' && b[2] == 'p';
            return bap && (n == 3 || (n == 4 && b[3] == '\n'));   // reject "b", "bad", "carrier", "bap x", ...
        } catch (Throwable e) { return false; }
    }

    /** True while a CarPlay route is on the cluster (cpnav.CarPlayRoute.guiding() from nav.jar); false if nav.jar absent. */
    private static boolean clusterGuiding() {
        try {
            Object r = Class.forName("cpnav.CarPlayRoute").getMethod("guiding", new Class[0]).invoke(null, new Object[0]);
            return ((Boolean) r).booleanValue();
        } catch (Throwable e) { return false; }
    }

    /** show=true -> the cluster's nav page (PROJECTED); false -> back to the previous page (NATIVE). No-op without nav.jar. */
    private static void clusterNav(boolean show) {
        try {
            Class c = Class.forName("cpnav.CarPlayRoute");
            Field f = c.getDeclaredField("instance"); f.setAccessible(true);
            Object route = f.get(null);
            if (route == null) return;
            Object handler = get(route, "handler");   // the overlay's NavigationHandler
            handler.getClass().getMethod("navigationFocus", new Class[] {int.class})
                   .invoke(handler, new Object[] {new Integer(show ? NAVFOCUS_PROJECTED : NAVFOCUS_NATIVE)});
            write("cluster nav ".concat(show ? "show" : "back"));
        } catch (Throwable e) {
            // nav.jar not loaded or the field moved: the arrow simply does nothing in bap mode
        }
    }

    private static boolean carplayActive() {
        try {
            return ASLCarPlayFactory.getCarPlayApi().getServices().isCarPlayActive();
        } catch (Throwable e) {
            return false;   // no CarPlay service: the button opens the main menu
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
