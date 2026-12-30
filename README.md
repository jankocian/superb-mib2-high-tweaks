# superb-mib2-high-tweaks

[In-car steps](docs/IN-CAR.md) · [Full installation HTML](docs/install.html) · [Phone checklist](docs/superb-checklist.html) · [How it works](docs/how-it-works.html) · [Lessons from failed attempts](docs/LESSONS.md)

GitHub shows the HTML source. Open the files from a downloaded checkout to use the guides and their local links.

By **jankocian**. Add-ons for the factory infotainment of a **Škoda Superb III** with **Columbus (MIB2 High)** and analogue
dials, switched on and off from the unit's own green engineering menu:

| Feature | What you get | State |
|---|---|---|
| **Phone navigation in the MaxiDot** | Turn, distance and ETA when supplied | Back requests idle guidance even without a phone. [MaxiDot findings](docs/MAXIDOT-RESEARCH.md). |
| **Phone music in the MaxiDot** | Title and artist from CarPlay and Android Auto | Music display pending verification |
| **Wireless CarPlay** | CarPlay over the Columbus hotspot | Connected in the car. Automatic reconnection is intermittent. Opening SmartLink requests a connection when available. No extra timer. |
| **NAV, PHONE, MEDIA open CarPlay** | While an iPhone is connected, the unit's own buttons open its maps, phone and the app that is playing; held for 2 seconds they are the car's own | Finished, desk-tested. **Not yet tried in any car.** |
| **CarPlay starts first** (experiment) | After a cold start CarPlay comes before navigation and voice control. Its author expects about 22 s instead of 39 s for the cable | **Leave it off for now:** nobody has tried it in a car, not even its author |
| **Smooth** | Less temporary work for touch and screen clipping | Independent switch. Host measurements in [performance notes](docs/UPGRADES.md). |
| **Wheel microphone** | Tap for Siri, hold for Columbus during CarPlay | Optional. K3343 events checked. In-car confirmation pending. |
| **Wheel heating** | Heated wheel button where wired and coded | 1.7.9 shows the factory wheel icon in the driver’s seat popup when wheel heating is available. |
| **MaxiDot controls** | Back hides guidance. Menu shows the current turn | [How it works](docs/WHEEL-MENU.md). Back and Menu confirmed in the Superb on 1.7. |
| Wireless Android Auto | – | **Not included**, see [Limits](#limits) |

Every feature is off on a fresh install and can be switched on and off on its own.

> [!WARNING]
> This changes software in your car. 1.7.9 still needs in-car confirmation. It is made for one exact
> firmware and refuses every other. You use it at your own risk; have a backup first. Try things out while parked.

## Contents

[Will it work in my car?](#will-it-work-in-my-car) · [Coding (VCDS, OBDeleven)](#coding-vcds-obdeleven) · [Installation](#installation) ·
[Using it](#using-it) · [If something goes wrong](#if-something-goes-wrong) · [How it works](#how-it-works) · [Limits](#limits) ·
[Build it yourself](#build-it-yourself) · [Sources](#sources-and-credits) · [Licence](#licence)

## Will it work in my car?

| Needed | How to check |
|---|---|
| MIB2 High (Columbus) with train **`MHI2_ER_SKG11_K3343`**, MU **1433** | Hold MENU for about 3 seconds, version information. The add-on checks this itself and stops with "Nothing was changed" on anything else. |
| 8-inch unit, 800×480 | This firmware family |
| Wired CarPlay / Android Auto activated | It works with the cable today |
| For wireless CarPlay: the unit's own Wi-Fi hotspot | It can be switched on in the unit's settings |
| For the wheel: the 2021 wheel is fitted and its volume roller works | Then its button messages reach the unit |

For any other train, stop and check upgrade eligibility with Škoda. Firmware updates are separate.
Hardware branches 50 and 70 use identical files for everything touched here.

## Coding (VCDS, OBDeleven)

**The add-on itself needs no coding, and it changes none.** What can matter around it:

| Control unit | What | Needed? |
|---|---|---|
| 5F Information | Developer mode, so that the green menu opens | Yes, but [M.I.B.](https://github.com/Mr-MIBonk/M.I.B._More-Incredible-Bash) switches it on during its installation |
| 5F Information | App-Connect (CarPlay, Android Auto) | Must already be active. This project does not activate it. |
| 5F Information | Fault B201A "Software Version Management" after a firmware update | Harmless. M.I.B. has "Fix SVM" for it; do the backup first. |
| 5F Information | Wi-Fi hotspot | No coding, a normal menu setting |
| 17 Instruments | MaxiDot | Nothing for this add-on. If the car's **own** navigation shows arrows there today, the display and the connection are ready. |
| 16 Steering wheel | A retrofitted 2021 wheel | Depends on your wheel and its control unit. We found **no verified value** and publish none. Save the present coding before a retrofit and follow the retrofit guide for your parts. |

Two things around the wheel are retrofits of their own, which software in the infotainment cannot replace:

- **Heated wheel.** The heating button only works in a car whose wheel heater is wired and coded. See the
  [wirer.sk guide](https://wirer.sk/o3_volant22-vyhrev/2/) (Slovak) and this [Škoda forum thread](https://forum.skodahome.cz/topic/137138-vyh%C5%99%C3%ADvan%C3%BD-volant/page/5/) (Czech).
- **Tap the wheel microphone for Siri.** Superb → Superb_Controls → Superb_Wheel_Siri. Choose Wheel Siri short press ON and restart. With wired or wireless CarPlay active, tap the steering wheel microphone once for Siri. Columbus waits about half a second from button down to distinguish a double press. For built-in voice control, hold for about one second and release. The dashboard key, double press and operation without CarPlay stay factory. Confirm a good trial. To undo, select OFF and restart.
- **Wheel CarPlay shortcut.** Superb_Controls → Superb_Wheel_CarPlay is off by default. Leave this OFF unless the spare key has no factory function. With heating already enabled, press the spare key while parked and check Superb_Recovery → Show pressed wheel buttons for Travel Assist (0x74). If the code differs or the key operates driving assistance, leave it OFF. Select ON, restart and press once to bring active CarPlay to the front. With Wireless ON the same key can request a connection. Confirm the trial after checking it. Pressing again stays in CarPlay. Leave Superb_Heating OFF on cars without a heated wheel. Only this switch adds the wheel icon to the driver’s seat popup.

Before you change any coding with a diagnostic tool, save an auto-scan and the long coding of 5F, 16 and 17.

## Installation

The [installation guide](docs/install.html) covers both USB sticks, the exact backup files and recovery. Use **one stick at a time** with SD slots empty.

**16 GB · M.I.B.** Skip installation if M.I.B. already opens. Otherwise extract the [V3.6.0 source archive](https://github.com/Mr-MIBonk/M.I.B._More-Incredible-Bash/archive/refs/tags/V3.6.0.zip) into `build/mib-source` with metainfo2.txt at its root. On macOS with Python 3, curl, /bin/ksh and internet access, use a new staging folder and an empty primary FAT32 volume named SUPERB.

```sh
python3 -IB tools/mib_usb_paths.py --stage build/mib-usb
COPYFILE_DISABLE=1 cp -R build/mib-usb/. /Volumes/SUPERB/
python3 -IB tools/mib_usb_paths.py --verify /Volumes/SUPERB
```

Only this stick goes through Software Update. Verify M.I.B. opens and complete the [backup steps](docs/IN-CAR.md#first-stick-and-backups).

**4 GB · SUPERBMOD** Use the [build steps](#build-it-yourself) below and the [interactive checklist](docs/superb-checklist.html).

Keep backups from M.I.B. before installing any features. With the 4 GB add-on stick connected, open **Superb_Card_USB**.
**Smooth touch and screen updates** · Superb → Superb_Controls → Superb_Smooth

Optional and off by default. After confirming the upgrade, choose Smooth ON and restart Columbus. While parked, try scrolling a factory list, dragging a CarPlay map and returning to the main menu. If touch and drawing work normally, confirm this selection. If anything looks wrong, skip confirmation and restart for factory startup. Choose Smooth OFF and restart to remove it from your selection. Leave CarPlay starts first unchanged.

The wireless improvement from 1.7.8 reduces temporary memory use when handling touch gestures and checking the wireless session. It applies automatically with Wireless ON. Keep your pairing and current settings. No new switch or receiver reset is needed. [Measurements and limitations](docs/UPGRADES.md).

Running 1.7.8, 1.7.7, 1.7.6, 1.7.5, 1.7.4, 1.7.3, 1.7.2, 1.7.1, 1.7 or 1.6.2? Leave your settings on. While parked, unplug the phone and insert SUPERBMOD. In the green menu choose Superb_Card_USB → 3. Install / upgrade 1.7.9. Wait for OK, exit, safely eject USB and restart Columbus once. Check the selected features as soon as Columbus starts. Allow 90 seconds of stable Bluetooth before confirming a wireless trial. If Installed status shows TRIAL and everything works, choose Superb → Confirm after a good trial restart once before powering off. This saves the whole selection. Skip the individual activation steps.

## Wireless start

With USB disconnected, open **Superb → Start wireless CarPlay**. An existing session gets a screen request. A listening receiver without a session gets the same Bluetooth reopen request used after unplugging a phone. Keep the Columbus hotspot on. See [recovery steps](docs/IN-CAR.md#wireless-carplay).

## Collecting logs

With 1.7.9 installed and at least one feature selected after restart, use the marked SUPERBMOD stick in the original port. Allow a minute for the latest changes and eject safely. See [automatic collection](docs/IN-CAR.md#collect-logs-without-pressing-buttons) for the manual fallback. The kit contains 41 package files plus the marker. Removing SuperbAuto/ENABLE.txt on the Mac disables automatic writes to that stick.

## Using it

Pick any feature under **Superb_CarPlay** or **Superb_Controls**. Restart and try one change at a time.
When Status says TRIAL, Confirm during that start saves the selected combination. The arrows use the phone route provider.
The panel controls and early startup each have a separate implementation when the related features are off.
The [guide](docs/IN-CAR.md) explains the Bluetooth compatibility check before enabling wireless.

## If something goes wrong

**Superb_Card_USB_Repair** restores the installed page without upgrading or clearing preferences.
**Superb_Card_USB_Export** saves a numbered folder with action results and a status snapshot.
If 1.5 is still active, use the USB removal page for a complete removal after a menu repair.
For an unconfirmed trial, restart to fall back to factory screen startup and turn off the setting that failed.

## How it works

```
CarPlay, cable   iPhone ─ mm-ipod + libcpnav.so ─┐
                                                  ├─ route ─ nav.jar in the screen software ─ factory cluster messages ─ MaxiDot
CarPlay, Wi-Fi   iPhone ─ wlcpd ─ WirelessRoute ──┘                      ▲
Android Auto     phone ─ factory receiver ───────────────────────────────┘

Wheel            0x5BF → key handling → heat or MaxiDot visibility
```

**Navigation and music.** An iPhone gives route information to a car that asks for it. The factory software never asks. A small library,
`libcpnav.so`, loaded into the factory program `mm-ipod`, asks and passes on what arrives. Classes placed in front of the factory
screen software turn it into the same messages that the car's own navigation sends to the cluster, so the MaxiDot draws its normal
arrows. This is [elibosley/mib2-carplay-cluster](https://github.com/elibosley/mib2-carplay-cluster), with a local route visibility patch; it builds on
[MacsInSpace/mib2-android-auto-vc](https://github.com/MacsInSpace/mib2-android-auto-vc), which does the same for Android Auto. Its author reports it working since
20 December 2026 in a Golf with analogue dials. The iPhone program, its driver and the start script of that car are byte for byte the ones in K3343.

**CarPlay starts first.** The screen software starts 76 parts one after the other; CarPlay is number 47, behind navigation and speech. `cpnav.FastStart`,
also from elibosley, moves that one part in front of them, in memory at each start. It refuses a list it does not know. The parts for reversing camera,
radio, phone and emergency call are before that place and keep it. A [different change of the order](https://github.com/chrzanowy/mhi2-aid-carplay/blob/main/docs/en/14-fast-start-audit.md)
in a car with a digital cluster once stopped the factory navigation, so this is a trial first.

**NAV, PHONE, MEDIA.** The unit already knows how to ask an iPhone for a screen: `maps:`, `mobilephone:`, `music:` and `nowplaying:` are in its factory CarPlay
program, and it uses the phone one itself. `Wheel.java` makes the same request when a button is pressed briefly. When the iPhone then takes the screen, the
factory software shows CarPlay by itself. The idea is elibosley's; this version is shorter because the wheel feature already sees every button.

**Wireless CarPlay.** The phone finds the car over Bluetooth, gets the hotspot's data and then talks to a receiver on the unit over
Wi-Fi. This is [chrzanowy/mhi2-wireless-carplay](https://github.com/chrzanowy/mhi2-wireless-carplay). It attaches to fixed places in the unit's Bluetooth program,
which are different in every firmware. Our part is the profile for K3343 in [`src/wireless`](src/wireless): the places were found with the project's own tools, pass its
checks, and the libraries were loaded into K3343's real Bluetooth program under emulation. One changed byte makes them refuse.

**Steering wheel.** [GabrielMastny](https://github.com/GabrielMastny/Skoda_2021MUFUSteeringWheel_Converter) recorded what the new wheel sends: message `0x5BF` with new button codes, which older cars ignore. He
translates them with an Arduino. We looked for the place where the unit ignores them: a table on its radio board. Two of the five codes
(Menu/OK, Back) get through but have no function; the other three (Assist, heating, Travel Assist) are dropped. `wheelmem` opens those
three entries in RAM at each start, after comparing the whole table with the expected one. Only heating selects `wheel.jar`. The shortcut can run alone with `keys.jar`. Assist stays native.

| Button | Code | Factory | Here |
|---|---|---|---|
| Menu / OK | `0x02` | key 36, no function | used |
| Back | `0x03` | key 37, no function | used |
| Assist | `0x0C` | dropped | key 268 |
| Heating | `0x25` | dropped | key 293 |
| Travel Assist | `0x74` | dropped | key 372 |

**The menu.** The green menu scans pages in filename order and can stop at an inaccessible USB link. We add one file, whose buttons call one script,
[`superb.sh`](src/unit/superb.sh). At each start [`boot.sh`](src/unit/boot.sh) decides: factory, trial or confirmed.

More detail: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md). What was tested and what is unknown: [docs/STATUS.md](docs/STATUS.md).

## Limits

- **Only a car can show** whether the Superb's MaxiDot draws everything. Street name, exits and lanes are sent, but nobody has
  confirmed that a display like this shows them.
- **Waze** has started to send its turns over CarPlay, at first in its iPhone beta. On 23 December 2026 the author of mhi2-aid-carplay [reported it working](https://github.com/chrzanowy/mhi2-aid-carplay/issues/7)
  on a digital cluster, without any change to the car software. The public version did not send turns when last reported, and some beta accounts
  may not have it yet. Our software does not filter by app, so nothing has to be installed again. Roundabouts and lanes are untested.
- **Menus inside the MaxiDot** are run by the instrument cluster, which hears the wheel on another CAN line than the infotainment unit. The unit cannot translate buttons for it ([why](docs/STATUS.md#researched-and-not-built)). Owners report that some clusters understand
  the new buttons and others do not ([forum](https://forum.skodahome.cz/topic/154705-volant-z-octavie-4/page/3/), Czech). Seven other ways without a converter were researched; three of them only need [ten minutes of looking in the car](docs/IN-CAR.md#menus-in-the-maxidot-look-first). What surely works is a converter such as
  [GabrielMastny's](https://github.com/GabrielMastny/Skoda_2021MUFUSteeringWheel_Converter) or the one from [wirer.sk](https://wirer.sk/o3_volant22-modul/). With a converter fitted, switch the wheel feature here off if a button acts twice.
- **Wireless Android Auto** is missing because the unit's Android Auto program only knows USB. An
  [open project](https://github.com/kkrvch/mib-std2-wirelessbridge) exists for the sister unit MIB2 Standard, but it uses parts that MIB2 High does not have.
- **Wireless CarPlay:** Wi-Fi is 2.4 GHz only. A second iPhone in the car may take over. After a lost connection you may have to tap the car in
  the phone's Bluetooth settings.
- `airplayd`, the program that shows the picture and plays the sound, is the original author's compiled file, checked by its hash. Everything else is compiled from source here.

## Build it yourself

Needs macOS with Docker, Java 17, Python 3 and your own K3343 archive (`MHI2_ER_SKG11_K3343_MU1433.7z`,
SHA-256 `6766c192bd9903e0e1744cae04009fab351913cb983c5781d93e3341db589828`).

```sh
tools/prepare.sh sources                       # the projects below, at fixed versions
tools/prepare.sh firmware /path/to/archive.7z  # the needed factory files, each checked by hash
(cd refs/qnx65-armv7-toolchain && ./host-scripts/qnx-run.sh build 8.5 && ./host-scripts/qnx-run.sh build qemu)
docker build -t mibdev refs/mib2-carplay-cluster/docker

tools/build_nav.sh build/nav                   # each one also runs its tests
tools/build_wheel.sh build/wheel-177
tools/build_native.sh
tools/build_wireless.sh build/wireless
bash tools/keys_variant.sh build/key-variants-177
tools/build_smartlink.sh
tools/build_smooth.sh
python3 -IB tools/superb_usb.py --stage build/Superb-1.7.9/SUPERBMOD
```

For an existing supported SUPERBMOD stick, run `tools/Update-SUPERBMOD.command` on macOS after staging. It verifies the old release against the published manifests, preserves numbered reports and adds the automatic logging marker. Verify the drive with `python3 -IB tools/superb_usb.py /Volumes/SUPERBMOD` and eject safely.

For a new stick, copy to a separate empty primary FAT32 volume named SUPERBMOD. Stop on any mismatch and check the source versions.

```sh
COPYFILE_DISABLE=1 cp -R build/Superb-1.7.9/SUPERBMOD/. /Volumes/SUPERBMOD/
python3 -IB tools/superb_usb.py /Volumes/SUPERBMOD
```

Eject safely after all 41 files verify. Run these checks on the host when changing the package.

```sh
python3 -IB tests/test_superb_upgrade.py build/Superb-1.7.9/SUPERBMOD
python3 -IB tests/test_diagnostics.py
python3 -IB tests/test_auto_logs.py
python3 -IB tests/test_usb_update.py
python3 -IB tests/test_pairing.py build/Superb-1.7.9/SUPERBMOD
python3 -IB tests/test_reconnect.py build/Superb-1.7.9/SUPERBMOD
python3 -IB tests/test_fast_only.py build/Superb-1.7.9/SUPERBMOD
```

```sh
tests/test_menu.sh build/Superb-1.7.9/SUPERBMOD                  # our pages in the unit's own menu program
for t in logic wireless start power; do tests/test_unit.sh build/Superb-1.7.9/SUPERBMOD ksh $t; done    # the scripts on a simulated unit
tests/test_wheelmem.sh                         # the key table on a real QNX 6.5 in an emulator
docker build -t superb-armemu tests/armemu && tests/test_bthook.sh build/wireless/lib # inside the real Bluetooth program
```

| Folder | Content |
|---|---|
| `src/unit`, `src/card` | Scripts and menu pages that go to the unit and the card |
| `src/java`, `src/native` | Steering wheel |
| `src/wireless` | K3343 profile and a short patch for the wireless project |
| `tools`, `tests` | Build and tests |

Not in this repository, on purpose: firmware, anything extracted from it, and the finished card.

## Sources and credits

**This is built directly on**

| Project | Used for |
|---|---|
| [elibosley/mib2-carplay-cluster](https://github.com/elibosley/mib2-carplay-cluster) | Navigation and music in the cluster, arrows over Wi-Fi, and its port of wireless CarPlay to a closely related firmware |
| [MacsInSpace/mib2-android-auto-vc](https://github.com/MacsInSpace/mib2-android-auto-vc), a fork of [adi961/mib2-android-auto-vc](https://github.com/adi961/mib2-android-auto-vc) | Phone data to the cluster |
| [chrzanowy/mhi2-wireless-carplay](https://github.com/chrzanowy/mhi2-wireless-carplay) | Wireless CarPlay; based on [LIVI](https://github.com/f-io/LIVI) by Lasse Heitgres, with parts of [UxPlay](https://github.com/FDH2/UxPlay) |
| [chrzanowy/mhi2-aid-carplay](https://github.com/chrzanowy/mhi2-aid-carplay) | Firmware readers, Java checks, backup guide |
| [GabrielMastny/Skoda_2021MUFUSteeringWheel_Converter](https://github.com/GabrielMastny/Skoda_2021MUFUSteeringWheel_Converter) | What the 2021 wheel sends ([Czech article](https://github.com/GabrielMastny/Skoda_2021MUFUSteeringWheel_Converter/blob/main/README.cz.md)) |
| [luka-dev/qnx65-armv7-toolchain](https://github.com/luka-dev/qnx65-armv7-toolchain), [luka-dev/jxe2jar](https://github.com/luka-dev/jxe2jar) | Compiler and emulator for the unit's system; reading its screen software |
| [M.I.B.](https://github.com/Mr-MIBonk/M.I.B._More-Incredible-Bash), [jilleb/mib2-toolbox](https://github.com/jilleb/mib2-toolbox) | Access to the green menu, backup |

**Good to read for research**

- [tomasz-twardzicki/MHI2-Carplay-Maps](https://github.com/tomasz-twardzicki/MHI2-Carplay-Maps) and [omonob/VW-MHI2-Wireless-Carplay-Maps](https://github.com/omonob/VW-MHI2-Wireless-Carplay-Maps): CarPlay maps and guidance on digital clusters
- [MacsInSpace/mib-cluster-map](https://github.com/MacsInSpace/mib-cluster-map): phone maps in the cluster, with a very good [FAQ](https://github.com/MacsInSpace/mib-cluster-map/blob/main/docs/FAQ.md)
- [harman-f/mhi2_altscreen_carplay](https://github.com/harman-f/mhi2_altscreen_carplay): research notes, also on wheel buttons of a Škoda unit
- [kkrvch/mib-std2-wirelessbridge](https://github.com/kkrvch/mib-std2-wirelessbridge): wireless Android Auto on MIB2 Standard
- 2021 wheel in older cars: [wirer.sk](https://wirer.sk/o3_volant22-modul/), [skodahome.cz](https://forum.skodahome.cz/topic/154705-volant-z-octavie-4/page/3/), [briskoda.net](https://www.briskoda.net/forums/topic/504499-coding-of-steering-wheel-controls/page/2/)

## Licence

[GPL-3.0-or-later](LICENSE), like the projects it is built on. Their own licences and notices stay in force for their parts, including

> Based on LIVI by Lasse Heitgres (https://github.com/f-io/LIVI)

This project has no connection to Škoda, Volkswagen, Harman, Apple or Google. Names are used only to say what it works with.

See the [December 2026 project survey](docs/UPGRADES.md) for performance and interface recommendations.
