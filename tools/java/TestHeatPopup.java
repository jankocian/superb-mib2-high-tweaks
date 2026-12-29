import java.lang.reflect.*;
import de.vw.mib.asl.ASLPropertyManager;
import de.vw.mib.asl.framework.internal.framework.ServiceManager;
import de.vw.mib.asl.internal.car.climate.ClimateMainController;
import de.vw.mib.asl.internal.car.climate.HsmTargetCarClimate;
import generated.de.vw.mib.view.internal.script.CommonScript;
import org.dsi.ifc.caraircondition.AirconSteeringWheelHeater;

/** Exercise K3343 heater feedback and popup visibility without starting the HMI. */
public class TestHeatPopup extends HsmTargetCarClimate {
    static Boolean displayed;
    static int popups;
    private boolean expectedHeating;
    TestHeatPopup() throws Exception { super(null, null); }

    @Override
    public void sendHMIEvent(int event) {
        if (event != 569 || !Boolean.valueOf(expectedHeating).equals(displayed)) {
            throw new AssertionError("Unexpected event " + event + " with property 299 at "
                    + displayed + ", expected event 569 after publishing " + expectedHeating);
        }
        popups++;
    }

    private void checkCallback(String scenario, boolean heating, int expectedPopups) {
        AirconSteeringWheelHeater state = new AirconSteeringWheelHeater();
        state.heating = heating;
        expectedHeating = heating;
        displayed = null;
        int before = popups;
        dsiCarAirConditionUpdateAirconSteeringWheelHeater(state, 1);
        int emitted = popups - before;
        if (!Boolean.valueOf(heating).equals(displayed) || emitted != expectedPopups) {
            throw new AssertionError(scenario + ": property 299 was " + displayed
                    + " and emitted " + emitted + " popup(s), expected "
                    + heating + " and " + expectedPopups);
        }
    }

    private static void checkSteeringVisibility() {
        StringBuilder failures = new StringBuilder();
        for (int combination = 0; combination < 32; combination++) {
            int side = combination & 1;
            boolean left = (combination & 2) != 0;
            boolean right = (combination & 4) != 0;
            boolean heaterAvailable = (combination & 8) != 0;
            boolean couplingAvailable = (combination & 16) != 0;
            CommonScript.runScriptPoInfoClimateSeatheaterVentilationSteeringWheelHeatingVisibleDeclarationPoInfoClimateSeatheaterVentilationSteeringWheelHeatingVisibleBehavior(
                    side, left, right, heaterAvailable, couplingAvailable);
            boolean actual = CommonScript.getBooleanToOut(0);
            boolean expected = heaterAvailable && (side == 0 ? left : right);
            if (actual != expected) {
                failures.append("\nside=").append(side).append(", left=").append(left)
                        .append(", right=").append(right).append(", heaterAvailable=").append(heaterAvailable)
                        .append(", couplingAvailable=").append(couplingAvailable)
                        .append(", actual=").append(actual).append(", expected=").append(expected);
            }
        }
        if (failures.length() != 0) {
            throw new AssertionError("Steering wheel heater visibility mismatches:" + failures);
        }
    }

    public static void main(String[] args) throws Exception {
        Field u = Class.forName("sun.misc.Unsafe").getDeclaredField("theUnsafe");
        u.setAccessible(true);
        sun.misc.Unsafe unsafe = (sun.misc.Unsafe) u.get(null);
        TestHeatPopup target = (TestHeatPopup) unsafe.allocateInstance(TestHeatPopup.class);
        ClimateMainController controller = (ClimateMainController) unsafe.allocateInstance(ClimateMainController.class);
        controller.currentSteeringWheelHeater = new AirconSteeringWheelHeater();
        Field main = HsmTargetCarClimate.class.getDeclaredField("mainController");
        main.setAccessible(true);
        main.set(target, controller);
        ServiceManager.aslPropertyManager = (ASLPropertyManager) Proxy.newProxyInstance(
            TestHeatPopup.class.getClassLoader(), new Class[]{ASLPropertyManager.class}, (p,m,x) -> {
                if (m.getName().equals("valueChangedBoolean") && x[0].equals(299)) displayed = (Boolean)x[1];
                return null;
            });
        Field press = com.superb.Wheel.class.getDeclaredField("heatPress");
        press.setAccessible(true);
        Field climatePopupOn = HsmTargetCarClimate.class.getDeclaredField("climatePopupOn");
        climatePopupOn.setAccessible(true);

        controller.seatHeaterPopupAllowed = true;
        target.checkCallback("Initial OFF", false, 0);
        press.setLong(null, System.currentTimeMillis());
        target.checkCallback("Fresh press turns heater ON", true, 1);
        press.setLong(null, System.currentTimeMillis());
        target.checkCallback("Duplicate ON with pending press", true, 0);
        press.setLong(null, System.currentTimeMillis());
        target.checkCallback("Fresh press turns heater OFF", false, 1);

        press.setLong(null, System.currentTimeMillis() - 10_000);
        target.checkCallback("Expired press", true, 0);
        target.checkCallback("Unrelated state change without a press", false, 0);

        climatePopupOn.setBoolean(target, true);
        press.setLong(null, System.currentTimeMillis());
        target.checkCallback("Climate popup already open", true, 0);
        climatePopupOn.setBoolean(target, false);

        controller.seatHeaterPopupAllowed = false;
        press.setLong(null, System.currentTimeMillis());
        target.checkCallback("Stock seat popup gate disabled", false, 0);

        checkSteeringVisibility();
        System.out.println("PASS heater callback, popup gates and all 32 steering visibility combinations");
    }
}
