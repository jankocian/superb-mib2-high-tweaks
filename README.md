# superb-mib2-high-tweaks

By **jankocian**. Add-ons for the factory infotainment of a **Škoda Superb III** with **Columbus (MIB2 High)** and analogue
dials, switched on and off from the unit's own green engineering menu:

| Feature | What you get | State |
|---|---|---|
| **Phone navigation in the MaxiDot** | Turn arrow and distance to the turn from CarPlay (Apple Maps, Google Maps) and Android Auto; remaining distance and time from CarPlay | Finished, passes all desk tests; the software it uses is reported working in a Golf with analogue dials. **Not yet tried in a Superb.** |
| **Phone music in the MaxiDot** | Title and artist from CarPlay and Android Auto | Same software, same state |
| **Wireless CarPlay** | CarPlay over the car's own Wi-Fi, no adapter | Finished, desk-tested. **Not yet tried in a Superb.** |
| **NAV, PHONE, MEDIA open CarPlay** | While an iPhone is connected, the unit's own buttons open its maps, phone and the app that is playing; held for 2 seconds they are the car's own | Finished, desk-tested. **Not yet tried in any car.** |
| **CarPlay starts first** (experiment) | After a cold start CarPlay comes before navigation and voice control. Its author expects about 22 s instead of 39 s for the cable | **Leave it off for now:** nobody has tried it in a car, not even its author |
| **2021 steering wheel** in an older car | The five new buttons get a function on the big screen, no extra hardware | Finished, desk-tested. **Own work, never tried in any car.** |
| **Arrows move the cluster menu** | The two arrow buttons show the phone map in the MaxiDot and return to the trip view, no extra hardware | Finished, desk-tested, off by default. Nav page + Back only; full menu switching is [researched and car-gated](docs/WHEEL-MENU.md). **Not yet tried in a car.** |
| Wireless Android Auto | – | **Not included**, see [Limits](#limits) |

Every feature is off after installation and can be switched on and off on its own.

> [!WARNING]
> This changes software in your car. It was tested only on a computer, with the original firmware files. It is made for one exact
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

An older firmware (for example `P3260`) must first be updated to K3343. That is a normal update and separate from this project.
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
- **Travel Assist.** The button gets a function in the infotainment here. It does **not** add the driver assistance function, which
  depends on camera, radar and other control units.

Before you change any coding with a diagnostic tool, save an auto-scan and the long coding of 5F, 16 and 17.

## Installation

You need an SD card (FAT32), about an hour, and a charger or the engine running outdoors.

### 1. Prepare the unit, once

1. Have plain K3343 running and check that radio, factory navigation, phone, camera and wired CarPlay work.
2. Install [M.I.B.](https://github.com/Mr-MIBonk/M.I.B._More-Incredible-Bash) as it describes. It opens the green menu and makes backups.
3. Make its backups "Backup ~5 minutes", "app.img to folder structure" and "system folder", and copy them to a computer. There is a good
   [step-by-step guide](https://github.com/chrzanowy/mhi2-aid-carplay/blob/main/docs/en/01-mib-install-backup.md). Do not use the patch functions of M.I.B.

### 2. Make the card

[Build it](#build-it-yourself). There is no download: the card contains factory files that we may not publish. Copy the contents of the
card folder to the empty SD card and check it: `python3 -I tools/build_card.py verify /Volumes/CARD`

### 3. Install

1. Card in slot 1. Hold **MENU for about 10 seconds** for the green menu, then `Superb_Card`.
2. **1. Check this unit** must say `OK: firmware K3343`.
3. **2. Install**, about 2 minutes, until `OK: installed`. **Nothing is switched on yet.**
4. Restart: hold the volume knob until the screen goes dark. The green menu now has a page `Superb`; the card is no longer needed.

## Using it

Switch on **one feature at a time**. It is always the same: **ON → restart → look at everything → Confirm.**
The start after ON is a trial. If you do not press **Confirm** in it, the next start is factory again.

### Navigation and music in the MaxiDot

`Superb` → **Phone navigation and music in the cluster: ON**. Then start a route in Apple Maps or Google Maps. The car's own navigation always goes
first: when it starts a route, the phone's arrows give way.

### CarPlay starts first

Only after navigation above is confirmed. `Superb` → **CarPlay starts first: ON**, restart, and leave the unit on for 3 minutes. Check the car's
navigation, voice control, radio, phone and reversing camera, then **Confirm** in that same start. Without it the next start has the factory order.

Nothing is left out; navigation, voice control and what follows them come later instead. Later it switches itself off after three starts in a
row that did not get to the end (three very short trips count too); then press ON again. Switch the ignition off with CarPlay on the screen: after
the factory map the unit starts navigation first anyway. Leave it off if you see the map missing, or anything late that you need.

### Steering wheel

`Superb` → **New steering wheel buttons: ON**. **Show pressed steering wheel buttons** lists what arrives.

| Button | Function on the big screen |
|---|---|
| Menu / OK | CarPlay; main menu without a phone |
| Back | Main menu |
| Assist | Car |
| Steering wheel heating | Heating on/off, where the car has it |
| Travel Assist | Navigation |

The buttons an older wheel also has (volume, next, phone, voice) are left alone. To change a function, edit `run()` in
[`Wheel.java`](src/java/com/superb/Wheel.java) and build again.

### Arrows move the cluster menu

With the steering wheel and phone navigation on and confirmed: `Superb` → **Arrows move the cluster menu: ON**.
While a CarPlay route runs, **Back** returns the MaxiDot to the trip view and **Menu** shows the phone map again;
with no route, Menu opens the big-screen main menu as before. It re-pokes the cluster's own navigation focus —
no new CAN message, no gateway change — so it only moves between the trip view and the phone-map page. Switching
all six cluster menus from the arrows needs the gateway, a carrier message and read-only car checks first; the
full design, the exact reversible ODIS rule (`tools/gw_rule.py`) and what is still open are in
[docs/WHEEL-MENU.md](docs/WHEEL-MENU.md).

### NAV, PHONE and MEDIA open CarPlay

Needs the steering wheel feature, confirmed. `Superb` → **NAV, PHONE, MEDIA open CarPlay: ON**. Works at once, over the cable and Wi-Fi.

| Button | Short press | Held 2 seconds, then let go |
|---|---|---|
| NAV | CarPlay's navigation | The car's own navigation |
| PHONE | The iPhone's Phone app | The car's own phone |
| MEDIA | Now Playing: the app that is playing, for example Spotify | The car's own media |

Without an iPhone, or with the option off, all three are factory. **The iPhone decides which navigation app opens.** In the EU you can choose Waze under Settings →
Apps → Default Apps → Navigation (iOS 18.4 or later). Whether a car's button follows that setting is not documented: owners have reported both Waze
and Apple Maps opening. If you get Apple Maps, use **The same, but NAV shows CarPlay as it was left**.

### Wireless CarPlay

It is one feature that is on or off. The page `Superb_Wireless` has a third button because of the first time:

| Button | When |
|---|---|
| **1. Test** | Once, before the first ON. For one start, a small library only checks that the unit's Bluetooth program looks exactly as expected. |
| **2. ON** | In that same start, after 2 minutes and a phone call over Bluetooth. It refuses if the test has not passed. |
| **OFF** | Whenever you want the factory Bluetooth back |

Then restart, switch on the car's Wi-Fi hotspot, pair the phone and tap the car in the phone's Bluetooth settings.
Check sound, microphone and calls, then **Confirm**, at the earliest 2 minutes after the start: it refuses if Bluetooth has not run steadily until then.

The full checklist for the car is [docs/IN-CAR.md](docs/IN-CAR.md); it is also on the card.

## If something goes wrong

| What | Do |
|---|---|
| Something is wrong in the trial start | Restart. The next start is factory. |
| Something is wrong after Confirm | Restart three times, each time before 90 seconds are over. The third start is factory and stays so until **Try again**. |
| CarPlay over the cable does not connect | Phone navigation **OFF**, restart |
| You want everything gone | `Superb_Remove` → **Remove everything**, or button 4 on the card page. The exact factory files come back. |
| Before **any** firmware update | **Remove everything** first |

What makes this safe to try:

- Installing changes no factory file. A feature needs one changed (`lsd.sh`, the start script of the screen); wireless also replaces the start
  of the Bluetooth program. Both originals stay on the unit and are compared byte for byte.
- Unknown firmware or another mod in the same files: it refuses and changes nothing.
- Every file is copied next to its target, verified, then renamed. The tests cut the power before every single file operation, 528 times
  over all actions; the simulated unit always started and could always be put back.
- The boot loader, partitions, signatures, activation codes and the update mode are not touched, and nothing is sent to the car's network.

## How it works

```
CarPlay, cable   iPhone ─ mm-ipod + libcpnav.so ─┐
                                                  ├─ route ─ nav.jar in the screen software ─ factory cluster messages ─ MaxiDot
CarPlay, Wi-Fi   iPhone ─ wlcpd ─ WirelessRoute ──┘                      ▲
Android Auto     phone ─ factory receiver ───────────────────────────────┘

Wheel            0x5BF ─ radio board: key table (wheelmem) ─ screen software: wheel.jar ─ CarPlay, menu, car, heating, navigation
```

**Navigation and music.** An iPhone gives route information to a car that asks for it. The factory software never asks. A small library,
`libcpnav.so`, loaded into the factory program `mm-ipod`, asks and passes on what arrives. Classes placed in front of the factory
screen software turn it into the same messages that the car's own navigation sends to the cluster, so the MaxiDot draws its normal
arrows. This is [elibosley/mib2-carplay-cluster](https://github.com/elibosley/mib2-carplay-cluster), used as it is; it builds on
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
three entries in RAM at each start, after comparing the whole table with the expected one. `wheel.jar` then gives all five a function.

| Button | Code | Factory | Here |
|---|---|---|---|
| Menu / OK | `0x02` | key 36, no function | used |
| Back | `0x03` | key 37, no function | used |
| Assist | `0x0C` | dropped | key 268 |
| Heating | `0x25` | dropped | key 293 |
| Travel Assist | `0x74` | dropped | key 372 |

**The menu.** The factory's green menu shows every page file it finds in one folder. We add one file, whose buttons call one script,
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
tools/build_wheel.sh build/wheel
tools/build_native.sh
tools/build_wireless.sh build/wireless
python3 -I tools/build_card.py build 1.5 build/card
```

`build_card.py` accepts only files with the hashes written in it. If a build gives another hash, the card is not made.

```sh
tests/test_menu.sh build/card                  # our pages in the unit's own menu program
for t in logic wireless start power; do tests/test_unit.sh build/card ksh $t; done    # the scripts on a simulated unit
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
