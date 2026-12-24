# Superb add-on: in the car

For firmware `MHI2_ER_SKG11_K3343` (MU1433) only. On anything else every button that writes stops with "Nothing was changed".

**Not tried in any car yet.** Everything was tested on a computer with the real K3343 files. You are the first.

## Before the first time

1. The unit runs plain K3343 and radio, factory navigation, phone, camera, wired CarPlay and Android Auto all work.
2. M.I.B. is installed and its backup is done and copied to a computer: "Backup ~5 minutes", "app.img to folder structure",
   "system folder". Do not use its patch functions.
3. Copy everything in this folder to an empty FAT32 **SD card or USB stick**, then on the computer:
   `python3 -I tools/build_card.py verify /Volumes/CARDNAME`
4. Charger connected, or engine running outdoors.

## Install (nothing is switched on)

1. Put the medium in: SD card in slot 1, **or** the USB stick in the USB socket. Green menu -> `Superb_Card` (SD) or
   `Superb_Card_USB` (USB stick) -- use the page that matches where you put the files. (With MQB Coding Toolbox instead of
   M.I.B.: `mqbcoding` -> `Customization` -> `GreenMenu` -> install the custom screens, leave the menu, open it again.)
2. **1. Check this unit** must say `OK: firmware K3343`. If not, stop here and take a photo.
3. **2. Install**, about 2 minutes. Wait for `OK: installed`.
4. Restart: hold the volume knob until the screen goes dark. The green menu now has a page `Superb`. The card is no longer needed.

## Switch on one feature at a time

1. `Superb` -> **Phone navigation and music in the cluster: ON** -> wait for `OK` -> restart.
2. This is the trial start. Look at radio, navigation, phone, camera and CarPlay over the cable.
3. All well: `Superb` -> **Confirm**, in this same start. Not well: just restart, the screen software is factory again. If CarPlay
   itself does not connect, also press **OFF**.
4. Test with a short Apple Maps route, then Google Maps: arrow and distance, a wrong turn (rerouting), ending the route,
   unplugging during a route, a factory route (it must take over). Then the same with Android Auto, if you use it.

## CarPlay starts first (experiment, better leave it off)

Nobody has reported this from a car yet. A different change of the start order in another car cost it the factory navigation for that start.
Only when navigation is confirmed, and before wireless.

1. First, for comparison: after the car has stood for some hours, film the screen from ignition on until CarPlay, the map and voice control work.
2. `Superb` -> **CarPlay starts first: ON** -> restart -> leave the unit on for 3 minutes.
3. Check the reversing camera, radio, a phone call, the car's own navigation, voice control, sound. All well: **Confirm**, in this same
   start. Not well: restart, the order is factory again.
4. Film a start after some hours again. If the map is missing or anything you need comes late: **CarPlay starts first: OFF**.

After three very short trips in a row it switches itself off. That is its protection; press **ON** again.

## New steering wheel buttons

1. `Superb` -> **New steering wheel buttons: ON** -> `OK` -> restart -> press every button -> **Confirm**.
2. **Show pressed steering wheel buttons** lists what arrived.

| Button | Does |
|---|---|
| Menu / OK | CarPlay (main menu without a phone) |
| Back | Main menu |
| Assist | left untouched (keeps its lane / blind-spot toggle) |
| Steering wheel heating | Steering wheel heating on/off |
| Travel Assist | Navigation |

This gives the buttons functions **on the big screen**. Moving through the menus **inside the small display between the dials** is
done by the instrument cluster, which listens to the wheel by itself. Some clusters already understand the new buttons, others do not.

## Arrows move the cluster menu (software, no extra hardware)

Needs the steering wheel and phone-navigation features on and confirmed.

1. `Superb` -> **Arrows move the cluster menu: ON**. No restart.
2. Start a route in Apple Maps or Google Maps so the CarPlay map shows between the dials.
3. Press **Back (down arrow)**: the cluster returns to the trip view. Press **Menu (up arrow)** with the
   route running: the cluster shows the phone map again. With no route, Menu opens the big-screen main menu as before.
4. To undo: **Arrows move the cluster menu: OFF**, or just switch the wheel or navigation feature off.

