# Superb 1.7.10 in the car
K3343 / MU1433 · M.I.B. already installed · 4 GB SUPERBMOD

## Upgrade with your settings
Running 1.7.9, 1.7.8, 1.7.7, 1.7.6, 1.7.5, 1.7.4, 1.7.3, 1.7.2, 1.7.1, 1.7 or 1.6.2? Leave your settings on. While parked, unplug the phone and insert SUPERBMOD. In the green menu choose Superb_Card_USB → 3. Install / upgrade 1.7.10. Wait for OK, exit, safely eject USB and restart Columbus once. Check the selected features as soon as Columbus starts. Allow 90 seconds of stable Bluetooth before confirming a wireless trial. If Installed status shows TRIAL and everything works, choose Superb → Confirm after a good trial restart once before powering off. This saves the whole selection. Skip the individual activation steps.

## Save logs when needed
Park first. Plug SUPERBMOD into the original USB port. Open Superb_Card_USB → Superb_Card_USB_Export. Plugging in the stick alone does not start reporting in 1.7.10.

### Save one report after a problem

If something just went wrong, choose Save logs now before restarting Columbus. For example, if Bluetooth connects but SmartLink still asks for USB, save while that message is visible. Wait for “Exported SuperbLogs-N”. N is the next available folder number. Each press creates a separate folder, even with all features off.

- `actions.log` — Recent Superb menu actions, such as enabling Wireless, and their recorded results or errors.
- `status.txt` — The installed version, selected features, startup result and current CarPlay connection state. When available, it also shows whether navigation supplied a turn, distance and time, recent numeric turn data, and selected steering wheel button and heater events.
- `wireless.txt` — Recent Bluetooth, hotspot and CarPlay connection events. When the receiver supplies them, it also includes dropped video frames, audio interruptions and touch timing.

### Check repeatedly for an intermittent problem

If the problem comes and goes, choose Check every minute once before you expect it. Leave SUPERBMOD connected. This requires 1.7.10 installed and at least one feature selected. The unit checks immediately, waits 60 seconds after each report and stops after ten checks, roughly nine minutes plus processing time. It stops early if it detects a missing stick or a write failure. Installed status shows the result.

Each check combines the same three sections into one text report. SuperbAuto/Latest.txt holds the newest report. When it changes, the previous version moves to SuperbAuto/Previous.txt. Identical reports are skipped. Earlier changes can be overwritten and a brief fault between checks may be missed. If you see the fault while parked, use Save logs now to keep a separate copy.

Columbus keeps a limited recent history. A restart can clear temporary details. Neither option records the screen, audio, road names or a GPS track. Safely eject the stick and bring it to the Mac. Tell us roughly when it happened, what you saw and whether the phone used USB or wireless CarPlay.

Leave the advanced connection options alone for normal pairing. Bluetooth introduces the phone and car. Then one of them must open a second channel for CarPlay. If the phone has not opened it after about two seconds, the car tries. Phone-only mode stops that fallback to test a suspected timing conflict. It can leave calls working without CarPlay. It cannot reset a PIN.

### Second PIN after matching codes · save the evidence first
Confirm matching numbers only when both screens show the same code. If a separate “Zadání PINu uživatele” box opens, leave it empty and use Back or × before submitting anything. Never enter your iPhone passcode there.

If “Čekejte prosím” (“Please wait”) blocks touch after submitting a PIN, stay parked. Leave SUPERBMOD connected. Photograph the overlay without showing a PIN and note the time, how long it lasts and what clears it. Once controls return, save logs before any further pairing attempts. Use safe eject before unplugging.

1. **Leave the PIN blank.** Cancel with Back. Stay parked. Save logs before deleting pairings, retrying or reinstalling. A car that was switched off may still have the earlier logs.
2. **Plug in SUPERBMOD 1.7.10** in the original USB socket. The car can keep 1.6 installed. Hold MENU → Green Engineering Menu → Superb_Card_USB → Superb_Card_USB_Export → Save logs now (includes wireless). If the USB page is missing, exit and reopen the green menu. Restart with the stick inserted only if needed. This loses the current startup status and can end a trial.
3. **Wait for Exported SuperbLogs-N.** Exit, safely eject USB on Columbus, then unplug. Bring back the whole numbered folder. It contains status.txt, actions.log and wireless.txt. The last file summarizes recent events per log. Old entries can rotate away. Missing events do not prove a connection failed.

