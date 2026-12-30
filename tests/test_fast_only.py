"""Start real K3343 startup list with fast.jar and without CarPlayRoute's timer."""
import pathlib, subprocess, sys, tempfile, zipfile

jar = pathlib.Path(sys.argv[1]).resolve()/'superb/jars/fast.jar'
fw = pathlib.Path('firmware/x/lsd-k3343.jar').resolve()
conf = pathlib.Path('build/nav-1710/fw/configurationmanager.res').resolve()
tests = pathlib.Path('build/nav-1710/out/test').resolve()
with tempfile.TemporaryDirectory() as tmp:
    root = pathlib.Path(tmp)
    old = b'/mnt/persist/superb/fast_start'
    new = b'./'+b'x'*(len(old)-2)
    with zipfile.ZipFile(jar) as j:
        assert 'cpnav/CarPlayRoute.class' not in j.namelist()
        for name in ('cpnav/FastStart.class','cpnav/StartOrderCheck.class'):
            data=j.read(name) if name in j.namelist() else (tests/name).read_bytes()
            assert old in data
            (root/name).parent.mkdir(exist_ok=True)
            (root/name).write_bytes(data.replace(old,new))
    (root/'Trial.java').write_text("""
import java.lang.reflect.*;
import java.nio.file.*;
public class Trial {
    static Object call(String name,Class type,Object arg) throws Exception {
        Method m = Class.forName("cpnav.StartOrderCheck").getDeclaredMethod(name,type);
        m.setAccessible(true);return m.invoke(null,arg);
    }
    public static void main(String[] args) throws Exception {
        call("read",String.class,args[0]);
        Class factory=Class.forName("de.vw.mib.asl.framework.api.startupv7r.ASLStartupv7rFactory");
        Method fake=Class.forName("cpnav.ClusterCheck").getDeclaredMethod("fake",Class.class,java.util.Map.class);
        fake.setAccessible(true);
        for(Field f:factory.getDeclaredFields()) if(f.getType().isInterface()){
            f.setAccessible(true);f.set(null,fake.invoke(null,f.getType(),null));
        }
        String order=(String)call("start",String.class,"try 1 0");
        Path state=Paths.get(args[1]);
        if(!order.contains("37 47 38") || !Files.readString(state).trim().equals("tried 1 0"))throw new Error(order);
        Thread.sleep(2300);
        if(!Files.readString(state).trim().equals("tried 1 0"))throw new Error("premature completion");
        call("done",boolean.class,true);
        Thread.sleep(2500);
        if(!Files.readString(state).trim().equals("finished 1 0"))throw new Error("no completion");
        System.out.println("PASS standalone start order and completion without navigation");
    }
}
""")
    subprocess.run(['java','-Xverify:all','-cp',f'.:{jar}:{fw}:{tests}','Trial.java',str(conf),new.decode()],cwd=root,check=True)