This only moves between the trip view and the phone-map page; it does not reach audio, phone, assistants or
vehicle. The full menu switching from the arrows is a separate, car-gated step — see
[WHEEL-MENU.md](WHEEL-MENU.md) and the read-only checks below, which decide whether it can be built for your car.

## NAV, PHONE and MEDIA open CarPlay

Its own feature, independent of the wheel-button functions and good for any wheel; it only needs the wheel key module
loaded (the shared hook), so turn the wheel feature on and confirm it once. One press opens CarPlay from any screen
(climate, settings, anywhere) — no Menu-then-OK. PHONE opens the CarPlay phone, or the car's own phone when no CarPlay is
connected. Opens CarPlay only; Android Auto keeps the car's own buttons (this firmware exposes no call to open its screen).

1. Wheel key module on and confirmed, iPhone connected.
2. `Superb` -> **NAV, PHONE, MEDIA open CarPlay: ON**. No restart.
3. From any screen press each one briefly, then each one for 2 seconds. Try it with Spotify playing, and with Waze set as the default navigation app.
4. NAV opens Apple Maps instead of Waze: press **The same, but NAV shows CarPlay as it was left**.

## Menus in the MaxiDot: look first

Nothing here needs our software. Parked, ignition on. Film the display between the dials.

1. **Right stalk:** is there a small rocker on it, and a button at its end? Hold the rocker for 2 seconds. In Škoda's manuals for the Superb III
   (2015 to 2019) that opens the MaxiDot main menu. If it does, the roller on the wheel may do the rest.
2. **Every button of the new wheel**, briefly and then held for 5 seconds: does any open a menu?
3. **A route:** go to driving data, start a route in the car's own navigation. Does the display change to navigation by itself? Where is it after the route ends?
4. **A call:** the same with a call, ended on the big screen. Does the phone page stay?
5. **Unit off:** go to the audio page and switch the unit off with its knob. A message, the menu list, or another page? The same from the navigation page.
6. With VCDS or OBDeleven, reading only: part numbers and software of modules 16, 17 and 19, and a saved copy of their coding and adaptations.

3 to 5 decide whether the unit can make the display change pages at all.

## Wireless CarPlay

Do this last, when everything else is confirmed. Your phone must already work with CarPlay over the cable.

1. `Superb_Wireless` -> **1. Test** -> `OK` -> restart. In this start a small library only looks at the Bluetooth program.
   It does so in this one start only; if anything goes wrong, the next start is factory by itself.
2. Wait 2 minutes. Make a phone call over Bluetooth, play music over Bluetooth.
3. All well: **2. ON**, in that same start. If it says the test has not passed, press `Superb` -> **Status**, take a photo, press **OFF**, stop.
4. Restart. Switch on the car's own Wi-Fi hotspot (the phone uses it), pair the phone, and tap the car in the phone's
   Bluetooth settings. The first connection can take a minute.
5. CarPlay, sound, microphone, calls, radio and factory navigation all well: **Confirm**, in this same start, at the earliest after 2 minutes. Without it both the
   screen and Bluetooth are factory again after the next restart.

Known from the original project: a second iPhone in the car may take over; after a lost connection CarPlay may stay away until
you tap the car in the phone's Bluetooth settings. The unit's Wi-Fi is 2.4 GHz only.

## If something is wrong

| What | Do |
|---|---|
| Screen misbehaves in the trial start | Hold the volume knob to restart. The next start has the factory screen software. |
| Screen misbehaves after Confirm | Restart three times, waiting less than 90 seconds each time. The third start is factory and stays so. |
| CarPlay does not connect with navigation ON | `Phone navigation and music: OFF`, restart |
| Features are off after two very short trips | Normal, same protection. `Superb` -> **Try again**, restart. |
| No Bluetooth, or phone calls broken, after a wireless step | Restart: a step that was not confirmed runs only once. After Confirm: `Superb_Wireless` -> **OFF**, restart. |
| Want everything gone | `Superb_Remove` -> **Remove everything**, or button 4 on the card page. Exact factory files come back. |
| A button says `STOPPED` | Read the second line. Photo. Do not repeat it blindly. |
| Before any firmware update | **Remove everything** first |
