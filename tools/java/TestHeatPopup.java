import java.lang.reflect.*;
import de.vw.mib.asl.ASLPropertyManager;
import de.vw.mib.asl.framework.internal.framework.ServiceManager;
import de.vw.mib.asl.internal.car.climate.ClimateMainController;
import de.vw.mib.asl.internal.car.climate.HsmTargetCarClimate;
import org.dsi.ifc.caraircondition.AirconSteeringWheelHeater;

/** Exercise the K3343 callback and stock popup gate without starting the HMI. */
public class TestHeatPopup extends HsmTargetCarClimate {
    static Boolean displayed;
    static int popups;
    TestHeatPopup() throws Exception { super(null, null); }

    public void sendHMIEvent(int event) {
        if (event != 569 || !Boolean.TRUE.equals(displayed)) throw new Error("premature or wrong popup");
        popups++;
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
        AirconSteeringWheelHeater state = new AirconSteeringWheelHeater();
        controller.seatHeaterPopupAllowed = true;
        target.dsiCarAirConditionUpdateAirconSteeringWheelHeater(state, 1);
        press.setLong(null, System.currentTimeMillis());
        state.heating = true;
        target.dsiCarAirConditionUpdateAirconSteeringWheelHeater(state, 1);
        target.dsiCarAirConditionUpdateAirconSteeringWheelHeater(state, 1);
        if (popups != 1) throw new Error("expected one popup");
        controller.seatHeaterPopupAllowed = false;
        press.setLong(null, System.currentTimeMillis());
        state.heating = false;
        target.dsiCarAirConditionUpdateAirconSteeringWheelHeater(state, 1);
        if (popups != 1 || !Boolean.FALSE.equals(displayed)) throw new Error("factory gate or OFF state");
        System.out.println("PASS heater state before popup and factory eligibility");
    }
}
