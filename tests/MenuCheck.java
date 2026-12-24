import java.io.*;
import java.lang.reflect.*;
import java.util.*;
import de.audi.gem.parser.*;
import de.audi.gem.model.*;

/** Runs the unit's own green menu code (GEM.jar of K3343) on this computer.
 *  MenuCheck parse DIR          prints parser errors and every page below "superb*"
 *  MenuCheck run "SCRIPT ARG"   starts a menu entry the way key 0x0102 does */
public class MenuCheck {
    public static void main(String[] a) throws Exception {
        PrintStream out = System.out;
        if (a[0].equals("run")) {
            Class c = Class.forName("de.audi.gem.access.SystemAccessor");
            Constructor k = c.getDeclaredConstructors()[0]; k.setAccessible(true);
            Object o = k.newInstance(new Object[] {null});
            Runtime.getRuntime().exec("true").waitFor();   // load this computer's launcher before calling it QNX
            System.setProperty("os.name", "QNX");
            c.getMethod("storeString", int.class, long.class, String.class).invoke(o, 1, 0x0102L, a[1]);
            Thread.sleep(1500);
            return;
        }
        System.setOut(new PrintStream(new ByteArrayOutputStream()));
        ESDFileParser p = ESDFileParser.getInstance();
        int n = p.start(new File(a[1]));
        out.println("result " + n + " errors " + ScreenParser.errorCount + " screens " + p.runningScreenId);
        for (Object s : p.getScreens("main", new ArrayList())) {
            Field f = null; for (Class c = s.getClass(); f == null; c = c.getSuperclass()) try { f = c.getDeclaredField("screenName"); } catch (NoSuchFieldException e) { }
            f.setAccessible(true); String name = (String) f.get(s);
            if (!name.startsWith("superb")) continue;
            Field e = null; for (Field x : s.getClass().getDeclaredFields()) if (Collection.class.isAssignableFrom(x.getType())) e = x;
            e.setAccessible(true); Map<String, Integer> m = new TreeMap<>();
            for (Object w : (Collection) e.get(s)) m.merge(w.getClass().getSimpleName(), 1, Integer::sum);
            out.println("page " + name + " " + m);
        }
    }
}
