# Columbus USB integration notes

These observations apply to MHI2_ER_SKG11_K3343 / MU1433. Start with the [operator guide](IN-CAR.md) for normal use. This page explains the constraints behind it.

## What failed and how to tell the failures apart

| Observation | Evidence and limitation | What to preserve |
| --- | --- | --- |
| The Mac reported read-only media through the hub. A different 2 GB card was invisible in both Media and Update. | The host write state, head-unit media detection and package acceptance are different tests. Neither the card size nor FAT32 was proved to be the cause. | Check the physical volume, mount and write state before staging. Verify files from the actual medium. If the car cannot see it, investigate detection before editing scripts. Use the USB port that worked. |
| Update appeared to complete, then MENU only beeped. | The upstream final script creates SWDLScript.Result. That alone says nothing about whether the launcher link resolves at runtime. The combined installer also added size assumptions to activation. Correcting two checks did **not** make activation work. We did not isolate a single cause of the beep. | Keep stock installer and backup behavior. Prove activation by opening M.I.B. with the first stick present. Keep the two packages separate. Never infer success from the update summary alone. |
| Both Superb pages disappeared after removal and restart. | The USB page is external. In the K3343 parser test a dangling z_Launcher-sda0.esd prevented a later zz_superb.esd from loading. This reproduces the symptom without deleting the installed files. | Install y_superb.esd before the link. Test with the target both present and absent. Check installed status before reinstalling. Repair only moves the installed page and preserves settings. Confirm on a real cold start with both sticks out. |
| A feature could work in a group but fail alone. | Early startup previously depended on CarPlayRoute from the navigation package. A successful combined run masked that dependency. | Keep EarlyBoot independent. Exercise each feature alone and all combinations. Arrows brings its own guidance dependency. Panel keys must work without wheel remapping. |

## Boundaries for future changes

