package cpnav;

import de.vw.mib.asl.framework.internal.startupv7r.model.AbstractWorkUnit;
import java.lang.reflect.Field;

/** Only used in fast.jar. The full navigation jar already calls tick from its route timer. */
public final class EarlyBoot implements Runnable {
    public static AbstractWorkUnit[] order(AbstractWorkUnit[] units) {
        FastStart.order(units);
        try {
            Thread t = new Thread(new EarlyBoot(), "Superb startup");
            t.setDaemon(true);
            t.start();
        } catch (Throwable ignored) { /* trial cannot be confirmed without completion */ }
        return units;
    }

    public void run() {
        try {
            Field done = Class.forName("de.vw.mib.asl.framework.internal.startupv7r.StartupServiceManager")
                    .getDeclaredField("startupDone");
            done.setAccessible(true);
            for (int i = 0; i < 90; i++) {
                Thread.sleep(2000);
                if (done.getBoolean(null)) {
                    FastStart.tick();
                    return;
                }
            }
        } catch (Throwable ignored) { /* preserve the one-start trial */ }
    }
}