**Check ordinary Bluetooth**

For a clean comparison, save logs first. Choose Superb → Superb_CarPlay → Superb_Wireless → Wireless OFF. Wait for OK and restart. Keep the existing pairing, leave the phone unplugged and test an ordinary call, music and reconnection after another restart. If the second prompt returns, cancel it and leave Wireless off. If Bluetooth works reliably, enable Wireless only through its normal Bluetooth check. Stop if the second prompt returns and save the new logs. Do not reproduce the freeze by entering a PIN.

### Separate advanced test for an unconfirmed trial
1. **Skip this test if you selected Wireless OFF.** If the trial is still active, restart once without Confirm. On a factory start, try a normal Bluetooth call with the iPhone unplugged. If it asks for the second PIN again, stop. Export again and leave the trial off.
2. **If normal Bluetooth works**, preserve that pairing. Plug the stick back in. In Superb_Card_USB_Export select Advanced: phone starts CarPlay only. Wait for OK. This turns off the car’s extra outgoing CarPlay connection attempt. Some iPhones never initiate it, so this test may leave you with calls only.
3. **Start one trial.** Exit, eject and unplug. Open Superb → Superb_Recovery → Retry. Wait for OK, restart once and check Installed status for TRIAL. Leave phone USB disconnected. Accept Use CarPlay if offered. Export again before restarting. Keep both numbered folders.
4. **Undo the test** with Superb_Card_USB_Export → Advanced: restore auto connection. Wait for OK, eject, unplug and restart. Retry alone does not undo the switch. If Bluetooth still fails, select Superb → Superb_CarPlay → Superb_Wireless → Wireless OFF and restart. Never confirm a failing trial.

## First stick and backups

For initial setup, open the [full installation guide](install.html) from a downloaded checkout. Verify K3343 / MU1433 and use the 16 GB M.I.B. stick alone with empty SD slots. Only the initial M.I.B. launcher goes through Software Update. If the green menu works, skip that update.

