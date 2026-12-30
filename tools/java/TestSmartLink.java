package com.wlcp.hmi;

import java.io.File;
import java.nio.file.Files;
import static com.wlcp.hmi.TestWl.*;

public class TestSmartLink {
    public static void main(String[] args) throws Exception {
        Class.forName("generated.de.vw.mib.sm.HapticSmartphoneintegrationDynStateActivity", false,
                      TestSmartLink.class.getClassLoader());
        WlRuntime.userOpen(); // no runtime attached
        Env e = new Env();
        File dir = new File(e.dir, "ramdisk/wlcp");
        File request = new File(dir, "bt-reopen");
        File receiver = new File(dir, "receiver-state");
        e.rt.attach(false);
        e.step();
        for (String flag : new String[]{"ENABLED", "BT_CLIENT_ON"}) new File(e.dir, "persist/" + flag).createNewFile();
        Files.write(receiver.toPath(), "v=1\nstate=yielded\n".getBytes());
        e.rt.queueOpen();
        e.step();
        check(!request.exists(), "receiver yielded");
        Files.write(receiver.toPath(), "v=1\nstate=listening\n".getBytes());
        e.step();
        check(!request.exists(), "no delayed attempt");
        e.rt.queueOpen();
        e.rt.queueOpen();
        e.step();
        check(e.read(request).equals("v=1\n"), "one reopen");
        Files.delete(request.toPath());
        e.step();
        check(!request.exists(), "no repeat");
        String recovery = "v=1\nts_ms=32\npage=1\n";
        Files.write(request.toPath(), recovery.getBytes());
        e.rt.queueOpen();
        e.step();
        check(e.read(request).equals(recovery), "preserve receiver request");
        Files.delete(request.toPath());
        e.rt.queueOpen();
        e.port.listener.before(SIL, 0, ID_STATE, new Object[]{3, 1, 4, 1});
        e.step();
        check(!request.exists(), "native connection wins");
        e.rt.detach();
        e.udp.close();

        Env offered = new Env();
        offered.rt.attach(false);
        offered.writeSession(OFFER);
        offered.step();
        offered.rt.queueOpen();
        offered.step();
        check(offered.read(offered.request).contains("req=connect\nid=s1"), "connect offered device");
        Files.delete(offered.request.toPath());
        offered.writeSession(UP);
        offered.step();
        offered.rt.queueOpen();
        offered.step();
        check(!offered.request.exists(), "live session unchanged");
        java.lang.reflect.Field last = WlRuntime.class.getDeclaredField("lastGood");
        last.setAccessible(true);
        Session first = (Session) last.get(offered.rt);
        offered.step();
        check(first != null && first == last.get(offered.rt), "reuse identical session");
        long modified = offered.session.lastModified();
        offered.writeSession(UP.replace("id=s1", "id=s2"));
        check(offered.session.setLastModified(modified), "restore timestamp");
        offered.step();
        check("s2".equals(((Session) last.get(offered.rt)).id), "same-length replacement with same timestamp");
        Files.delete(offered.session.toPath());
        offered.step();
        check(last.get(offered.rt) == null, "removed session forgotten");
        offered.writeSession(UP);
        offered.step();
        check("s1".equals(((Session) last.get(offered.rt)).id), "reconnected session");
        offered.rt.detach();
        offered.udp.close();
        System.out.println("PASS SmartLink");
    }
}
