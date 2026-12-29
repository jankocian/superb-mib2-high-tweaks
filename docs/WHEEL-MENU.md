# MaxiDot directions and wheel heating in 1.7.4

Keep your selected features when upgrading from 1.6.2 or any previous 1.7 release. The two switches now have separate jobs in **Superb → Superb_Controls**.

- **Superb_MaxiDot** controls CarPlay directions on the instrument display. During guidance press **Back** to hide directions, then **Menu/OK** to show the current turn. Your route continues. Neither button requests a change on the centre screen.
- **Superb_Heating** handles the heat key on a compatible heated wheel. The add-on assigns no navigation shortcut to the limiter or Travel Assist key.
- **Superb_NAV_PHONE_MEDIA** applies only to the physical buttons on Columbus. Leave it on factory actions to keep the original behaviour.

The tracker sends the cluster the same guidance stop it uses when a route ends. It keeps reading updates while hidden. Showing guidance again publishes the latest available information. The cluster chooses which page appears after guidance clears. A specific trip page cannot be guaranteed. A full menu conversion on a Superb III has been demonstrated using [separate hardware](https://github.com/GabrielMastny/Skoda_2021MUFUSteeringWheel_Converter/blob/main/README.en.md).

If a turn is missing, keep the route active with the marked USB attached for one minute while parked. The reports distinguish wheel presses, visibility requests and available route data. They cannot see the physical cluster. See [in-car steps](IN-CAR.md).

## Reading the display

If the compass remains after a restart with no phone route, press wheel Back once. This requests idle guidance. The cluster chooses which page appears. Menu restores an active phone route. Read the arrow for direction. The line shows one item, up to three words and 16 characters. “3. výjezd” means third roundabout exit. Otherwise look for the exit or next road, such as D1. The line stays blank if no suitable label arrives. Google Maps, Apple Maps and Waze depend on the guidance each app sends. “Přepočet” means recalculating. The old turn clears. A brief idle signal holds the page up to two seconds, so stopping a route can take that long too. When a turn is missing or the arrow disagrees, follow the phone and road signs. Leave SUPERBMOD connected during the route. Once parked, allow a minute and safely eject before switching off. No manual export is needed if USB logs say saved.

After a wheel button press, a confirmed change within 2.5 seconds requests the factory seat popup if allowed. Look beside OFF on the driver’s side. A two-row seat popup can appear without the wheel symbol. K3343 requires both wheel heating and support for linking it to the seat to be reported available. The link can stay switched off. If the icon is missing, it tells you nothing about whether the wheel is heating. For a read-only check, press Climatronic MENU and read the wheel symbol before toggling heat. It can already be on after a cold start. The seat key may change heating. Leave seat and wheel coupling off to keep them independent. MaxiDot → Jízdní data → Komfortní spotřebiče lists only the top three consumers. Absence does not mean OFF. No permanent cluster icon is enabled.

[Sources and technical details](MAXIDOT-RESEARCH.md)
