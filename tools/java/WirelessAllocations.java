package com.wlcp.hmi;

import com.sun.management.ThreadMXBean;
import java.lang.management.ManagementFactory;
import java.net.DatagramPacket;
import java.nio.file.Path;
import org.dsi.ifc.carplay.TouchEvent;

/** Host-only allocation probe. Run with the selected wireless.jar first on the class path. */
public final class WirelessAllocations {
    private static volatile int received;

    private static long bytes(ThreadMXBean bean) {
        return bean.getThreadAllocatedBytes(Thread.currentThread().getId());
    }

    private static void poll(TestWl.Env e, int iterations) {
        // airplayd rewrites the same session periodically. Refresh only between measured blocks.
        for (int i = 0; i < iterations; i += 20) {
            e.session.setLastModified(System.currentTimeMillis() - 1000L * (1 + (i / 20) % 7));
            for (int j = 0; j < 20 && i + j < iterations; j++) e.step();
        }
    }

    private static void moves(TestCp.Env e, TouchEvent[] event, int iterations) {
        for (int i = 0; i < iterations; i++) {
            e.standIn().postTouchEvent(1, 1, event);
            e.cpr.fast(null, e.now);
        }
    }

    public static void main(String[] args) throws Exception {
        Path root = Path.of(System.getProperty("java.io.tmpdir")).toAbsolutePath();
        ThreadMXBean bean = (ThreadMXBean) ManagementFactory.getThreadMXBean();
        if (!bean.isThreadAllocatedMemorySupported()) throw new UnsupportedOperationException("thread allocation tracking unavailable");
        bean.setThreadAllocatedMemoryEnabled(true);
        TestWl.Env wl = null;
        TestCp.Env cp = null;
        Thread receiver = null;
        try {
            wl = new TestWl.Env();
            if (!wl.dir.toPath().startsWith(root)) throw new AssertionError("WL temp directory outside scratch");
            wl.rt.attach(false);
            wl.writeSession(TestWl.UP);
            wl.step();
            if (wl.rt.stateCode() != WlState.CONNECTED) throw new AssertionError("WL session not connected");
            cp = TestCp.started(TestCp.UP_B);
            if (!cp.dir.toPath().startsWith(root)) throw new AssertionError("CP temp directory outside scratch");
            cp.standIn().postTouchEvent(1, 1, new TouchEvent[] {new TouchEvent(10, 20)});
            cp.cpr.fast(null, cp.now);
            cp.cmds();
            final TestCp.Env target = cp;
            receiver = new Thread(() -> {
                try {
                    while (!target.airplayd.isClosed()) {
                        DatagramPacket p = new DatagramPacket(new byte[128], 128);
                        target.airplayd.receive(p);
                        received++;
                    }
                } catch (java.net.SocketException ignored) {
                    // Closed by the benchmark owner.
                } catch (Exception ex) {
                    throw new RuntimeException(ex);
                }
            }, "bench-loopback-receiver");
            cp.airplayd.setSoTimeout(0);
            receiver.start();
            TouchEvent[] event = {new TouchEvent(15, 25)};
            poll(wl, 2000);
            moves(cp, event, 2000);
            int n = 10000;
            long before = bytes(bean);
            poll(wl, n);
            long pollBytes = bytes(bean) - before;
            before = bytes(bean);
            moves(cp, event, n);
            long moveBytes = bytes(bean) - before;
            long deadline = System.nanoTime() + 5_000_000_000L;
            while (received < n + 2000 && System.nanoTime() < deadline) Thread.yield();
            if (wl.rt.stateCode() != WlState.CONNECTED || cp.cpr.inputs() < n)
                throw new AssertionError("active session or command drain lost");
            if (received != n + 2000) throw new AssertionError("loopback sends: " + received);
            System.out.printf("poll: %,d bytes / %,d calls = %.1f B/call%n", pollBytes, n, (double) pollBytes / n);
            System.out.printf("touch move + fast drain: %,d bytes / %,d calls = %.1f B/call%n", moveBytes, n, (double) moveBytes / n);
            System.out.printf("loopback datagrams observed before close: %,d%n", received);
        } finally {
            if (cp != null) cp.airplayd.close();
            if (receiver != null) receiver.join();
            if (wl != null) { wl.rt.detach(); wl.udp.close(); }
            if (cp != null) cp.rt.detach();
        }
    }
}
