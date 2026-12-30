# Columbus K3343 upgrade priorities

30 December 2026 · MHI2_ER_SKG11_K3343 / MU1433 · analogue MaxiDot

The most useful combination would be a native settings tile and a short performance report for each wireless session. Version 1.7.8 includes the 1.7.7 steering wheel voice option and the wireless changes below. The remaining proposals are independent.

## Optional Smooth module in 1.7.9

Superb → Superb_Controls → Superb_Smooth is off by default. It loads a separate jar on the next trial start. The wireless receiver, startup order, CPU clocks, heap and factory services are unchanged.

- The factory touch dispatcher creates a HashSet iterator for each input event. Smooth records the sole listener at registration changes and sends all seven input values directly to it. Zero or multiple listeners use the original loop. Registration still checks the factory listener type.
- Two UI scissor paths construct a translated rectangle just to calculate its overlap with another. Smooth computes that overlap directly, allocating only the result. It keeps the original per-axis empty intersection and overflow rules. Stencil clipping stays stock.

The build runs the original and patched code on a Mac with escape analysis disabled to expose allocations. The single-listener dispatch went from 40 to 0 bytes per call in this fixture. The clipping fixture, including the mock graphics calls, went from 136 to 104 bytes. The two patched drawing modes reproduced the factory result across 40,000 comparisons. This measures a narrow part of the interface. It does not predict total RAM, frame rate or time from a tap to a displayed frame. Phone video decoding remains separate.

Use `tools/build_smooth.sh` after building the wheel tools. The input firmware is pinned. The jar includes only three K3343 classes. No original firmware files are distributed in Git.

## Wireless changes in 1.7.8

