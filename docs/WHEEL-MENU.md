# MaxiDot directions and wheel heating in 1.7.9

Keep your selected features when upgrading from 1.6.2 or any previous 1.7 release. The switches have separate jobs in **Superb → Superb_Controls**.

- **Superb_MaxiDot** controls CarPlay directions on the instrument display. During guidance press **Back** to hide directions, then **Menu/OK** to show the current turn. Your route continues. Neither button requests a change on the centre screen.
- **Superb_Wheel_Siri** Choose Wheel Siri short press ON and restart. With wired or wireless CarPlay active, tap the steering wheel microphone once for Siri. Columbus waits about half a second from button down to distinguish a double press. For built-in voice control, hold for about one second and release. The dashboard key, double press and operation without CarPlay stay factory. Confirm a good trial. To undo, select OFF and restart.
- **Superb_Wheel_CarPlay** Leave this OFF unless the spare key has no factory function. With heating already enabled, press the spare key while parked and check Superb_Recovery → Show pressed wheel buttons for Travel Assist (0x74). If the code differs or the key operates driving assistance, leave it OFF. Select ON, restart and press once to bring active CarPlay to the front. With Wireless ON the same key can request a connection. Confirm the trial after checking it. Pressing again stays in CarPlay.
- **Superb_Heating** Leave Superb_Heating OFF on cars without a heated wheel. Only this switch adds the wheel icon to the driver’s seat popup. It handles the heat key on a compatible heated wheel. The add-on assigns no navigation shortcut to the limiter or Travel Assist key.
- **Superb_NAV_PHONE_MEDIA** applies only to the physical buttons on Columbus. Leave it on factory actions to keep the original behaviour.

The tracker sends the cluster the same guidance stop it uses when a route ends. It keeps reading updates while hidden. Showing guidance again publishes the latest available information. The cluster chooses which page appears after guidance clears. A specific trip page cannot be guaranteed. A full menu conversion on a Superb III has been demonstrated using [separate hardware](https://github.com/GabrielMastny/Skoda_2021MUFUSteeringWheel_Converter/blob/main/README.en.md).

If a turn is missing, keep the route active with the marked USB attached for one minute while parked. The reports distinguish wheel presses, visibility requests and available route data. They cannot see the physical cluster. See [in-car steps](IN-CAR.md).

## Reading the display

If the compass remains after a restart with no phone route, press wheel Back once. This requests idle guidance. The cluster chooses which page appears. Menu restores an active phone route. Read the arrow for direction. The line shows one item, up to three words and 16 characters. “3. výjezd” means third roundabout exit. Otherwise look for the exit or next road, such as D1. The line stays blank if no suitable label arrives. Google Maps, Apple Maps and Waze depend on the guidance each app sends. “Přepočet” means recalculating. The old turn clears. A brief idle signal holds the page up to two seconds, so stopping a route can take that long too. When a turn is missing or the arrow disagrees, follow the phone and road signs. Leave SUPERBMOD connected during the route. Once parked, allow a minute and safely eject before switching off. No manual export is needed if USB logs say saved.

With Superb_Heating on, look beside OFF in the driver’s seat popup. The wheel symbol stays visible whether heat is on or off while the car reports a heated wheel. Highlighted means selected. A wheel button press toggles heat and requests this popup when the car confirms a change within 2.5 seconds. Adjusting the driver’s seat also opens the factory popup. The seat key can change the seat setting. To check without changing anything, use Climatronic MENU. Leave seat and wheel linking off for independent control. Automatic heating alone does not open the popup.

[Sources and technical details](MAXIDOT-RESEARCH.md)