- **Transport.** The upstream [V3.6.0 source](https://github.com/Mr-MIBonk/M.I.B._More-Incredible-Bash/tree/V3.6.0) selects USB with the SD slots empty. Keep the literal filename Launcher-sda0.esd. Only the mount prefix changes from /net/mmx/fs/sda0/ to /net/mmx/fs/usb0_0/ in relevant text. A global rename also breaks the selector. Leave _Swdlautorun.txt inactive. A different USB socket may mount elsewhere. [Discussion 846](https://github.com/Mr-MIBonk/M.I.B._More-Incredible-Bash/discussions/846) is background, not a compatibility guarantee.
- **Scope.** The reference archive has 236 files and 95 path-only changes. Its standalone speech backup points at an absent backupplus_speech.sh. Use the three documented backups. Do not mix in other versions, enable unrelated upstream options or assume every stock menu item was exercised.
- **Evidence.** Verify upstream blobs and release manifests on the Mac. Preserve firmware and restore integrity checks. Avoid fixed sizes for live output based on one car. A nonempty backup is necessary but does not prove restorability. When a comparison fails, record the path, expected value, observed value and version before changing the test.
- **Runtime.** Test QNX shell behavior with ksh and the available target utilities. Keep menu scripts ASCII with LF. Desktop GNU utilities and the host filesystem do not model the unit. Treat the Bluetooth test as a startup change. Process survival for 90 seconds cannot establish two-way audio or Wi-Fi pairing.
- **State.** One setting may share code or keys with another. Confirm commits the combination. An unconfirmed restart falls back to factory startup and leaves the add-on installed. Test OFF, Retry and removal as well as ON. Never write vehicle data or logs into the repository.

## Regression checklist

From the repository root, after staging both directories as in [installation](install.html), run the USB verifiers, then run these targeted checks.

```sh
tests/test_menu.sh build/Superb-1.7/SUPERBMOD
python3 -IB tests/test_superb_upgrade.py build/Superb-1.7/SUPERBMOD
```

Check page discovery with and without USB, repair with active settings, preserving active 1.6.2 settings during upgrade, log export and all 64 on/off combinations. The parser can report the dangling link itself. The assertion that matters is whether the internal page still loads. These tests exercise loading and state transitions. They cannot verify audio, display behavior or timing on the car.

Before calling a release car-tested, record the train, version, port, installed status and result after restart with both sticks out. Trial each changed feature while parked. Capture the exact failing action, elapsed time, last visible message, actions.log and status.txt from the newest SuperbLogs-N. Keep originals private and redact identifiers from any report. If the menu never opens, record that separately. The add-on cannot export a failure that occurred before its scripts ran.

## K3343 second PIN after Bluetooth code confirmation (27 December 2026)

The user saw “Zadání PINu uživatele” after confirming matching numbers, a persistent “Čekejte prosím” (“Please wait”) overlay at the top after PIN submission, failed Bluetooth connection and a CarPlay offer without a working session. Manual Wi-Fi association succeeded. No in-car trace was on SUPERBMOD. All 41 files matched the local 1.6 package.

The underlying interface still appeared partly active while the overlay blocked all touchscreen input. Treat this as a separate observation from failure to pair. A pending dialog is plausible. The observation alone cannot identify the waiting service, establish that the PIN was wrong or prove that the entire unit crashed. The owner confirmed that it never cleared on its own and a unit restart was required. Version 1.6.2 reports wireless and startup events, but cannot see the dialog or touch input. A photo and elapsed time are needed to correlate them.

- In K3343 app.img, the skin1 i18n resources put “Zadání PINu uživatele” (cs_CZ.res, UTF-16LE) in the Bluetooth group, corresponding to “Enter user PIN” in en_GB.res and “Benutzer-PIN eingeben” in de_DE.res. SIM PIN and matching-code prompts have other entries. This identifies the prompt family. It does not identify which device requested it or why.
- [Other Superb owners](https://www.briskoda.net/forums/topic/468635-user-pin/) reported a PIN and a wait requiring a restart in 2019. A [Discover Pro owner](https://www.motor-talk.de/forum/staendig-pin-abfrage-bei-discover-pro-seit-ios-13-1-t6718251.html?page=1) described an indefinite top bar and unusable controls after submission. [Some Superb owners](https://www.briskoda.net/forums/topic/468635-user-pin/page/2/) resolved the prompt by pairing again during the iOS 13 era. These reports do not establish the cause on MU1433. That makes a factory pairing problem plausible. The user already retried after deleting pairings.
- The [upstream first pairing issue](https://github.com/chrzanowy/mhi2-aid-carplay/issues/11) involved waiting for an iPhone to initiate. The 2.2.3 bridge in this package can open a channel to a connected phone after a two-second delay. See client_init, WLCP_BTHOOK_CL_DELAY_MS and cl_tick in bthook/wlcp_bthook.c. This is a separate iAP2 connection. It is plausible that its timing matters, but the PIN has not been reproduced on a bench. Disabling that attempt may also prevent CarPlay entirely.
- 1.6.1 adds USB diagnostics and an opt-in comparison using the upstream bt-client switch. No compiled Bluetooth code changed. Export first, before deleting settings or cycling the unit. Compare the last mode, service query, channel, authentication, Wi-Fi and receiver events within each log. The files are independently rotated and do not form one global timeline. A factory screen start alone cannot establish what Bluetooth did earlier in that boot. Use Wireless OFF and restart for a clean control if needed.

## Automatic USB reports in 1.6.2

An inserted USB menu page is a definition, not an insertion event. The existing screen startup hook only runs with a feature selected. Avoid permanent startup changes for logging alone. The collector runs separately from startup, checks for a marked kit on usb0_0 and copies redacted snapshots approximately every 30 seconds. No network service or Bluetooth setting is involved.

Check the first save, late insertion, safe ejection, reinsertion and a restart in the real car. Host tests cannot prove QNX background lifetime or USB mount behavior. A report ending in the end marker is a completed snapshot. Prefer Latest.txt, then Previous.txt. Ignore Writing.tmp. If missing, collect a numbered manual export before changing settings. Never interpret a missing label as proof an event did not occur. Unknown vendor messages are excluded. The on-unit files rotate, and the wireless sources use different clocks. Note the exact screen and sequence of actions when reporting a fault.

## 1.7 · Guidance, wireless and upgrades

The Superb showed a turn over USB and cleared it when the phone ended guidance. The old wheel shortcuts moved Columbus between screens, and the previous focus request left the turn visible. 1.7 uses the cluster stop path and restores the current guidance on request. The [analogue Golf implementation](https://github.com/elibosley/mib2-carplay-cluster) supports both transports. The Superb still needs in-car confirmation of the new controls.

The 1.6.2 reports recorded three receiver session starts, repeated start requests and two hotspot departures. They contain no turn data or timing that could attribute a departure to a particular cable change. In a replay, wireless route status (0x5201) supplied ETA and distance while the corresponding maneuver (0x5202) was missing. A matching turn restored the arrow. Never reuse a previous cable arrow to fill that gap. The reports now record route source and presence of maneuver data, without road names or coordinates. A snapshot after guidance ends cannot reconstruct a lost turn.

Bluetooth plus Wi-Fi does not prove a CarPlay session exists. Recovery uses the [wireless receiver](https://github.com/chrzanowy/mhi2-wireless-carplay) to request the screen for an existing session or reset its services when absent. Automatic negotiation is unchanged. The phone can still decline. Do not remove pairings or repeat Bluetooth setup during a normal upgrade.

A [digital e-Golf cluster](https://github.com/chrzanowy/mhi2-aid-carplay/blob/main/docs/en/16-native-speed-limits.md) showed speed limits from native map data. The analogue MaxiDot has no verified equivalent here. Camera warnings would need a separate location source and direction matching. Neither is included. Never repurpose the next-turn field for an unverified warning.

Keep active 1.6.2 features selected for Install. Allow the card and installed-file checks to finish. An interrupted upgrade can be resumed with the same stick. Confirm one successful trial of the whole new set. A Bluetooth compatibility probe left unfinished requires Wireless OFF and a restart first.

## 1.7.1 · Wireless turn mismatch

In the Superb, 1.7 Back and Menu successfully hid and restored guidance. The heat button worked too. Google Maps over wireless showed the next distance and ETA while the instrument display kept a straight arrow and current street. No equivalent wired failure was reported. Preserve those working controls. Compare [the incoming and mapped fields](MAXIDOT-RESEARCH.md) before attributing an arrow error to the phone or the cluster. An index collision reproduced in the 1.7 wireless reader explains lost details, but no recording yet proves it caused this particular drive.

## 1.7.2 · Wireless CarPlay after cable removal

An earlier report showed the wireless session up. A later report showed the startup guard had selected factory operation and the wireless bridge was disabled. The reports also include repeated start requests. These observations cannot establish the state during a particular blank SmartLink screen. When Installed status says factory after quick restarts, use Superb_Recovery → Retry and restart once. Leave the startup protection in place.

The [upstream Bluetooth bridge](https://github.com/chrzanowy/mhi2-wireless-carplay/blob/main/bthook/wlcp_bthook.c#L2024-L2047) allows a fresh attempt after USB releases the receiver, even when Bluetooth stayed connected. Start wireless CarPlay uses that request only with no session, the receiver listening and client mode enabled. It never pages a disconnected phone. The bridge may decline, including when a channel is already open. The existing recovery option can reset the receiver if there is no session. Neither action removes pairings.

The existing background watcher makes one conditional attempt about two minutes after startup without needing the USB stick. It skips factory fallback, disabled or pending Bluetooth, custom policies, an existing session, a disconnect request, a busy or disabled HMI, and previous manual requests. The upstream retry limits still apply. The session file can contain only a hotspot hint. Treat that as idle, even when the file exists. The report distinguishes request submission from bridge decisions. [Apple also recommends Auto-Join](https://support.apple.com/en-gb/105109) on the CarPlay Wi-Fi network. No app can guarantee acceptance by the phone.

## 1.7.3 · Recovery during driving

The returned stick recorded 1.7.1. Its wireless interruptions predate the 1.7.2 automatic Start request. A connected snapshot and a separate listening snapshot cannot establish the cause of a dropout. The [wireless receiver](https://github.com/chrzanowy/mhi2-wireless-carplay) already includes client Wi-Fi pause and authoritative DHCP in this build. Check live conditions before changing buffering or radio settings.

The existing 30-second watcher records one decision in RAM per boot, including across watcher restarts. Around the fourth interval it can ask for one Bluetooth reopen. Observed progress, a session, a disconnect or a prior manual request can suppress it. Sampling cannot see every short event. No automatic receiver reset runs. The receiver has its own negotiation and retry behavior.

During export, numeric peaks from the latest retained receiver session summarize video drops, audio underruns and loss, queue wait and touch latency. Touch is the largest reported interval p95, not a whole-drive percentile. A dash means no usable measurement. A missing line means statistics were unavailable. No additional continuous sampler runs. See [MaxiDot and heater findings](MAXIDOT-RESEARCH.md) for what the display can show.

## 1.7.4 · Start when ready

This release removes the 1.7.2–1.7.3 delayed request. The USB watcher only collects logs. The [Bluetooth bridge](https://github.com/chrzanowy/mhi2-wireless-carplay/blob/main/bthook/README.md) already initiates the CarPlay channel on a known phone link. The [wireless receiver](https://github.com/chrzanowy/mhi2-wireless-carplay) negotiates Wi-Fi, waits for hotspot readiness and handles retries. A cable release can initiate a fresh Bluetooth reopen without a new phone pairing.

The 1.7.1 reports show repeated start requests, hotspot departures and successful streaming sessions across multiple starts. The last snapshot was a trial. A later factory fallback can also prevent wireless startup if a trial was left unconfirmed. These observations cannot identify which failure affected any particular reconnect. The 90-second stability requirement applies to saving a Bluetooth trial, never to using CarPlay.

Start wireless CarPlay requests the screen for a live session. It uses a numeric writer ID distinct from the JVM and a sequence number as in the [HMI protocol](https://github.com/chrzanowy/mhi2-wireless-carplay/blob/main/hmi/DESIGN.md). Without a session it requests one standard channel reopen when listening. The bridge can decline, especially if a channel is already open. No automatic reset or phone paging is added. Reports include timing between recognized wlcpd events, DHCP and client scan messages when available, and more specific reopen decisions.

## 1.7.9 · Optional Smooth module

A new jar changes the file set for the first time since the original USB kit. Only the pinned smooth.jar may be absent from an older verified stick. A conflicting file blocks the update. Interrupted upgrades can resume using the original manifest until the last write.

An unconfirmed trial is single use. Confirm the working selection before changing another feature. Returning to a previously consumed trial otherwise starts the stock interface. The gesture and drawing checks use the K3343 classes. Recheck both before porting. See [measurements](UPGRADES.md).

## 1.7.8 · Wireless responsiveness

The latest project name and release date do not identify a faster decoder. Check its receiver source, build and actual configuration. On K3343 the existing wireless base already has a separate urgent input path. Keep its full session poll independent of touch traffic. Compare fresh file bytes before reusing a parsed session. File timestamp and length alone can miss a replacement. Preserve stale and missing file handling.

A lower host allocation count cannot establish screen latency or a smaller resident heap. See [measurements](UPGRADES.md).

## 1.7.7 · Voice button

K3343 maps DSI 50 to listener 15. Both keyboard 4 (wheel) and 13 (dash) use it. Changing listener 15 globally would affect both. Key 268 is an unrelated assist control. Preserve the unit’s 500 ms multipress timer and 600 ms long threshold. Swap only the classified wheel events with active CarPlay. The stock key lock still sees them. With the optional switch enabled a tap yields 352, 349, 350 and a hold yields 352, 353. These are HMI events. Hearing Siri respond requires a live phone. See [research and next steps](UPGRADES.md).

## 1.7.6 · SmartLink and wheel keys

A Bluetooth connection and a Wi-Fi association can coexist with the USB prompt. The K3343 SmartLink main view is Sm_B005. Its entry can also happen without a tap. Queue one request on the existing wireless thread, coalesce duplicates and recheck the session there. An offered phone uses the existing connect command. With no session and a listening receiver, the bridge decides whether a Bluetooth reopen is possible. Never restart the receiver on view entry. The stock USB prompt stays available.

The retrofit mapping predicts key 372. Its physical location remains unconfirmed. Keep the mapping opt-in and leave key 268 alone. Loading the key handler for a shortcut must never activate the climate popup.

## 1.7.5 · Wheel icon

Opening the seat popup and showing its wheel control are separate decisions. The previous callback test verified popup 569 but did not exercise the visibility rule. The heating build now runs the generated display script directly as well. Keep the vehicle’s actual availability, activation and tap checks independent. See [the K3343 display trace](MAXIDOT-RESEARCH.md) for the factory inputs and the two-byte change.

## Performance audit of 1.7.9 on K3343

### Touch service retention

The factory key panel subscribes to DSI attribute 20 (GESTURE2). Each
`AslTargetSystemKeyPanelHandling.updateGesture2` call with an InputManager
reference asks the bundle for the service to decide whether to use the
fallback touch path. K3343's `BundleInfo.getService` appends the reference to
`servicesInUse` before resolving it. The handler never releases it.
Repeated references keep growing the backing array for the bundle lifetime.

The Mac probe invoked that method 100,000 times with a registered placeholder
and the real K3343 registry. Factory, keys.jar and wheel.jar each added
100,000 list entries for one service. Smooth alone loads the factory handler.
A separate control pairing every acquisition with `ungetService` retained zero.
This measures list entries, not distinct managers, physical taps or elapsed
time in the car. Hardware startup and the absent-manager branch are outside
the probe.

Run from the repository root with a local converted firmware JAR and JDK.

```sh
(
  set -e
  d=$(mktemp -d)
  trap 'rm -rf "$d"' EXIT
  j=firmware/x/lsd-k3343.jar
  javac -cp "$j" -d "$d" tools/java/GestureRetention.java
  for overlay in smooth keys wheel; do
    java -cp "build/Superb-1.7.9/SUPERBMOD/superb/jars/$overlay.jar:$d:$j" GestureRetention 100000
    java -cp "build/Superb-1.7.10/SUPERBMOD/superb/jars/$overlay.jar:$d:$j" GestureRetention 0
  done
)
```

Prioritize a local release after the presence check. Preserve service
availability changes and fallback coordinates. Account for all handler
variants and class loading order. Avoid a global registry change or caching
a stale manager. Verify that every variant returns to baseline, including
with a second legitimate consumer. Measure actual callbacks before estimating
memory saved per drive.

### Automatic diagnostic export

With an enabled stick, `_auto_save` builds the report before comparing it
with Latest.txt. The watch loop sleeps 30 seconds between passes. Each
wireless scan can classify 12 × 2,000 lines to keep 64 events per file.
A Mac /bin/ksh benchmark of `_diag_wl_export` alone (median of five fresh
processes per case) took 2.4 ms with files absent, 832 ms at 500 lines per
file and 3.40 s at 2,000. Each synthetic file began with one RFCOMM event
followed by unrelated 54-byte lines. These are elapsed times on the host,
not QNX CPU percentages or evidence of dropped frames. With no enabled
stick the target check skips the export entirely.

First investigate skipping reclassification of unchanged rotated logs.
Preserve ordering, redaction, same-size replacements, rotation and read errors.
Do not persist raw logs or rely solely on timestamps.

### Wired guidance workers

The packaged libcpnav.so matches the navigation build (SHA-256 prefix
`db4f7bead37c0395`). Its cpnav.c maybe_start creates a default joinable
worker on eligible links. The worker exits after a bounded loop. The library
imports pthread_create and has no join or detach path. [QNX thread lifetime](https://qnx.com/developers/docs/6.5.0SP1.update/com.qnx.doc.neutrino_lib_ref/p/pthread_create.html)
requires one of those operations for full reclamation. Create detached
workers in a future native build and verify repeated link cycles within
one mm-ipod process. The wireless route uses a separate producer.

### Changes to avoid without device measurements

The wireless receiver stays open on detach and is reused. Review found no
evidence of a new persistent receiver per reconnect or growing factory
CarPlay listener counts. The route reader polls every 500 ms and closes
its stream. Slowing it could delay the first instruction. Leave receiver
lifetime, polling cadence and native navigation and voice services unchanged
until device traces show a benefit.


## 1.7.10 follow-up

With another consumer holding the service, every patched handler returned
to the original list size after 100,000 calls. The factory path grew by
100,000 entries. The handler retains the original result across a single
ungetService call. The null reference branch still skips both operations.
This is a memory fix. On the Mac, five JVM runs with 20,000 warm-up calls
and 100,000 timed calls gave medians of 42 ns before and 46 ns after.
The calling thread allocated about 1.67 MB before and a median of zero
bytes after during that interval. Array growth depends on the starting
capacity. The in-car event rate, pause times and perceived latency remain
unknown.

The boot script no longer starts a report collector. Inserting a stick
alone does no report scanning. Check every minute requests up to ten reports,
with 60 seconds between scans. It ends on a missing target, failed save or
completion. The USB marker identifies the destination. Existing receiver
logs and action history retain their normal limits. Manual export is
available independently. Avoid adding a cache of raw wireless data.

The wired library now detaches each successfully created route worker.
The real driver harness also needs to resolve pthread_detach to the host
pthread implementation. The 1.7.10 library (SHA-256 prefix
`b8f08e6a9e675947`) passed the K3343 driver replay, including 3,600 simulated
seconds of guidance with stable file descriptor counts. A separate host
replay detached 1,000 successful starts exactly once each and skipped
duplicate starts and failed creation. These checks cover resource handling
and route output. They cannot establish a frame rate improvement.

An interruption between installer renames leaves only superb.old as a
recoverable copy. Remove must refuse at that point. Press Install again
with the same USB before removing. The power-cut simulation checks that
the guard preserves the backup and that recovery then permits a complete
return to factory files.
