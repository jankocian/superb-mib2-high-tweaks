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

    private static String label(int type, TurnMap.Turn t) {
        if (type >= 28 && type <= 46) return "Kruh " + (type - 27) + ". vyjezd";
        if (type == 19) return "Kruh otocit";
        if (type == 11 && t.event == TurnMap.EV_UNKNOWN) return "Start";
        boolean left = t.side == TurnMap.SIDE_LEFT;
        switch (t.event) {
            case TurnMap.EV_TURN: return left ? "Vlevo" : "Vpravo";
            case TurnMap.EV_SLIGHT_TURN: return left ? "Mirne vlevo" : "Mirne vpravo";
            case TurnMap.EV_SHARP_TURN: return left ? "Ostre vlevo" : "Ostre vpravo";
            case TurnMap.EV_U_TURN: return "Otocit";
            case TurnMap.EV_OFF_RAMP: return left ? "Sjezd vlevo" : "Sjezd vpravo";
            case TurnMap.EV_ON_RAMP: return "Najezd";
            case TurnMap.EV_ROUNDABOUT_ENTER: return "Kruhovy objezd";
            case TurnMap.EV_ROUNDABOUT_EXIT: return "Vyjezd z kruhu";
            case TurnMap.EV_STRAIGHT: return "Rovne";
            case TurnMap.EV_DESTINATION: return "Cil";
            default: return "";
        }
    }

    static String line(RgState s, TurnMap.Turn t, TurnMap.Turn then) {
        String cue = label(s.manType, t);
        String road = s.nextRoad.trim();
        if (road.equalsIgnoreCase(s.road.trim())) road = "";
        if (s.exit.length() > 0 && t.event == TurnMap.EV_OFF_RAMP)
            cue = "Exit " + s.exit + (t.side == TurnMap.SIDE_LEFT ? " vlevo" : " vpravo");
        if (road.length() > 0) return cue.length() == 0 ? road : cue + " " + road;
        // A preview never inherits the current instruction's distance or pictogram.
        if (then != null && (s.manType == 0 || s.manType == 3 || s.manType == 5 || s.manType == 11))
            return "Pak " + label(s.thenType, then);
        return cue;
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
