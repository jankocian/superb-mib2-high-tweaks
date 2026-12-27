# Steering wheel and instrument display

On K3343 the infotainment unit can request guidance focus. The instrument cluster owns the native menu ring. These controls cannot cycle all its pages. No gateway coding or custom CAN transmitter is included. An unverified idea for routing synthetic button messages was dropped because delivery and interaction with the vehicle gateway were never established.

## Arrows

Choose Superb → Superb_Controls → Superb_Arrows and enable the arrows. Restart. While parked with a CarPlay route, press Menu/OK to request projected guidance and Back to return focus to the car. A factory route may remain visible. With no phone route, Menu opens the main screen. Confirm the trial only if both keys work as expected.

Arrows takes precedence for those two keys. It selects the navigation provider even if the Nav switch is off. With Wheel off, keys.jar handles those two wheel keys without the radio-board remapping helper. Wheel on selects wheel.jar instead. Switching off Arrows restores the behavior selected by Wheel after restart.

## Diagnose

Use Superb_Recovery → Show pressed wheel buttons. Compare which key arrives, whether a phone route is active and which display changes. A successful focus request in TestClusterNav cannot prove what a particular cluster draws. Separate phone projection, factory navigation and no-route tests. See [field notes](LESSONS.md) for recording failures.
