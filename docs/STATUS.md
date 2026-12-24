# Status, 24 December 2026

## Requested features

| Request | State |
|---|---|
| Green menu page with on/off buttons | Built. Uses the factory menu's own extension mechanism; run through K3343's own menu code. |
| CarPlay navigation on the MaxiDot | Built, off by default. Software of elibosley/mib2-carplay-cluster, only the folder name in its launcher changed, reported working on 20 December 2026 in a Golf with analogue dials, over the cable and wirelessly. |
| Phone music title on the cluster | Part of the same software (CarPlay and Android Auto). For CarPlay its author found that the factory already shows it. |
| Android Auto navigation on the MaxiDot | Part of the same software; its author has not reported it for analogue dials. |
| CarPlay earlier after a cold start | Built, off by default, needs its own trial start. Code of elibosley/mib2-carplay-cluster (`FastStart`), only its file path changed. Its order test passes on K3343's own start list (2,235 checks). Nobody has run it in a car; the gain (about 22 s instead of 39 s) is its author's forecast. The only [documented in-car change of a start order](https://github.com/chrzanowy/mhi2-aid-carplay/blob/main/docs/en/14-fast-start-audit.md) moved other parts, gained 3 s and cost the factory navigation in that start. Advice: off until its author reports his trial. |
| NAV, PHONE and MEDIA open CarPlay | Built, off by default. Idea from elibosley/mib2-carplay-cluster, own shorter code. 51 checks with K3343's own key, CarPlay state and mode handling code. Which app the iPhone opens for `maps:` and `nowplaying:` is up to iOS and was not tested. |
| Wireless CarPlay | Built for K3343 from chrzanowy's 2.2.3 source, off by default, look-only test first. Tested on the computer inside K3343's own Bluetooth program (emulated). One program, `airplayd`, is still the author's compiled file. |
| Wireless Android Auto | Not built. The unit's Android Auto program (`gal`) has only a USB connection. The one open project we found for this family (MIB STD2) uses parts that MIB2 High does not have. It would be new development, not a port. |
| New steering wheel buttons | Built, off by default. Own work: no other project does this. All five new buttons get a function on the big screen. Menus inside the small display belong to the cluster: some clusters understand the new buttons, others need a converter. |
| Arrows move the cluster menu (`wheelmenu bap`) | Built, off by default, desk-tested (`TestClusterNav`). The two arrows drive the cluster's CarPlay nav page by re-poking the overlay's own navigation focus — no new CAN frame, no gateway change. Reach: navigation page + Back to trip view only. See [WHEEL-MENU.md](WHEEL-MENU.md). |
| Full cluster-menu switching from the arrows (carrier + gateway relabel) | Researched and prepared, **not shipped** — needs read-only car checks and one firmware detail (the `/bin/car` transport). ODIS rule generator (`tools/gw_rule.py`) and design done. See [WHEEL-MENU.md](WHEEL-MENU.md). |

## Verified here, on this computer

- Firmware archive: SHA-256 equals the one in the handoff file.
- Hardware branches 50 and 70 use identical screen software; the files we touch are identical too.
- K3343's iPhone program, driver, USB transport, start script and start-up list are byte for byte those of that Golf (MU1427).
- The guidance software passes all its own checks on K3343's files: 3,822 on the cluster messages, 2,235 on the start-up order, a whole
  drive from a simulated iPhone through K3343's real driver to the cluster messages, and 1,844 route messages over Wi-Fi with the
  same result as over the cable. Its comparison with the factory classes gives the same report as for the Golf.
- Installer: see `tests/` (every button, refusals, trial and fallback starts, a power cut before every file operation).
- An independent review looked for ways to leave the unit unusable; its findings are fixed and tested.
- Wheel: the table that turns wheel codes into keys was found in the second board's program `MIBRoot`; three new codes are dropped
  there. The helper that lets them through was tested on a real QNX 6.5 in an emulator with the table at its real address.
  It changes memory only, never a file or the flash.
- Wireless: K3343's Bluetooth class and menu code are byte for byte those of the MU1427 port that its author drives with since
  20 December 2026. All positions in the Bluetooth program pass the project's checker, and the libraries ran inside that program under emulation.
  Every other wireless program and library was compiled here twice with equal results.

## Taken from others, not verified by me

- The author's reports from the Golf (guidance, wireless) and from chrzanowy's car (wireless).
- `airplayd` (wireless picture and sound): the author's compiled file, pinned by hash. Rebuilding needs three source archives
  (libsodium 1.0.20, opus 1.5.2, faad2 2.11.4) that have not been downloaded.

## Only the car can tell

- Whether the Superb's MaxiDot draws the same arrows as the Golf's display; lanes, road name and exits are open there too.
- Whether the new wheel sends exactly the codes from the article in this car.
- Wireless: radio, Wi-Fi, picture, sound and microphone; whether arrows and music title also arrive over Wi-Fi.
- Timing and tools on the real unit (the script tests its comparison tool there before trusting it).
- Whether the update package is genuinely signed by the manufacturer.
- Apple Maps and Google Maps send turns over CarPlay. Waze does so in its iPhone beta ([report of 23 December 2026](https://github.com/chrzanowy/mhi2-aid-carplay/issues/7), digital cluster);
  not seen here or on a MaxiDot. `libcpnav` accepts route data from any app and logs the first 40 messages with the app name.
- K3343's Bluetooth program is another build than the Golf's, which is why the look-only test comes first.

## Researched and not built

### Sending old button codes from the unit to the cluster

Goal: the new wheel's Menu (`0x02`) and Back (`0x03`) should reach the cluster as the old `0x08`, without extra hardware.
Result: **not possible with software in the infotainment unit.** Two separate obstacles:

1. **Wrong line.** In this platform the cluster (J285) is on the convenience CAN and the infotainment unit (J794) on the infotainment CAN.
   The gateway (J533) reads the wheel over LIN and creates `0x5BF`
   ([VW self-study programme for the Golf 7](http://www.vaglinks.com/docs/ssp/VWUSA.COM_SSP_891143C_2014_Golf.pdf), page 46). Converters are therefore
   connected to the convenience CAN, at the gateway or the body control unit. We know of nothing that makes the gateway pass `0x5BF` back from
   the infotainment side (not measured in a Superb).
2. **The CAN processor will not send it.** Read from K3343's `V850app_MQB.bin`: message numbers are a fixed table of 97 entries. `0x5BF` is in it only
   for channel 1, the private line to the display. The one free slot on the car's channel belongs to diagnostics and accepts 21 fixed
   number pairs. Changing that means flashing the processor that also controls the unit's power, and obstacle 1 would remain.

The volume shown in the cluster is no counter-example: it is a message type (BAP) that the gateway is built to pass on.
No function was found among those messages that switches the cluster's menu.

### Other ways to the MaxiDot menus

Researched on 23 December 2026 in six separate directions. No owner was found who made the two dead buttons work on an analogue Škoda cluster by coding.

| Way | Finding | Verdict |
|---|---|---|
| Rocker on the wiper stalk | Manuals of 2015 to 2019: "Hold (up or down) - display main menu". Cars with a multifunction wheel often left the factory without the rocker. A genuine stalk plus coding of module 16 would be needed then; whether stalk and wheel work together is unknown | Look at the stalk first |
| The unit starts a route or call for a moment | Owners report that the display changes page by itself at both. That reaches navigation and phone only, and no way back to driving data is known | Test in the car, then decide |
| The unit reports audio, navigation or phone as "off" for a moment | On older Škodas the display then fell back to the menu list; a Golf 7 only showed a message | Test in the car, small chance |
| Own menu drawn inside the audio page | Possible with the texts the unit sends; never replaces driving data, assistance or vehicle pages | Fallback |
| Coding or data of gateway, cluster or steering column module | Every report says the gateway passes the press on and the cluster ignores it. No setting for menu codes was found | No |
| Cluster software update | Exists for one index (3V0 920 740 C and relatives to version 2700). Nobody reports a change of the buttons. A failed update can keep the car from starting | No |
| Cluster of model year 2021 | Škoda sold this wheel with analogue dials in 2020. Later immobiliser generation, so doubtful in an older car even at a dealer | Last resort |

`0x02` and `0x03` are not new codes: they are the Volkswagen group's "next screen" and "previous screen". `0x08` is "back", held it is "main menu".

### Album cover in the MaxiDot

Very probably not possible. The unit sends pictures to a cluster only over the optical MOST bus, on the cluster's request; no sign was found
that an analogue cluster is on that bus or has a place for a picture. Check without risk: green menu, engineering screen `MostInfo_prod`: if the
cluster is not listed there, the answer is no. Album name is already sent as a third line.
