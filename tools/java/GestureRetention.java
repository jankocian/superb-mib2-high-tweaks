// Host-only probe. Run in a fresh JVM for each K3343 overlay. See docs/LESSONS.md.
import de.vw.mib.asl.framework.api.framework.ASLFrameworkFactory;
import de.vw.mib.asl.framework.internal.framework.ServiceManager;
import de.vw.mib.asl.framework.internal.framework.api.impl.ASLFrameworkAPIImpl;
import de.vw.mib.asl.internal.system.AslTargetSystemKeyPanelHandling;
import de.vw.mib.osgi.MIBOsgi;
import de.vw.mib.osgi.internal.BundleInfo;
import java.lang.reflect.Field;
import java.lang.reflect.Proxy;
import java.util.List;
import org.osgi.framework.ServiceReference;

public final class GestureRetention {
    private static <T> T quiet(Class<T> type) {
        return type.cast(Proxy.newProxyInstance(type.getClassLoader(), new Class<?>[]{type},
            (proxy, method, args) -> method.getReturnType() == boolean.class ? Boolean.FALSE : null));
    }

    private static Field field(Class<?> owner, String name) throws Exception {
        Field f = owner.getDeclaredField(name);
        f.setAccessible(true);
        return f;
    }

    public static void main(String[] args) throws Exception {
        MIBOsgi.logger = quiet(de.vw.mib.log4mib.Logger.class);
        MIBOsgi.monitor = quiet(de.vw.mib.osgi.MIBOsgiMonitor.class);
        BundleInfo bundle = new BundleInfo(1, "probe", "probe");
        String name = "de.vw.mib.input.InputManager";
        bundle.registerService(name, new Object(), null);
        ServiceReference ref = bundle.getServiceReference(name);
        if (ref == null) throw new AssertionError("Missing test service");
        List<?> uses = (List<?>) field(BundleInfo.class, "servicesInUse").get(bundle);
        field(ServiceManager.class, "bundleContext").set(null, bundle);
        field(ASLFrameworkFactory.class, "frameworkApiInstance").set(null, new ASLFrameworkAPIImpl());

        // Skip hardware startup. The manager-present path touches no instance fields.
        Class<?> allocator = Class.forName("sun.misc.Unsafe");
        Class<AslTargetSystemKeyPanelHandling> type = AslTargetSystemKeyPanelHandling.class;
        AslTargetSystemKeyPanelHandling handler = type.cast(allocator.getMethod("allocateInstance",
            Class.class).invoke(field(allocator, "theUnsafe").get(null), type));
        System.out.println(type.getProtectionDomain().getCodeSource().getLocation());
        // An existing consumer must still own its reference after the replay.
        if (bundle.getService(ref) == null) throw new AssertionError();
        int before = uses.size();
        for (int i = 0; i < 100000; i++) {
            handler.updateGesture2(0, 0, 0, false, 0, 0, 0, 0, 0, 0);
        }
        System.out.println("100000 callbacks, added entries = " + (uses.size() - before));
        if (args.length > 0 && (uses.size() - before != Integer.parseInt(args[0])
                || !bundle.ungetService(ref))) throw new AssertionError("Unexpected retention");
        // Independent control using a fresh bundle, without modifying the handler.
        BundleInfo control = new BundleInfo(2, "control", "control");
        for (int i = 0; i < 100000; i++) {
            if (control.getService(ref) == null || !control.ungetService(ref))
                throw new AssertionError("Unbalanced control");
        }
        List<?> balanced = (List<?>) field(BundleInfo.class, "servicesInUse").get(control);
        System.out.println("100000 balanced lookups, entries = " + balanced.size());
    }
}