I compared the packaged 1.7.7 wireless build with [mib2h-wireless main](https://github.com/mib2h/mib2h-wireless/tree/8ebfaa3) and checked [next](https://github.com/mib2h/mib2h-wireless/tree/6198974). Its [source record](https://github.com/mib2h/mib2h-wireless/blob/8ebfaa3/menu/SOURCE.txt) identifies the same upstream receiver release, with a different digital cluster producer. The [startup settings](https://github.com/mib2h/mib2h-wireless/blob/8ebfaa3/card/cp/start.sh) already match our 30 fps target and audio/video priority overrides. Our analogue MaxiDot needs route data, not a second map video stream.

The [menu change](https://github.com/mib2h/mib2h-wireless/blob/8ebfaa3/menu/change.py) adds 1.5 seconds to the normal wait with no phone. This can delay discovering a fresh session without a wake event. We retained the 500 ms interval, immediate input wakeups and existing connection guards.

Only three classes change inside the wireless jar. StandIn builds each touch command in one buffer. CpRuntime reuses the control packet and skips allocating an array for empty and single-item batches. WlRuntime compares up to 1 KiB of fresh session data to avoid parsing an identical report twice. Missing files and stale sessions clear the snapshot. No extra thread, retry, permanent log or user setting was added.

### Mac allocation comparison

Run `tests/compare_wireless.sh build/Superb-1.7.{7,8}/SUPERBMOD/superb/jars/wireless.jar` in Bash with both packages staged. The host JVM counted calling-thread allocations over 10,000 calls after warmup. The loopback listener received all 12,000 touch commands including warmup in each run.

| Operation | 1.7.7 bytes per call | 1.7.8 bytes per call | Reduction |
|---|---:|---:|---:|
| Unchanged session poll in TestWl | 1,725 | 242 | 86% |
| Single touch move and queue drain in TestCp | 561 | 289 | 48% |

These figures include fixture overhead. They quantify temporary allocations on this Mac only. The phone, QNX scheduler, unit JVM, decoder and display are outside the measurement. No in-car speedup or total RAM reduction is established.

### Factory navigation and speech

Leave both available at startup. The K3343 startup list controls initialization order. It does not expose a verified mechanism to load either service on first use. Both the speech arbitration path used by Siri and the cluster guidance path depend on factory services. Delaying their startup is separate from reducing running load. Keep the existing optional startup experiment unchanged.

## 1. Find the cause of lag before changing the receiver

Our wireless base already includes [chrzanowy 2.2.3](https://github.com/chrzanowy/mhi2-wireless-carplay/tree/4fa189a). Its receiver has adjustable queue age, frame rate, audio latency and jitter buffering. Its default 250 ms queue age is a stale-frame cutoff, not a fixed delay. Reducing it can increase dropped frames. Raising the frame rate can increase decode load.

Use Check every minute or Save logs now first. They summarize queue wait, dropped frames, audio underruns, loss and touch timing. For the next version retain the sample count, median and 95th percentile together, and separate startup from steady playback. A peak in a short session alone is weak evidence. [Receiver timing definitions](https://github.com/chrzanowy/mhi2-wireless-carplay/blob/main/airplayd/IPC.md) measure a qualifying tap to the next received frame. Decode and screen presentation take additional time.

| Observed together | First investigation |
|---|---|
| Phone response gets slower, queue wait stays low | Compare the same route wired and wireless. Check hotspot channel changes and whether the car is searching for nearby networks. |
| Queue wait and video drops rise together | Measure decoder pressure. Compare one reversible video profile while leaving audio buffering alone. |
| Sound breaks up with packet loss | Check radio contention before reducing audio buffers. |
| Factory menus also slow down while parked without a phone | Compare free memory and per-process CPU at idle, during connection and after disconnect. Look for sustained growth across sessions. |

[mib2h-wireless](https://github.com/mib2h/mib2h-wireless#the-hotspot) lists K3343 and describes the shared Wi-Fi radio. The existing base already pauses Wi-Fi client activity. Verify that actually happens on this train before adding another switch. A narrower 20 MHz channel is a possible trial in busy areas, with lower peak throughput. The project warns against installing alongside another wireless CarPlay stack. Its K3343 listing is not a vehicle test result.

## 2. Move everyday choices out of the green menu

[mib2h-settings](https://github.com/mib2h/mib2h-settings/tree/bc639b4) offers a native Add-on settings tile. Its VWG11 build lists SKG11 K3343. Verify the layout and back navigation on this screen first. Start with read-only values for the active phone, last connection result and enabled features. Then expose the existing independent switches, marking changes that require restart. Keep installation, recovery and rollback in the green menu. Hide heating on unequipped cars. Avoid installing another launcher over the current boot script.

## 3. Improve cold start independently of touch response

[CarPlay cluster startup measurements](https://github.com/elibosley/mib2-carplay-cluster#faster-start) are from another car. Our optional Fast setting already changes startup order. Compare ignition to first usable CarPlay frame with the same phone across cold starts. Include factory voice readiness and the time until a call works. Leave it off by default until the gain is repeatable. This changes startup order only.

## 4. Reduce trips to the car

[devkapa’s emulator](https://github.com/devkapa/mhi2-emulator) can help exercise factory screens and inputs. It cannot establish real iPhone CarPlay performance. [Phone courier](https://github.com/elibosley/mib2-carplay-cluster/commit/ec55eea) demonstrates transferring reports through an iPhone automation and a relay. A future version could export a redacted report on demand. A connection-triggered shortcut cannot explain a session that never starts. Keep automatic USB collection available. No relay or remote access is enabled.

## Compatibility boundaries

- [Voice button patch](https://github.com/y-batsianouski/mib2-voicecontrol-button-patch) targets K4525 and maps a tap to mute. Our implementation uses the K3343 wheel path and its own gesture timers. See [field notes](LESSONS.md).
- [mib2h-cluster-map](https://github.com/mib2h/mib2h-cluster-map) targets digital clusters. Keep the analogue MaxiDot on turn pictograms and short route text.
- [mib2q-performance](https://github.com/Matze89x/mib2q-performance) is an Audi MHI2Q display project. It provides no validated K3343 clock or memory profile. No K3343 overclock with reproducible thermal and stability evidence surfaced in the survey. Keep factory clocks and Java heap size.
