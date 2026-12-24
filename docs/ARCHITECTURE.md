# Superb add-on: architecture

Target: `MHI2_ER_SKG11_K3343` / MU1433 only (Skoda Superb III, MIB2 High). Offline work; nothing here has run in a car yet.

## Rules

1. **Installing changes nothing that is factory.** It adds one folder and one menu page. Features are off until switched on.
2. **One factory file is changed**, and only while a feature needs it: `lsd.sh` gets one short block. An exact factory copy travels
   with the add-on. Wireless adds the Bluetooth program `btstack`: a small start script takes its name, the factory file is kept,
   verified at every start and used whenever anything is unclear.
3. **Unknown means refuse.** Before every write, firmware and the changed files must match, byte for byte, either the factory
   copy or our copy. Anything else (other firmware, another mod) stops with nothing changed.
4. **A new set of features gets one trial start.** Not confirmed in that start = the next start is factory again, screen and
   Bluetooth. The mark is used up before the start, so nothing can repeat by itself.
5. **The third quick restart is always factory** (two starts in a row that ended within 90 seconds). So even a confirmed set
   cannot lock the screen out. It stays factory until "Try again".
6. **The software-update mode is never touched** (`RUN_MODE=swdl`), so a firmware update always sees a factory start.
7. No boot loader, no partition images, no signatures, no FEC/SWaP, no coding, no network access, no CAN sending.

## Parts

| Part | Where on the unit | What it is |
|---|---|---|
| Menu page | `/mnt/app/eso/hmi/engdefs/zz_superb.esd` | One more page file in the folder the factory green menu already reads. No factory menu file is edited. |
| Control script | `/mnt/app/superb/superb.sh` | Every button calls this one script with an argument (`script` element, key `0x0102`, a factory feature of the menu). |
| Start helper | `/mnt/app/superb/boot.sh` | Decides factory / trial / confirmed and prints the jar list. Runs as a separate process and answers through a file, so neither an error in it nor its background jobs can hold up the HMI. |
| Module `nav` | `jars/nav.jar`, `libcpnav.so`, `/mnt/app/eso/bin/apps/mm-ipod` | elibosley/mib2-carplay-cluster (only the folder name in the launcher is ours): phone guidance and music to the cluster. The launcher `mm-ipod` is an added file that the unit finds before the factory program and that starts it with the library; no iPhone file is replaced. |
| Module `wheel` | `jars/wheel.jar`, `wheelmem` | `wheelmem` runs on the second board at each start and lets the three dropped wheel codes through (RAM only, checked word by word); the jar gives the five buttons their function. |
| Module `wireless` | `jars/wireless.jar`, `wlcp/` | Wireless CarPlay: `src/wireless` holds only the K3343 profile and a short patch; the rest is chrzanowy's project 2.2.3 with its own installer `wlcp.sh`. |

A module is a jar name in `/mnt/app/superb/boot`. Modules share no classes (the build checks this), so each works alone.
A new module is one more jar name and one more pair of menu lines.

## Data path for navigation

Cable: iPhone -> `mm-ipod` + `libcpnav.so` -> `/ramdisk/pps/cpnav/rg`. Wi-Fi: iPhone -> `wlcpd` -> `WirelessRoute` -> the same object.
Then `CarPlayRoute` in the HMI -> the factory navigation messages to the cluster. Factory navigation always wins; loss of data,
cancelling and rerouting clear the display (covered by its tests).

## Switching, and why a power cut is safe

`apply` brings the unit to a wanted module list from any mix of factory and own files, one verified copy + rename at a time:
launcher -> `boot` list -> `lsd.sh` when switching on; the reverse when switching off. Pressing the button again
finishes an interrupted run. `tests/test_unit.sh` cuts the power before every single write and checks the next start.

For wireless, `/mnt/persist/wlcp/BT_STEP` holds "probe" or "trial" for exactly one start; Bluetooth's start script writes "used"
before it loads anything, and anything but the two words means factory Bluetooth. Confirm deletes the file. `boot.sh` writes
`BT_DISABLED` whenever the set does not run.

## What is ours, and why

| Ours | Reason |
|---|---|
| `superb.sh`, `boot.sh`, menu page | One place to switch everything, with refusal, trial start and return to factory. The projects each bring their own installer for their own car. |
| `src/wireless` (addresses, 128-line patch) | The project supports other firmware only. Generated and checked by its own tools. The patch: compiler output format, own build hashes, one-start steps, start of the arrows over Wi-Fi (from elibosley's port). |
| `wheelmem`, `Wheel.java` | No project does this. |

## Sources

elibosley/mib2-carplay-cluster (guidance, Wi-Fi arrows, MU1427 port), MacsInSpace and adi961/mib2-android-auto-vc (cluster messages),
chrzanowy/mhi2-wireless-carplay (wireless), chrzanowy/mhi2-aid-carplay (build checks, SHA-256 script), GPL-3.0-or-later except as stated there. Everything is built here from source
except `airplayd`, pinned by hash.
