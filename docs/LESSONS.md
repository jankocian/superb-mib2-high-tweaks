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
tests/test_menu.sh build/Superb-1.6.2/SUPERBMOD
python3 -IB tests/test_superb_upgrade.py build/Superb-1.6.2/SUPERBMOD
```

Check page discovery with and without USB, repair with active settings, refusal to overwrite active settings, upgrade, log export and all 64 on/off combinations. The parser can report the dangling link itself. The assertion that matters is whether the internal page still loads. These tests exercise loading and state transitions. They cannot verify audio, display behavior or timing on the car.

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