With the first stick present, open M.I.B. → backup_restore → Backup. Then use advanced_backup for **app.img to folder structure** and **system folder**, one at a time. Wait for each to finish. Check the files against the [backup list](install.html#backup) and save a private second copy. Switch to SUPERBMOD only after that.

## Find the installed version

Your green menu works. Leave the 16 GB M.I.B. installer out. Use the 4 GB stick for this upgrade and for support.

- Park, keep the unit powered and unplug the phone. Keep your M.I.B. backups. Insert SUPERBMOD in the same port.
- Hold MENU past the service screen for 10–20 seconds. Choose Green Engineering Menu if prompted. Open Superb_Card_USB on the main page.
- Select 1. Installed status. Read the Installed line. The tools version at the top belongs to the USB stick.

Which result do you see?
No, or an older version with features off — continue to step 2.
1.7.8, 1.7.7, 1.7.6, 1.7.5, 1.7.4, 1.7.3, 1.7.2, 1.7.1, 1.7 or 1.6.2 with active features — keep them on and continue to step 2. Earlier active versions require their settings off first.
1.7.10 already installed — skip installation. If the page disappears, use Repair. Otherwise go to step 3.
Repair, missing page or error ↓

## Install the new controls
Superb_Card_USB
- Select 2. Check unit. Continue only after OK: firmware K3343. For a clean installation the start script is factory and the iPhone launcher is none.
- Select 3. Install / upgrade 1.7.10 once. Allow several minutes. Leave power and USB connected until OK: installed 1.7.10. A STOPPED message means the action failed. Take a photo and use Help.
- Open 1. Installed status again. Look for Installed: 1.7.10 and Menu: available without USB. Only fresh installs start with all options off. Upgrades keep your selection.

Do not use Software Update for this stick. Install copies the add-on and its green-menu page. It does not update the Columbus firmware.

## Check it without the stick
- Exit the green menu. Once the operation is finished, safely eject USB in the car and unplug it. Leave both sticks out.
- Hold the volume/power knob until the display goes dark and the unit restarts. Wait for the normal home screen. This is the restart used throughout this guide.
- Hold MENU again and open the green menu. Find Superb on the main page. Open Installed status to confirm the installed version (1.7.10). After an upgrade, check your saved features. Allow 90 seconds of stable Bluetooth before you confirm the whole trial once in Superb before shutting down.

Superb_Card_USB belongs to the stick and disappears. Superb belongs to the car. If both vanish, use Help below.


## Keep a change
Choose any feature. Change one at a time. Wait for OK, restart and test. When Status shows TRIAL, Confirm in that same start. A new combination of remaining features may also need Confirm after switching one off. Confirm saves the whole combination.

## Wireless CarPlay

The wireless improvement from 1.7.8 reduces temporary memory use when handling touch gestures and checking the wireless session. It applies automatically with Wireless ON. Keep your pairing and current settings. No new switch or receiver reset is needed.
With Wireless ON and the cable unplugged, open SmartLink from the main menu. If the USB prompt remains, leave SmartLink and open it again. Each entry can request one connection to an available iPhone. The prompt may stay visible until the phone responds. No timed retries or Bluetooth resets.

Wireless starts when the receiver and phone are ready. There is no two-minute connection timer. Bluetooth starts the negotiation and Wi-Fi carries CarPlay. A Bluetooth call or Wi-Fi check mark alone cannot confirm a CarPlay session. If SmartLink asks for USB, leave the phone unplugged. Keep Bluetooth and Wi-Fi on, iPhone Personal Hotspot off and the Columbus hotspot on. In iPhone Wi-Fi settings check Auto-Join for the CarPlay network. While parked choose Superb → Start wireless CarPlay. Exit and open SmartLink. A request can be declined by the receiver or phone. If the menu reports factory start, select Superb → Superb_Recovery → Retry and restart Columbus once. If the receiver is running but SmartLink stays blank, use Superb → Superb_CarPlay → Superb_Wireless → Open / recover wireless CarPlay. If you see “screen requested”, exit and open SmartLink. If you see “receiver reset”, reconnect the car in iPhone Bluetooth settings. Keep the existing pairing. If only the ETA appears, save logs while parked with the route still running, before a restart.

### First activation only
Superb → Superb_CarPlay → Superb_Wireless

Why check Bluetooth? The iPhone finds the car over Bluetooth, then Wi-Fi carries CarPlay. The check installs a temporary Bluetooth startup wrapper and runs a compatibility test for one start. It checks that the original Bluetooth service starts and stays running for 90 seconds. It cannot tell whether you can hear a call. That is your part of the test.

- Verify wired CarPlay already works. Unplug the cable. Choose 1. Check Bluetooth and wait for OK. Wireless stays off during this test.

First restart · normal Bluetooth
- Restart, wait two full minutes, then place a normal Bluetooth call. Check both voices. Play music over Bluetooth. If either fails, choose Wireless OFF, restart and export logs.
- If both work, go back to Superb_Wireless during this same start. Choose 2. Wireless ON. Wait for OK. If refused, photograph the message and export logs.

### After Wireless ON · start here if the prompt disappeared
1. **Park and unplug the iPhone.** If you just got OK from 2. Wireless ON, exit the green menu and hold the volume/power knob until Columbus restarts. Already restarted since ON? Stay on this start.
2. **Check the trial.** Hold MENU → Superb → Installed status. Look for wireless: ON. After the restart, This start: TRIAL or running means continue. If it says factory and wireless is ON, choose Superb → Superb_Recovery → Retry, wait for OK and restart once. If wireless is off, follow the Bluetooth check above. If Bluetooth failed, use Wireless OFF and restart.
3. **Turn on the car’s hotspot.** Leave the green menu. On Columbus open MENU → ⚙ Settings → WLAN → Mobile hotspot (Mobilní hotspot) → switch Mobile hotspot on. If you see a list of nearby networks, go back one level. Leave iPhone Personal Hotspot off.
4. **Unlock the iPhone.** In Settings turn on Wi-Fi and Bluetooth. Enable Siri. You can start with no Wi-Fi network selected. Columbus sends the network details over Bluetooth, so skip manual Wi-Fi login.
5. **Reconnect Bluetooth.** In Settings → Bluetooth, if the car already says Connected, switch Bluetooth off and back on here. Tap the car if it does not reconnect. For a new pairing, open PHONE → Find telephone on Columbus, select your iPhone and confirm matching codes on both screens. Accept Use CarPlay on the iPhone. Wait up to a minute. Check SmartLink → Apple CarPlay if the screen stays on the radio.

### Still only calls and music?
1. **Check the iPhone.** Open Settings → General → CarPlay. Select the car if it appears under Available Cars. If a CarPlay network appears in Settings → Wi-Fi, tap ⓘ and enable Auto-Join. If CarPlay opens without a prompt, you are connected.
2. **Pair again if needed.** This removes the saved pairing for this phone. In Settings → General → CarPlay → your car, tap Forget This Car if listed. In Settings → Bluetooth → ⓘ beside the car, tap Forget This Device. On Columbus open MENU → Settings → Bluetooth → Paired devices and remove only this iPhone. Repeat step 5 with the cable out.
3. **If it still fails**, photograph Installed status and note whether the hotspot’s connected device count increased. Export logs via Help before choosing Wireless OFF and restarting. Leave Confirm alone.

### Once the CarPlay screen appears without USB
- Use CarPlay as soon as it connects. Allow 90 seconds of stable Bluetooth before confirming a wireless trial. Test audio, microphone, a call and factory navigation. Only if they work, choose Superb → Confirm in this start.
Android Auto remains wired.


## Directions and music between the dials
Superb → Superb_CarPlay → Superb_Nav
- Choose ON and restart. Connect your phone. Start a route while parked. Look for an arrow and distance on the instrument display. Play a song and check its title.
- End the route. Check that the car’s own navigation can take over. Confirm a good trial. To undo, select OFF and restart.

Directions and music share the Nav switch. What the display shows depends on the phone and cluster.


## NAV, PHONE and MEDIA shortcuts
Superb → Superb_Controls → Superb_NAV_PHONE_MEDIA
- Choose NAV, PHONE, MEDIA open CarPlay for maps, phone and now playing. Choose NAV resumes last CarPlay view instead if you prefer your previous app. Restart.
- With CarPlay active, tap each key. Hold it for two seconds to use the factory action. Confirm a good trial. Factory button actions restores standard behavior after restart.

Works independently of the steering-wheel setting. Your iPhone chooses the maps app.


## Tap the wheel microphone for Siri
Superb → Superb_Controls → Superb_Wheel_Siri

Choose Wheel Siri short press ON and restart. With wired or wireless CarPlay active, tap the steering wheel microphone once for Siri. Columbus waits about half a second from button down to distinguish a double press. For built-in voice control, hold for about one second and release. The dashboard key, double press and operation without CarPlay stay factory. Confirm a good trial. To undo, select OFF and restart.

## Smooth touch and screen updates

Superb → Superb_Controls → Superb_Smooth

Optional and off by default. After confirming the upgrade, choose Smooth ON and restart Columbus. While parked, try scrolling a factory list, dragging a CarPlay map and returning to the main menu. If touch and drawing work normally, confirm this selection. If anything looks wrong, skip confirmation and restart for factory startup. Choose Smooth OFF and restart to remove it from your selection. Leave CarPlay starts first unchanged.

Smooth reduces temporary objects in factory touch handling and screen clipping. It runs independently of Wireless, navigation, heating and the wheel patches. It does not change gesture timing, animation speed or the CarPlay video stream. The effect on in-car response time has not been measured.

## Open CarPlay from the wheel
Superb → Superb_Controls → Superb_Wheel_CarPlay

Leave this OFF unless the spare key has no factory function. With heating already enabled, press the spare key while parked and check Superb_Recovery → Show pressed wheel buttons for Travel Assist (0x74). If the code differs or the key operates driving assistance, leave it OFF. Select ON, restart and press once to bring active CarPlay to the front. With Wireless ON the same key can request a connection. Confirm the trial after checking it. Pressing again stays in CarPlay.

## Wheel heating

Leave Superb_Heating OFF on cars without a heated wheel. Only this switch adds the wheel icon to the driver’s seat popup.

Superb → Superb_Controls → Superb_Heating

With Superb_Heating on, look beside OFF in the driver’s seat popup. The wheel symbol stays visible whether heat is on or off while the car reports a heated wheel. Highlighted means selected. A wheel button press toggles heat and requests this popup when the car confirms a change within 2.5 seconds. Adjusting the driver’s seat also opens the factory popup. The seat key can change the seat setting. To check without changing anything, use Climatronic MENU. Leave seat and wheel linking off for independent control. Automatic heating alone does not open the popup.

- Select ON and restart. Press the heat button on a wired and coded heated wheel. The popup uses the climate controller’s reply.
- Use Superb_Recovery → Show pressed wheel buttons if a key does nothing. Confirm a good trial or select OFF and restart.

## Hide or show MaxiDot directions
Superb → Superb_Controls → Superb_MaxiDot

If the compass remains after a restart with no phone route, press wheel Back once. This requests idle guidance. The cluster chooses which page appears. Menu restores an active phone route. Read the arrow for direction. The line shows one item, up to three words and 16 characters. “3. výjezd” means third roundabout exit. Otherwise look for the exit or next road, such as D1. The line stays blank if no suitable label arrives. Google Maps, Apple Maps and Waze depend on the guidance each app sends. “Přepočet” means recalculating. The old turn clears. A brief idle signal holds the page up to two seconds, so stopping a route can take that long too. When a turn is missing or the arrow disagrees, follow the phone and road signs. For a report, use Save logs now once parked and safely eject before switching off.

- Select MaxiDot arrows ON and restart. Start a CarPlay route. Back hides directions on the cluster. Menu restores the latest available turn. The phone route and centre screen stay as they are. The cluster chooses which page appears when guidance clears.
- Confirm a good trial. Select OFF and restart to undo.

No action is requested without a route. It loads the shared phone guidance software while on, even if Nav is off. It cannot cycle all instrument menus.


## Start CarPlay earlier
Superb → Superb_CarPlay → Superb_Fast

Leave this off unless you want to test startup order. It may delay factory navigation or voice control. A faster start is unproven in your car.
- Choose CarPlay starts first and restart. Wait three minutes. Check navigation, voice, camera, audio, phone and CarPlay.
- Confirm only after the trial has completed successfully. If anything is missing or delayed, select Factory start order and restart.

## Both pages disappear
With the 4 GB stick connected, restart and open Superb_Card_USB → Superb_Card_USB_Repair → Repair existing menu. Wait for OK, exit, safely eject, unplug and restart. Repair keeps the installed version and settings. It works only if the add-on is installed. Version 1.5 reads its page after the USB link. A missing stick can stop Columbus before it reaches that page. Version 1.6 loads the page first.

## No USB page
Insert only SUPERBMOD in the same socket before restarting. Open the main green menu again. If it is still missing, photograph the menu and stop. Do not reinstall M.I.B. or flash firmware.

## An action failed
Photograph the exact message. Reconnect SUPERBMOD and open Superb_Card_USB → Superb_Card_USB_Export → Save logs now. Wait for Exported SuperbLogs-N. Eject safely and bring the stick back to the Mac. The numbered folder contains actions.log, status.txt and (with USB 1.7.10) wireless.txt. Keep it private. Old versions may have only partial logs.

## A trial went wrong
Skip Confirm. Once the action has finished, restart. An unconfirmed combination falls back to factory screen startup. Switch the problem feature off and restart. To try the same combination again, use Superb_Recovery → Retry before restarting. If Bluetooth failed, use Wireless OFF and restart.

## Remove the add-on
Export logs first. In 1.6 open Superb → Superb_Recovery → Superb_Remove → Remove everything. Or use Superb_Card_USB_Remove on the 4 GB stick. Wait for OK and restart. This removes Superb, including its settings and local logs. M.I.B. remains installed.
