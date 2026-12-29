package cpnav;

import java.io.FileOutputStream;

/** Shared by the cable and Wi-Fi readers, after matching the phone's maneuver index. */
final class ManeuverInfo {
    private ManeuverInfo() {}

    static TurnMap.Turn map(int type, boolean lht, int angle) {
        TurnMap.Turn t = TurnMap.map(type, lht, angle);
        // An ordinal isn't an angle. Otherwise NavTurn invents evenly spaced exits.
        if (t.number > 0 && t.angle == 0) return TurnMap.map(6, lht, 1000);
        // Depart with no bearing is drawn as "straight" by the stock handler.
        if (t.event == TurnMap.EV_DEPART) return TurnMap.none();
        return t;
    }

    private static final int WIDTH = 16;

    // One item only. Preserve complete words when possible, and never cut a surrogate pair.
    static String compact(String raw) {
        String value = raw.trim();
        int words = 1, last = -1;
        for (int i = 0; i < value.length() && i <= WIDTH; i++) {
            if (value.charAt(i) == ' ') {
                if (++words > 3 || i == WIDTH) return value.substring(0, i).trim();
                last = i;
            }
        }
        if (value.length() <= WIDTH) return value;
        if (last > 0) return value.substring(0, last);
        int end = WIDTH - 1;
        char c = value.charAt(end - 1);
        if (c >= 0xd800 && c <= 0xdbff) end--;
        return value.substring(0, end) + "…";
    }

    static String line(RgState s) {
        if (s.manType >= 28 && s.manType <= 46) return (s.manType - 27) + ". výjezd";
        if (s.exit.trim().length() > 0) return compact(s.exit);
        String road = s.nextRoad.trim();
        return road.equalsIgnoreCase(s.road.trim()) ? "" : compact(road);
    }

    // Last 24 changes in volatile RAM. No street names, coordinates or phone identifiers.
    static String path = "/ramdisk/superb-turns.log";
    private static String history = "";
    private static String last = "";
    static void record(RgState s, TurnMap.Turn t) {
        try {
            String row = (s.pid == 0 ? "0" : s.pid > 0 ? "1" : "-1") + " " + s.state + " "
                + s.manIndex + " " + s.manType + " " + s.angle + " " + s.side + " " + s.thenType
                + " " + (s.nextRoad.length() == 0 ? 0 : s.nextRoad.equalsIgnoreCase(s.road) ? 1 : 2)
                + " " + t.event + " " + t.side + " " + t.angle;
            if (row.equals(last)) return;
            last = row;
            history = history + row + "\n";
            int lines = 0;
            for (int i = history.length() - 1; i >= 0; i--) {
                if (history.charAt(i) == '\n' && ++lines > 24) {
                    history = history.substring(i + 1);
                    break;
                }
            }
            FileOutputStream out = new FileOutputStream(path);
            try { out.write(history.getBytes("UTF-8")); } finally { out.close(); }
        } catch (Exception ignored) { /* Guidance must work without the log. */ }
    }
}
