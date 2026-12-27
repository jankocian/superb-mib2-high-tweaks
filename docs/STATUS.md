# Status · Superb 1.6

The USB M.I.B. launcher opened in the reference car. The add-on was visible with the stick inserted on 1.5. The 1.6 repair passed the K3343 parser and simulated upgrade checks. Persistence after removal and the feature trials still need confirmation in the car. See [field notes](LESSONS.md).

## Requested features

| Request | State |
|---|---|
| Green menu page with on/off buttons | Built. Uses the factory menu's own extension mechanism; run through K3343's own menu code. |
| CarPlay navigation on the MaxiDot | Built, off by default. Software of elibosley/mib2-carplay-cluster, only the folder name in its launcher changed, reported working on 20 December 2026 in a Golf with analogue dials, over the cable and wirelessly. |
| Phone music title on the cluster | Part of the same software (CarPlay and Android Auto). For CarPlay its author found that the factory already shows it. |
| Android Auto navigation on the MaxiDot | Part of the same software; its author has not reported it for analogue dials. |
| CarPlay earlier after a cold start | Built, off by default, needs its own trial start. Code of elibosley/mib2-carplay-cluster (`FastStart`), with a standalone start path when navigation is off. Its order test passes on K3343's own start list (2,235 checks). Nobody has run it in a car; the gain (about 22 s instead of 39 s) is its author's forecast. The only [documented in-car change of a start order](https://github.com/chrzanowy/mhi2-aid-carplay/blob/main/docs/en/14-fast-start-audit.md) moved other parts, gained 3 s and cost the factory navigation in that start. Advice: off until its author reports his trial. |
| NAV, PHONE and MEDIA open CarPlay | Built, off by default. Idea from elibosley/mib2-carplay-cluster, own shorter code. 51 checks with K3343's own key, CarPlay state and mode handling code. Which app the iPhone opens for `maps:` and `nowplaying:` is up to iOS and was not tested. |
| Wireless CarPlay | Built for K3343 from chrzanowy's 2.2.3 source, off by default, one-start Bluetooth wrapper test first. Tested on the computer inside K3343's own Bluetooth program (emulated). One program, `airplayd`, is still the author's compiled file. |
| Wireless Android Auto | Not built. The unit's Android Auto program (`gal`) has only a USB connection. The one open project we found for this family (MIB STD2) uses parts that MIB2 High does not have. It would be new development, not a port. |
| New steering wheel buttons | Built, off by default. Own work: no other project does this. Assist keeps its factory behavior. Menus inside the small display belong to the cluster: some clusters understand the new buttons, others need a converter. |
| Arrows move the cluster menu (`wheelmenu bap`) | Built, off by default, desk-tested (`TestClusterNav`). The two arrows drive the cluster's CarPlay nav page by re-poking the overlay's own navigation focus — no new CAN frame, no gateway change. Reach: navigation page + Back to trip view only. See [WHEEL-MENU.md](WHEEL-MENU.md). |

## Verified here, on this computer

- Firmware archive: SHA-256 equals the one in the README.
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
- Apple Maps and Google Maps send turns over CarPlay. Waze does so in its iPhone beta ([report of 23 December 2026](https://github.com/chrzanowy/mhi2-aid-carplay/issues/7), digital cluster);
  not seen here or on a MaxiDot. `libcpnav` accepts route data from any app and logs the first 40 messages with the app name.
- K3343's Bluetooth program is another build than the Golf's, which is why the one-start Bluetooth wrapper test comes first.
