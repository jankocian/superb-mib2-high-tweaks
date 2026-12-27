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
tests/test_menu.sh build/superb-usb16
python3 -IB tests/test_superb_upgrade.py build/superb-usb16
```

Check page discovery with and without USB, repair with active settings, refusal to overwrite active settings, upgrade, log export and all 64 on/off combinations. The parser can report the dangling link itself. The assertion that matters is whether the internal page still loads. These tests exercise loading and state transitions. They cannot verify audio, display behavior or timing on the car.

Before calling a release car-tested, record the train, version, port, installed status and result after restart with both sticks out. Trial each changed feature while parked. Capture the exact failing action, elapsed time, last visible message, actions.log and status.txt from the newest SuperbLogs-N. Keep originals private and redact identifiers from any report. If the menu never opens, record that separately. The add-on cannot export a failure that occurred before its scripts ran.
