# MaxiDot directions and wheel heating in 1.7.1

On an upgrade from 1.7 or 1.6.2 keep the selected features. The two switches now have separate jobs in **Superb → Superb_Controls**.

- **Superb_MaxiDot** controls CarPlay directions on the instrument display. During guidance press **Back** to hide directions, then **Menu/OK** to show the current turn. Your route continues. Neither button requests a change on the centre screen.
- **Superb_Heating** handles the heat key on a compatible heated wheel. The add-on assigns no navigation shortcut to the limiter or Travel Assist key.
- **Superb_NAV_PHONE_MEDIA** applies only to the physical buttons on Columbus. Leave it on factory actions to keep the original behaviour.

The tracker sends the cluster the same guidance stop it uses when a route ends. It keeps reading updates while hidden. Showing guidance again publishes the latest available information. The cluster chooses which page appears after guidance clears. A specific trip page cannot be guaranteed. A full menu conversion on a Superb III has been demonstrated using [separate hardware](https://github.com/GabrielMastny/Skoda_2021MUFUSteeringWheel_Converter/blob/main/README.en.md).

If a turn is missing, keep the route active with the marked USB attached for one minute while parked. The reports distinguish wheel presses, visibility requests and available route data. They cannot see the physical cluster. See [in-car steps](IN-CAR.md).

## Reading the display

With wireless Google Maps, look for a short Czech direction and the road after the turn. For example, “Vlevo D1” means left onto D1. “Kruh 3. vyjezd” means take the third exit. “Pak” marks a later instruction. When a turn is missing or the arrow disagrees, follow the phone and road signs. Leave SUPERBMOD connected during the route. Once parked, allow a minute and safely eject before switching off. No manual export is needed if USB logs say saved.

While parked, check MaxiDot → Jízdní data → Komfortní spotřebiče before pressing the heater button. Some cars list wheel heating here. Only the biggest three loads appear, so a missing entry does not mean OFF. For a definite check use Climatronic MENU and look at the wheel symbol on Columbus. No coding is included.

[Sources and technical details](MAXIDOT-RESEARCH.md)
