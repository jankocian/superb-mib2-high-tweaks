package de.vw.mib.asl.internal.system.input;

import java.lang.management.ManagementFactory;
import java.lang.reflect.Proxy;
import java.util.Random;
import de.vw.mib.asl.framework.api.dsiproxy.DSIProxy;
import de.vw.mib.graphics.Graphics3D;
import de.vw.mib.graphics.Rectangle;
import de.vw.mib.input.devices.TouchInputDeviceListener;
import de.vw.mib.widgets.internal.ServiceManager;
import de.vw.mib.widgets.ui.AbstractWidgetUI;
import org.dsi.ifc.keypanel.DSIKeyPanel;

public class TestSmooth {
    static Rectangle actual;
    static final Rectangle screen = new Rectangle(3, 5, 800, 480);
    static <T> T stub(Class<T> type) {
        return type.cast(Proxy.newProxyInstance(type.getClassLoader(), new Class[]{type}, (proxy,m,a) -> {
            switch (m.getName()) {
                case "getService": return stub(DSIKeyPanel.class);
                case "getScissor": ((Rectangle)a[0]).setBounds(screen); break;
                case "setScissor": actual = (Rectangle)a[0]; break;
            }
            if (m.getReturnType()==boolean.class) return false;
            if (m.getReturnType().isInterface()) return stub(m.getReturnType());
            return null;
        }));
    }
    static class Listener implements TouchInputDeviceListener {
        int calls;
        public int getType() { return TYPE_TOUCH_DEVICE; }
        public void updateTouchInput(int a,int b,int c,int d,int e,int f,int g) {
            if (a!=1 || b!=2 || c!=3 || d!=4 || e!=5 || f!=6 || g!=7) throw new AssertionError();
            calls++;
        }
    }
    static class Widget extends AbstractWidgetUI {
        public void paint(Graphics3D g, de.vw.mib.widgets.models.ViewModel v,
                          de.vw.mib.widgets.models.WidgetModel m, Rectangle a, Rectangle b, float f) {}
        void clip(Graphics3D g, Rectangle dirty, Rectangle bounds, Rectangle offset) {
            enableClipping(g,dirty,bounds,offset);
        }
    }
    static void send(TouchInputDeviceImpl device) {
        device.updateTouchInput(1,2,3,4,5,6,7);
    }
    public static void main(String[] args) {
        TouchInputDeviceImpl device = new TouchInputDeviceImpl(stub(DSIProxy.class));
        Listener a = new Listener(), b = new Listener();
        send(device);
        device.addInputDeviceListener(a);
        device.addInputDeviceListener(a);
        send(device);
        device.addInputDeviceListener(b);
        send(device);
        device.removeInputDeviceListener(a);
        send(device);
        device.removeInputDeviceListener(b);
        send(device);
        if (a.calls!=2 || b.calls!=2) throw new AssertionError("listener registration");
        device.addInputDeviceListener(b);
        ServiceManager.configurationManager = stub(de.vw.mib.configuration.ConfigurationManager.class);
        ServiceManager.loggerFactory = stub(de.vw.mib.log4mib.LoggerFactory.class);
        Widget widget = new Widget();
        Graphics3D g = stub(Graphics3D.class);
        Random r = new Random(3343);
        boolean drm = System.getProperty("de.vw.mib.widgets.dirtyregions") != null;
        for (int i=0;i<20000;i++) {
            Rectangle dirty = new Rectangle(r.nextInt(), r.nextInt(), r.nextInt(), r.nextInt());
            Rectangle bounds = new Rectangle(r.nextInt(), r.nextInt(), r.nextInt(), r.nextInt());
            Rectangle offset = new Rectangle(r.nextInt(), r.nextInt(), 0, 0);
            if (i%2==0) {
                dirty.setBounds(12, 12, 456, 385);
                bounds.setBounds(i%825-20, i%494-10, i%410, i%320);
                offset.setBounds(7, 18, 0, 0);
            }
            Rectangle want = (drm ? dirty : screen).intersection(new Rectangle(bounds.x+offset.x,
                bounds.y+offset.y,bounds.width,bounds.height));
            actual = null;
            widget.clip(g,dirty,bounds,offset);
            if (!want.equals(actual)) throw new AssertionError("scissor "+i+" "+want+" vs "+actual);
            send(device);
        }
        var bean = (com.sun.management.ThreadMXBean) ManagementFactory.getThreadMXBean();
        long tid = Thread.currentThread().getId();
        long start = bean.getThreadAllocatedBytes(tid);
        for (int i=0;i<50000;i++) send(device);
        long mid = bean.getThreadAllocatedBytes(tid);
        for (int i=0;i<50000;i++) widget.clip(g,screen,screen,screen);
        long end = bean.getThreadAllocatedBytes(tid);
        if (b.calls!=70002) throw new AssertionError("touch delivery");
        System.out.printf("PASS touch and clipping, dirty regions %s. Host bytes/call touch %.1f clip %.1f%n",
            drm, (mid-start)/50000.0, (end-mid)/50000.0);
    }
}
