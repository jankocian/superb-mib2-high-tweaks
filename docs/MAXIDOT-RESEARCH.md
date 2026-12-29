# MaxiDot: speed limit and additional fields

## Findings

- **Speed-limit source:** K3343's local `lsd-k3343.jar` contains `DSITrafficRegulationListener.updateCurrentTrafficSign(TrafficSignInformation, int)`; `TrafficSignInformation.highestPrioritySpeedLimit` has `speedLimit`, `speedLimitType` and `speedUnit`. This establishes a native data API in the head unit, not that this Superb supplies valid values or that its analogue MaxiDot renders a sign. Local K3343 inventory in `firmware/x/classes.txt` (private build input); [digital AID implementation and in-car result](https://github.com/chrzanowy/mhi2-aid-carplay/blob/main/docs/en/16-native-speed-limits.md).
- **Digital result is text, not an icon:** On one e-Golf AID (MU1161, cluster `5G1920795A`), a native map limit changed from 50 to 70 km/h and appeared as a prefix in NavSD `TurnToInfo` street text during CarPlay guidance. Its `CurrentPositionInfo` alternative and native traffic-sign icon remain unverified. This result cannot establish an analogue MaxiDot layout. [Test configuration, modes and limitations](https://github.com/chrzanowy/mhi2-aid-carplay/blob/main/docs/en/16-native-speed-limits.md).
- **K3343 output fields:** Its `ASLNavBAPAPI` exposes `updateBapTurnToInfo(street, signpost)`, distance to next maneuver and destination, time/ETA, and lane guidance; NavSD serializers include `TurnToInfo_Status`, `CurrentPositionInfo_Status`, `LaneGuidance` and destination statuses. The MQBAB2 serializer allows 76 bytes for the street line and 31 for the signpost. The visible display may be shorter. The [MU1427 analogue-dial implementation](https://github.com/elibosley/mib2-carplay-cluster#in-the-car) reports in-car arrows, turn distance, remaining distance and time; its [exit/signpost, second turn and lanes remain unconfirmed on that cluster](https://github.com/elibosley/mib2-carplay-cluster#still-open). Local K3343 inventory in `firmware/x/classes.txt` (private build input).
- **Phone-supplied limit:** The [CarPlay speed-limit investigation](https://github.com/maxim-smirnov/mhi2-carplay-cluster/blob/main/docs/cluster-and-rgi/CARPLAY_SPEED_LIMIT.md) distinguishes `showSpeedLimit` display policy from a numeric limit and found no limit in the inspected route metadata. The [digital cluster map project's feature record](https://github.com/mib2h/mib2h-cluster-map/blob/main/docs/Features.md#np-speed-limit) says Android Auto does not send its Google Maps/Waze limit to the car; its cockpit sign comes from the vehicle. Neither source proves every phone or app version lacks another interface.

## Practical conclusion

For this Superb, validate a **text prefix** in `TurnToInfo` only after observing a valid native limit on K3343, then photograph what the analogue MaxiDot actually draws. Keep street, signpost/exit, second turn, lanes and `CurrentPositionInfo` as separate display checks. No cited in-car observation establishes a speed-limit field or icon on this analogue MaxiDot.

## Steering wheel heating

The button toggled heat in the reference Superb on 1.7. A press cannot serve as state feedback because heating can already be on after a cold start.

- The [Superb III manual](https://www.triplereal.cz/documents/Superb_Manual.pdf#page=60) describes **Jízdní data → Komfortní spotřebiče**. It lists up to three leading consumers. An absent item does not prove that the heater is off. The [heater controls](https://octaviaclub.cz/wp-content/uploads/2020/02/N%C3%A1vod-k-obsluze-Superb-3.pdf#page=40) remain available via Climatronic MENU.
- An [Octavia retrofit report](https://wirer.sk/o3_volant22-vyhrev/2/) shows wheel heat in the consumption list and identifies gateway 19, **Efficiency program display → Comfort use steering wheel heater**. An [MQB adaptation list](https://www.vwwatercooled.com/forum/vw-golf/mk7-golf/110055-vcds-eco-suggestions-activation) identifies IDE06753-MAS06299. Confirm the label and current value on this gateway before considering any change. No gateway coding is part of this package. This is a separate page, with no evidence of a permanent icon beside the navigation arrow.
- [Superb owner reports](https://www.briskoda.net/forums/topic/442133-anyone-else-spec-the-heated-steering-wheel/page/3/) vary by equipment. No verified independent indicator LED on this retrofit wheel was found.

### Firmware evidence for a future indicator

In K3343, DSICarAirCondition attribute 17 delivers AirconSteeringWheelHeater through updateAirconSteeringWheelHeater. ClimateMainController forwards heating to ASL property 299, the selection on the climate page. It stores currentState separately. Property 4094 is intensity, 4095 is the automatic setting and 3992 is seat coupling. These can be checked locally with javap against firmware/x/lsd-k3343.jar, using de.vw.mib.asl.internal.car.climate.ClimateMainController and generated.de.vw.mib.asl.internal.climate.ASLClimatePropertyManager.

A separate indicator could mirror the selected state after a valid report. Compare heating and currentState against the climate screen during automatic activation, manual switching and temperature regulation before labelling physical heat output. Show unavailable on missing or invalid data. No new indicator, LED control or climate modification is shipped.

## Wireless guidance in 1.7.1

The [route protocol notes](https://github.com/elibosley/mib2-carplay-cluster/blob/affd755ff10ea07993550617a85e19a28f4abe10/docs/iap2-route-guidance-spec.md) distinguish current road and distance in 0x5201 from maneuver index, localized description, new road and exit geometry in 0x5202. The [analogue Golf project](https://github.com/elibosley/mib2-carplay-cluster#still-open) explicitly leaves some text and second-arrow display behavior open. Compare [VW maneuver mapping](https://github.com/kamgurgul/mib2q-carplay/blob/master/docs/rgd/maneuver-mapping.md).

Replaying synthetic wireless records through the released 1.7 reader showed that turn 23 overwrote turn 7 while 7 was still selected. The next update then carried type -1 despite a valid distance. The 1.7.1 reader matches full indices and protects the two selected maneuvers during eviction. It reads the localized instruction when the target road is missing or repeats the current road. The cable decoder is unchanged. The shared tracker clears obsolete guidance on rerouting and avoids a guessed roundabout bearing when only the exit number is available. The road line uses short Czech labels. It never substitutes the current road.

To reproduce, run the wheel build described in the README. TestClusterNav feeds synthetic wireless records through WirelessRoute, RgParser, the tracker and K3343 cluster classes. The resulting descriptor pairs include 13/64 for left, 13/192 for right, 21/192 for a right-side-traffic roundabout with a rightward exit, and 29/0 for a roundabout without a bearing. These are outgoing messages. We cannot infer which pixels an analogue cluster drew.

The USB report now includes up to 24 recent changes held in RAM. Each row gives transport (0 wireless, 1 cable, -1 unknown), route state, maneuver index and type, exit angle (1000 means absent), driving side, following type, text status (0 absent, 1 repeats current, 2 different), mapped event, side and rotation. No road or instruction text is exported by this trace. The trace is taken before physical display and is lost at restart unless saved. An actual drive report is needed to tell whether Google supplied straight, whether the mapper chose it, or whether the cluster kept displaying it.

## 1.7.3 · Where a heater indicator could live

The owner confirmed the wheel appears in Comfort consumers on this Superb. That establishes one working display. We could not identify an independently addressable wheel-heat telltale in K3343's instrument interfaces. The navigation text channel disappears when guidance ends or Back hides it. It cannot provide a permanent indicator.

The [Superb III seat controls reported by owners](https://www.briskoda.net/forums/topic/442133-anyone-else-spec-the-heated-steering-wheel/) include a wheel beside OFF on some configurations. [Other owners report differences](https://www.briskoda.net/forums/topic/442133-anyone-else-spec-the-heated-steering-wheel/page/3/). To check the local firmware, use javap -p -c on the following classes under de.vw.mib.asl.internal.car.climate in the private K3343 jar.

- ClimateMainController.evaluateSeatHeaterPopUp requires a nonzero zone 1 seat-heater view option plus either wheel heating or zone 1 seat ventilation. These are availability flags. The check does not require coupling the heaters.
- HsmTargetCarClimate handles AirconContent zone1 values 3 and 4 by requesting the left seat popup (569). showSeatPopup checks seatHeaterPopupAllowed. A wheel state update alone does not establish that the panel requested this popup. Forcing it could cover CarPlay without showing the wheel.
- A persistent Columbus indicator would need a surface visible during phone projection. Mirror valid wheel selection updates, including the first after startup, and clear the indication on lost data. Never infer OFF from a missing report or change the seat setting to check the wheel. The USB reports do not currently contain these climate view options or panel events. No popup is forced in 1.7.3.

## 1.7.3 · What the phone sends

The 1.7.1 wireless report contains four recalculation records (state 5), including one followed by state 3. It also shows both turn directions and a numbered roundabout. It records outgoing codes, not the physical display. On entry to recalculation the wireless reader drops cached maneuvers and lane sets to prevent reused indices from resurrecting an old turn. The tracker keeps an already visible route in guidance, sends Přepočet and clears obsolete directions. A separate two-second grace covers transient idle on the same live writer. Arrival and a handover to factory guidance bypass that delay.

Previously our formatter added Czech direction words to supplied labels. Now the shared line prefers a numbered roundabout exit, then an exit label, then a different next road. It sends no duplicate signpost. Wireless field 4 supplies the road after the turn. Field 2 can supply a short route code when the road is missing or repeated. We do not concatenate speech instructions. The three-word, 16-character budget is a software cap. Actual glyph widths vary.

See the [route specification](https://github.com/elibosley/mib2-carplay-cluster/blob/main/docs/iap2-route-guidance-spec.md) and [third-party app observations](https://github.com/luka-dev/mib2q-carplay-rgi/blob/main/docs/cluster-and-rgi/THIRD_PARTY_NAV_APPS.md). Missing app maneuvers cannot be reconstructed from ETA. Neither a reliable camera warning nor a numeric phone speed limit was identified in this feed. Do not infer either from text or an instruction icon.

## 1.7.4 · Factory heater popup and compass

The owner briefly saw the wheel icon inside the seat heating and ventilation popup. The manual describes a [seat coupling option](https://octaviaclub.cz/wp-content/uploads/2020/02/N%C3%A1vod-k-obsluze-Superb-3.pdf#page=40). We found no verified long-coding bit for keeping that icon visible independently. Leave the heater coupling unchanged.

The heating variant watches the stock climate callback after property 299 is updated. A valid selection change within 2.5 seconds of the wheel key can request the factory left seat popup once through showSeatPopup. The stock eligibility gate and layout still apply. The patch does not send a seat command, force a sleeping display awake, or open a popup on automatic activation. The callback test runs the K3343 class with a simulated property manager. Only the car can confirm that this layout keeps the icon visible.

Previously Back had no effect when the route reader was idle. A fresh Back press now requests a single NavSD idle update even if no phone has published a route. An old cockpit action flag can override idle in RGStatus. During the synchronous refresh alone the outgoing status can be zero without writing that flag. Active native or phone guidance has priority. The unit cannot select the trip computer page directly. No shutdown hook is installed because the cluster may already be asleep when the head unit stops.

## K3343 · Why the wheel icon can flash at shutdown

**The seat popup and its steering wheel icon have separate rules.** Version 1.7.4 requests the factory popup. The display still applies its own visibility rule. A working wheel heater and a visible seat popup can coexist with a hidden wheel button.

### Exact display inputs

In the local K3343 app images, the factory view is PO_INFO_CLIMATE_SEATHEATER_VENTILATION (Picsv, view 620). Its SteeringWheelHeatingVisible script sets visibility on container 1. The container includes SteeringWheelIcon. The inputs match across skins 1–4 on branches 50 and 70.

| Model ID | ASL property or local state | Role |
|---|---|---|
| 16789 | 2364, steering wheel side | 0 selects left, 1 selects right |
| 37343 / 45679 | Local left / right popup flags | Driver’s side must be open |
| 14811 | 318, wheel heater available | Required for visibility |
| 53880 | 3993, seat and wheel coupling available | Required for visibility |
| 18247 | 3992, coupling selected | Outside the visibility rule |
| 20475 | 299, wheel heat selected | Sets the button’s activated appearance |
| 50251 | 312, heater operational | The tap handler checks this before requesting a toggle |

The decoded factory visibility expression is

```text
wheelAvailable AND couplingAvailable AND
    (steeringSide == 0 ? leftPopupOpen : rightPopupOpen)
```

The [Superb manual](https://octaviaclub.cz/wp-content/uploads/2020/02/N%C3%A1vod-k-obsluze-Superb-3.pdf#page=40) describes selecting the link. Turning that setting on changes how the heaters work together. The display script checks support for the link independently of the user's selection. No verified coding switch for this individual icon was found. The [retrofit coding reference](https://www.jansteiner.cz/automobily/retrofit-vyhrivany-volant) covers installed equipment, intensity levels and automatic activation. None establishes a direct mapping to 3993 on this car.

### Why shutdown matters

ClimateMainController.evaluateSteeringWheelViewOptions derives 318 from the heating view option. When both zone 1 seat heat and wheel heat report state 2 (operational), 3993 comes from AirconMasterViewOptions.airconSteeringWheelHeaterViewOptions.adjustViaSeatHeating.state. State 0 makes the link unavailable. States 1 and 2 make it available. When the wheel is present and either heater reports state 1, the controller can temporarily publish 3993 as true and 3994 (link operational) as false. When the wheel disappears entirely, both availability flags clear.

A host replay called the K3343 controller and the actual CommonScript with simulated inputs. The driver’s popup stayed open, seat state stayed at 2 and the link view option stayed at 0. Only property delivery and configuration storage were simulated. This reproduces a possible flash without establishing the values on the vehicle.

| Wheel view state | 318 | 3993 | 312 | Wheel control |
|---|---|---|---|---|
| 2, operational | yes | no | yes | Hidden |
| 1, temporarily unavailable | yes | yes | no | Visible, toggle unavailable |
| 0, absent | no | no | no | Hidden |

### Verification and scope of a fix

Extract Picsv.jxe from each Resources/skinN/viewhandler.zip in the private app.img. Use the same jxe2jar conversion as the firmware preparation. Inspect Picsv.RunCommonScript_SteeringWheelHeatingVisibleScript and executeScript_SteeringWheelHeatingVisibleScript. Trace the five inputs via res/asldatapool.res and HapticClimateDynStateActivity. Inspect the corresponding method in generated.de.vw.mib.view.internal.script.CommonScript. All 32 combinations of side and four Boolean inputs matched the expression above. PopupPoInfoClimateSeatheaterVentilationDynStateActivity checks 312 before sending the factory wheel toggle.

To establish the vehicle-specific cause, capture 2364, both popup flags, 318, 3993, 312 and 299 together while the driver’s seat popup is open. The 1.7.4 reports lack this snapshot. If 318 and 312 are true and 3993 is false, the narrow display change is to allow an operational wheel heater as an alternative to coupling availability in this one container. Preserve the driver-side rule, existing selection indication and factory tap handler. Do not write a global coupling capability, link the heaters or force the toggle. This research did not change the vehicle software.

## 1.7.5 · Driver’s seat popup

The heating variant now changes the factory visibility expression to
`wheelAvailable AND (steeringSide == 0 ? leftPopupOpen : rightPopupOpen)`.
This removes the dependency on link capability for this icon only. The driver can see the selected state even when the heater is temporarily unavailable for interaction. The factory still controls taps through 312 and highlighting through 299. Nothing sets 3992 or 3993. A missing wheel remains hidden.

The build replaces the two-byte load of the link capability in the unique K3343 visibility expression with a constant true. All other bytes in CommonScript are identical to the stock class. The class ships only in wheel.jar. The source firmware, skin files, controller configuration and keys-only variant stay unchanged. Disabling Superb_Heating and restarting restores the factory rule.

TestHeatPopup exercises the K3343 script for all 32 input combinations. It also checks callback ordering for ON and OFF, duplicates, timeout and popup suppression. This verifies the outgoing state and factory visibility decision on the host. It cannot verify the physical display. The wheel button continues to request the left seat popup on this left-hand-drive Superb.
