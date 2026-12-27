# Superb 1.6 in the car
K3343 / MU1433 · M.I.B. already installed · 4 GB SUPERBMOD

## First stick and backups

For initial setup, open the [full installation guide](install.html) from a downloaded checkout. Verify K3343 / MU1433 and use the 16 GB M.I.B. stick alone with empty SD slots. Only the initial M.I.B. launcher goes through Software Update. If the green menu works, skip that update.

With the first stick present, open M.I.B. → backup_restore → Backup. Then use advanced_backup for **app.img to folder structure** and **system folder**, one at a time. Wait for each to finish. Check the files against the [backup list](install.html#backup) and save a private second copy. Switch to SUPERBMOD only after that.

## Find the installed version

Your green menu works. Leave the 16 GB M.I.B. installer out. Use the 4 GB stick for this upgrade and for support.

- Park, keep the unit powered and unplug the phone. Keep your M.I.B. backups. Insert SUPERBMOD in the same port.
- Hold MENU past the service screen for 10–20 seconds. Choose Green Engineering Menu if prompted. Open Superb_Card_USB on the main page.
- Select 1. Installed status. Read the Installed line. The tools version at the top belongs to the USB stick.

Which result do you see?
No, or 1.5 with features off — continue to step 2.
1.5 with active features — choose Repair first to keep them. To upgrade later, switch everything off in the old Superb page, restart and return to step 2.
1.6 already installed — skip installation. If the page disappears, use Repair. Otherwise go to step 3.
Repair, missing page or error ↓

## Install the new controls
Superb_Card_USB
- Select 2. Check unit. Continue only after OK: firmware K3343. For a clean installation the start script is factory and the iPhone launcher is none.
- Select 3. Install 1.6 once. Allow several minutes. Leave power and USB connected until OK: installed 1.6. A STOPPED message means the action failed. Take a photo and use Help.
- Open 1. Installed status again. Look for Installed: 1.6 and Menu: available without USB. All optional features start off.

Do not use Software Update for this stick. Install copies the add-on and its green-menu page. It does not update the Columbus firmware.

## Check it without the stick
- Exit the green menu. Once the operation is finished, safely eject USB in the car and unplug it. Leave both sticks out.
- Hold the volume/power knob until the display goes dark and the unit restarts. Wait for the normal home screen. This is the restart used throughout this guide.
- Hold MENU again and open the green menu. Find Superb on the main page. Open Installed status to confirm version 1.6.

Superb_Card_USB belongs to the stick and disappears. Superb belongs to the car. If both vanish, use Help below.


## Keep a change
Choose any feature. Change one at a time. Wait for OK, restart and test. When Status shows TRIAL, Confirm in that same start. A new combination of remaining features may also need Confirm after switching one off. Confirm saves the whole combination.

## Wireless CarPlay
Superb → Superb_CarPlay → Superb_Wireless

Why check Bluetooth? The iPhone finds the car over Bluetooth, then Wi-Fi carries CarPlay. The check installs a temporary Bluetooth startup wrapper and runs a compatibility test for one start. It checks that the original Bluetooth service starts and stays running for 90 seconds. It cannot tell whether you can hear a call. That is your part of the test.

- Verify wired CarPlay already works. Unplug the cable. Choose 1. Check Bluetooth and wait for OK. Wireless stays off during this test.

First restart · normal Bluetooth
- Restart, wait two full minutes, then place a normal Bluetooth call. Check both voices. Play music over Bluetooth. If either fails, choose Wireless OFF, restart and export logs.
- If both work, go back to Superb_Wireless during this same start. Choose 2. Wireless ON. Wait for OK. If refused, photograph the message and export logs.

Second restart · wireless CarPlay
- Restart. Turn on the car’s Wi-Fi hotspot and your iPhone’s Wi-Fi and Bluetooth. Keep the cable out. Pair or tap the car in iPhone Bluetooth settings and accept CarPlay. Allow a minute to connect.
- Wait at least two minutes after restart. Test audio, microphone, a call and factory navigation. Only if they work, choose Superb → Confirm in this start.

If it fails, choose Wireless OFF and restart. This is for iPhones. Android Auto remains wired.


## Directions and music between the dials
Superb → Superb_CarPlay → Superb_Nav
- Choose ON and restart. Connect your phone. Start a route while parked. Look for an arrow and distance on the instrument display. Play a song and check its title.
- End the route. Check that the car’s own navigation can take over. Confirm a good trial. To undo, select OFF and restart.

Directions and music share the Nav switch. What the display shows depends on the phone and cluster.


## NAV, PHONE and MEDIA shortcuts
Superb → Superb_Controls → Superb_Buttons
- Choose NAV, PHONE, MEDIA open CarPlay for maps, phone and now playing. Choose NAV resumes last CarPlay view instead if you prefer your previous app. Restart.
- With CarPlay active, tap each key. Hold it for two seconds to use the factory action. Confirm a good trial. Factory button actions restores standard behavior after restart.

Works independently of the steering-wheel setting. Your iPhone chooses the maps app.


## Steering wheel buttons
Superb → Superb_Controls → Superb_Wheel
- Select ON and restart. Menu/OK should open CarPlay when connected, otherwise the main menu. Back opens the main menu. Test heating and Travel Assist → navigation if equipped. Assist keeps its existing function.
- Use Superb_Recovery → Show pressed wheel buttons if a key does nothing. Confirm a good trial or select OFF and restart.

## Map and trip view with the arrows
Superb → Superb_Controls → Superb_Arrows
- Select Arrows move cluster menu: ON and restart. Start a CarPlay route. Menu/OK requests the guidance page. Back requests the trip view. Without a route, Menu opens the main screen.
- Confirm a good trial. Select OFF and restart to undo.

This mode takes priority for those two keys. It loads the shared phone guidance software while on, even if Nav is off. It cannot cycle all instrument menus.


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
Photograph the exact message. Reconnect SUPERBMOD and open Superb_Card_USB → Superb_Card_USB_Export → Export to USB. Wait for Exported SuperbLogs-N. Eject safely and bring the stick back to the Mac. The numbered folder contains actions.log and status.txt. Keep it private. Old versions may have only partial logs.

## A trial went wrong
Skip Confirm. Once the action has finished, restart. An unconfirmed combination falls back to factory screen startup. Switch the problem feature off and restart. To try the same combination again, use Superb_Recovery → Retry before restarting. If Bluetooth failed, use Wireless OFF and restart.

## Remove the add-on
Export logs first. In 1.6 open Superb → Superb_Recovery → Superb_Remove → Remove everything. Or use Superb_Card_USB_Remove on the 4 GB stick. Wait for OK and restart. This removes Superb, including its settings and local logs. M.I.B. remains installed.
