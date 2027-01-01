---
title: Benchmarks
---


Intel Core i9-14900F (8 performance cores + 16 efficiency cores, 32 logical
processors), NVIDIA graphics, iOS 27.0.1, and 8 guest CPUs by default.
The 6- and 4-CPU runs below override that default.

From the repository root in Windows PowerShell 5.1, start a fresh phone with
frame statistics enabled, then benchmark it:

```powershell
$env:REIMS_VGPU_STATS = '1'
app\vphone.cmd -VM <folder>
python tools/bench.py --vm <folder> --label baseline --settle 360 --runs 3
```

Use launcher switch `-AllCores` to compare unrestricted host affinity, or `-Smp 6`
or `-Smp 4` to compare guest CPU counts. Results are saved to
`_work/bench/<label>.json`. The files of every run in this document are kept in
[`docs/benchmarks/`](https://github.com/atomsprout/vphone-windows/tree/main/docs/benchmarks). The benchmark measures Home-screen idle CPU over 30 s,
five app launches and relaunches after termination, and 10-second Settings scrolls.
Use a fresh boot for first launches unused since boot; the affinity comparisons
marked no reboot did not do this. `--runs N` repeats scrolling (default 1),
reporting each run and the mean.

The fixed benchmark samples the screen through QMP while a worker sends the launch
RPC. It keeps the frame just before launch as a reference and reports `appeared`
(more than 30% of sampled pixels differ from that reference), `settled` (last
sample-to-sample change above 0.5% before 1.5 s without such a change), and `rpc`
(control call return), in seconds from starting the call. It samples an 8-by-8
pixel grid with a 12-level per-channel tolerance, targeting 20 samples/s, and caps
screen observation at 45 s. A missing appearance or unconfirmed settling is -1.
Small Home-screen animations such as the Clock hand do not count as appearance.
Screen sampling itself costs CPU.

Idle cores means host CPU time per wall-clock second (1 = one fully occupied logical
processor). These saved runs are from December 5-6, 2026, on the one test machine.

## Switching between running apps on an iPad mini

On 2027-01-01, Windows 11, Core Ultra 9 275HX on AC power, 32 GB, GeForce RTX 5070 Laptop,
vphone-windows 0.6.2, 8 GB, default placement and background services. A copy
of an iPad mini made with 0.6.1, iPadOS 27.0.1 (24A446), 1488 x 2266.

### Opening the app list and returning to the previous app

With five guest CPUs, the app list had 255 entries.
Each page costs a fresh enumeration. The Windows shell's `Get-VphoneApps` needed two calls
with the default page size of 200 and one with a limit of 1,000. Both returned the same bundle
IDs. Time in seconds for the function, two runs each, in the order original, changed, changed,
original. The dialog itself is outside the timing.

| vphoned | Default page size | Larger page |
| --- | --- | --- |
| 2.20.0 | 3.44, 3.33 | 1.68, 1.69 |
| 3.6.1 | 2.05, 1.75 | 0.95, 0.93 |

With six guest CPUs, **Phone > Previous app** sent Command-Tab through `input.key` while the
screen sampler held the QMP connection. Six menu selections per service switched between
SwiftUI Calculator and Block Drop. The foreground bundle and PID matched on all twelve.
Block Drop was in play and both windows had similar light backgrounds. The picture comparison
sometimes matched before the switch, so this check reports no menu timing.

### Opening a running app through vphoned

With eight guest CPUs in one boot, alternate SwiftUI Calculator and Block Drop with `apps.launch`.
Block Drop was on its game-over screen, which looks quite different from Calculator.
Use four sets of ten requests, first with the original vphoned (2.20.0), then two sets with
3.6.1, then restore the original for the last set. Both apps kept their process IDs.
The foreground bundle and PID
matched after every request. Leave out the first pair in each set. These are medians in seconds
for the remaining 16 switches per service. [All four sets](https://github.com/atomsprout/vphone-windows/blob/main/docs/benchmarks/ipad-switch.json).

| vphoned | First large picture change | Picture close to final | Launch reply | Separate foreground query |
| --- | ---: | ---: | ---: | ---: |
| 2.20.0 | 3.98 | 4.69 | 7.16 | 2.72 |
| 3.6.1 | 1.17 | 1.64 | 2.48 | 0.10 |

Sample the QMP picture about every 160 ms on a 12-pixel grid, starting at the launch request.
The first column counts a change in over 30% of samples by more than 18 in any colour channel.
The second is the first frame with fewer than 9% differing by more than 30 from the picture
after foreground verification. The last column times the query itself. It is separate from the launch reply.

The original service's two sets had median launch times of 8.60 and 6.47 seconds, so warm-up or
other load mattered too. These figures cover the control call between running apps on this one machine.
They do not measure a tap, a cold launch or an iPad keyboard shortcut.
[How to try the service on a copy](command-line.md#try-a-newer-control-service-on-a-copy).

## Early launcher and service-profile runs

In this table, scroll average and minimum are frames/s. App cells are settled
seconds: first / again after termination.

**Only in the early runs in this section, launch numbers include the control call's own delay: screen
sampling began only after the RPC returned. This bug is now fixed in tools/bench.py.
The recorded launch times are an upper bound and insensitive to changes; idle and
scroll measurements are sound. Rerun launches before judging small differences.**

| Label | Note | Idle cores | Scroll avg | Scroll min | Settings, s | Safari, s | Notes, s | Calendar, s | Maps, s |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| baseline-1 | 0.1.1 defaults, about 6 minutes after boot | 0.69 | 65.3 | 30.0 | 6.3 / 6.08 | 5.43 / 6.56 | 5.45 / 7.61 | 5.42 / 4.63 | 4.89 / 4.52 |
| allcores-a | all 32 logical processors, no reboot | 0.6 | 64.0 | 9.0 | 4.97 / 5.24 | 11.86 / 4.86 | 5.5 / 5.58 | 4.64 / 4.5 | 9.87 / 4.66 |
| pcores-a | pinned to 16 performance-core threads, no reboot | 0.84 | 72.0 | 70.0 | 4.62 / 4.61 | 7.34 / 6.07 | 5.89 / 6.21 | 4.73 / 4.67 | 5.33 / 4.79 |
| allcores-b | all 32 logical processors, no reboot | 0.39 | 68.3 | 38.0 | 4.64 / 4.57 | 10.34 / 9.02 | 7.0 / 5.99 | 4.72 / 4.55 | 7.7 / 4.68 |
| pcores-b | pinned to 16 performance-core threads, no reboot | 0.7 | 71.8 | 67.0 | 4.64 / 4.5 | 8.55 / 7.58 | 5.56 / 6.06 | 4.85 / 4.58 | 7.43 / 4.54 |
| smp8-6m | 8 guest CPUs, 6 minutes after boot | 0.58 | 69.9 | 38.0 | 5.41 / 4.6 | 4.72 / 6.87 | 5.36 / 5.46 | 5.92 / 6.05 | 4.73 / 6.21 |
| smp6-6m | 6 guest CPUs, 6 minutes after boot | 1.19 | 74.1 | 73.0 | 5.56 / 4.55 | 5.99 / 9.79 | 7.12 / 7.14 | 5.65 / 6.21 | 4.83 / 4.89 |
| smp4-6m | 4 guest CPUs, 6 minutes after boot | 0.36 | 74.0 | 71.9 | 5.41 / 4.72 | 9.31 / 7.61 | 8.97 / 6.63 | 6.49 / 5.01 | 4.49 / 9.68 |
| untrimmed-12m | default services, 12 minutes after boot | 0.58 | 73.9 | 71.0 | 6.17 / 4.74 | 5.66 / 8.62 | 5.71 / 6.87 | 5.83 / 6.04 | 4.47 / 4.36 |
| trimmed-12m | trimmed services, Weather kept, second boot, 12 minutes after boot | 0.41 | 71.5 | 67.0 | 5.76 / 4.59 | 5.99 / 16.33 | 5.83 / 7.23 | 6.04 / 4.8 | 4.84 / 4.63 |

Pinning QEMU to the 16 performance-core threads is adopted by default. In the
paired affinity runs, scroll averages rose from 64.0-68.3 to 71.8-72.0 frames/s,
and the slowest second rose from 9-38 to 67-70. Recorded launches show no clear
improvement, subject to the caveat above. `-AllCores` disables pinning; non-hybrid
CPUs, multiple processor groups, and detection failures keep the existing affinity.

With few performance cores, pinning all of QEMU to them starves the graphics and disk threads. reiasu2
measured this in [pull request 7](https://github.com/atomsprout/vphone-windows/pull/7) on a Core Ultra X7 358H
(4 performance, 8 efficiency and 4 low-power cores; Intel Arc B390; 4 guest CPUs; QEMU from 0.5.2): the
average of three Settings scrolls was 58.6 frames/s with everything on the performance cores and 69.8 with
only the guest CPUs and the main thread there. Single runs varied: a separate ten-second scroll gave 71.3
and 72.1. Version 0.5.5 places threads the same way but does it inside QEMU; that version was not measured
on such a processor. The test PC has enough performance cores and works as before.

Reducing the guest to 6 or 4 CPUs is not adopted: no faster launches overall, and
some slower. For example, Notes first launch was 5.36 s with 8 CPUs, 7.12 with 6,
and 8.97 with 4. The default stays at 8; the launch caveat still applies.

For trimmed services, run `python app/vphoned.py services trimmed`, reboot, and
wait at least 12 minutes before benchmarking so background activity can settle.
Generativeexperiencesd and Weather are kept by default; `--allow LABEL ...` keeps
additional daemons, and `--no-weather` removes Weather from the default allow list.
`python app/vphoned.py services none` restores disabled daemons at the next boot.

Compared with `untrimmed-12m.json`, `trimmed-12m.json` used 0.41 rather than 0.58
host cores at idle, a saving of 0.17 cores (about 29%). Scrolling was the same
within noise: 71.5 versus 73.9 frames/s on average, with minima of 67 versus 71.
The Weather widget and Safari still worked. The first boot after trimming answered
in 43 s instead of about 60 s. The saved launch times have the caveat above.
This is a modest idle saving; trimming is offered as the command
`vphoned.py services trimmed` and is not applied automatically.

## Normal and optimized builds

These four runs use the fixed `tools/bench.py`: iOS 27.0.1, 8 guest CPUs, six minutes
after a fresh boot, trimmed background services, QEMU pinned to performance cores.
Timing starts at the launch control call, without the tap animation. `Appeared` is
when more than 30% of the screen differs from the home screen; `settled` is the last
visible change, using the sampling thresholds above. Sampling runs during the call,
so the early runs' control-call delay caveat does not apply.

Launch columns are means over Settings, Safari, Notes, Calendar and Maps, in seconds:
appeared / settled. Scroll is frames/s. Source files are `docs/benchmarks/normal-a.json`,
`opt-a.json`, `normal-b.json` and `opt-b.json`.

| Build | First launch appeared / settled, s | Launch again appeared / settled, s | Idle cores | Scroll frames/s |
|---|---:|---:|---:|---:|
| Normal (asserts on, -O2), run a | 4.01 / 4.28 | 3.52 / 3.80 | 0.43 | 70 |
| -O3, asserts off, run a | 4.05 / 4.64 | 3.24 / 3.61 | 0.40 | 75 |
| Normal, run b | 4.25 / 4.83 | 3.53 / 3.82 | 0.63 | 72 |
| -O3, asserts off, run b | 4.09 / 4.65 | 3.34 / 3.67 | 0.50 | 69 |

Per-app appearance times in seconds, first / again (settling times are in the JSON):

| App | Normal a | Optimized a | Normal b | Optimized b |
|---|---:|---:|---:|---:|
| Settings | 4.75 / 3.61 | 5.53 / 3.29 | 5.15 / 3.49 | 4.80 / 3.26 |
| Safari | 3.57 / 3.47 | 3.33 / 3.28 | 3.62 / 3.60 | 3.50 / 3.34 |
| Notes | 4.39 / 3.52 | 4.33 / 3.12 | 4.38 / 3.44 | 4.14 / 3.44 |
| Calendar | 3.64 / 3.62 | 3.52 / 3.23 | 4.47 / 3.51 | 4.50 / 3.29 |
| Maps | 3.68 / 3.40 | 3.55 / 3.29 | 3.64 / 3.63 | 3.53 / 3.35 |

Repeat launches take about 3.3 rather than 3.5 s (about 7% faster); both pairs favor
the optimized build. First launches and scrolling show no difference outside noise.
The packaged build uses `build/build.sh`, which configures
the output build directory, `_work/out/qemu-release`, with `-O3 -DNDEBUG -DG_DISABLE_ASSERT`.
Assertions are off, so use `bash build/build.sh --debug` when chasing a bug.

With this method, an app appears in about 3.5–5 s and scrolling in an open app runs
at about 70 frames/s. The range is approximate: Settings reached 5.53 s.
Earlier published figures used a different method: from a tap,
early after boot, with default services and no pinning. The timings do not show a
threefold speedup. It remains slow compared with a real phone and slower in the
first minutes after boot. Idle on the home screen uses about 0.4–0.6 host cores
with trimmed services, compared with 0.58–0.69 before.

## Opening apps with 0.4.1 and with the profiled build

2026-12-07, i9-14900F, RTX 4080 SUPER, one phone, eight guest CPUs, `tools/ab.py`. Each row is one
pair of starts: five apps (Settings, Safari, Notes, Calendar, Maps), each ended and opened again
five or six times, mean seconds from the launch call until the picture appeared.

| Pair | 0.4.1 | Profiled build | Conditions |
|---|---|---|---|
| 1 | 5.03 | 3.51 | Phone still busy with its own background work: 3.2 cores used while idle in the 0.4.1 start, 1.5 in the other. Not a fair pair |
| 2 | 3.63 | 3.48 | 180 s after the start, profiled build first |
| 3 | 4.06 | 3.57 | 120 s after the start, 0.4.1 first |
| 4 | 3.74 | 3.93 | 120 s after the start, profiled build first |

Pairs 2 to 4 average 3.81 and 3.66 seconds, but one of the three goes the other way, so a gain is
not established. The profiled starts also had the pipeline records on (`HOME` set). The first
opening of an app after a start took 4.4 to 4.7 seconds with 0.4.1 in pairs 2 to 4 and 4.2 to 5.3
with the profiled build. How busy iOS itself is in the background matters more than the build.

## Where the guest CPUs' time goes while opening an app

2026-12-07, 0.4.1's emulator, same machine, Calendar ended and opened repeatedly for 60 seconds,
`tools/profile-cpu.py` at 1,487 samples a second over the nine CPU threads. Threads that were
asleep (55% of the samples) are left out; the rest is 100%.

| Part | Share |
|---|---|
| Translated iOS code | 57.6% |
| Address translation (page walks, TLB) | 11.0% |
| Locks, sleeping and waking | 6.0% |
| Finding the next block of translated code | 3.9% |
| Other helpers | 2.9% |
| Translating code | 2.6% |
| Atomic operations | 1.4% |
| Pointer authentication | 0.3% |
| Not grouped | 14.1% |

More than half is the translated code itself, which work on QEMU's C code, PGO included, cannot
make faster.

## Which of the phone's registers the translated code moves through memory

Test machine (i9-14900F, NVIDIA RTX 4080 SUPER), 2026-12-11, release 0.5.19 (the emulator of
0.5.17), an iPhone 16 with iOS 27.0.1 a few minutes after its first start. Calendar, Notes and
Settings were ended and opened in turn while `tools/register-traffic.py` sampled the eight CPU
threads at 1,500 samples a second in all. It reads the x86 instruction at each sample that lies in
translated code and sorts moves between a register and the phone's CPU state in memory by the
field they touch. Two runs, of 90 and 120 seconds, with 26,416 and 23,434 samples in translated
code; shares of those samples:

| What the instruction does | Run 1 | Run 2 |
|---|---|---|
| Writes one of the 31 general registers to memory | 13.5% | 13.4% |
| Writes a condition flag | 2.1% | 1.9% |
| Writes the program counter | 0.6% | 0.5% |
| Reads a general register from memory | 2.0% | 1.9% |
| Reads the program counter | 3.0% | 3.0% |
| Reads the fields before the CPU state (the software TLB's mask and table, the interrupt check) | 14.4% | 13.7% |
| Compares with those fields in memory (the interrupt check) | 3.8% | 3.8% |

All reads and writes of general registers together, by how many registers are counted, most used
first (x8, x9, x16, x0, x17, x11, x10, x14 in run 1):

| Registers | 1 | 2 | 4 | 6 | 8 | 12 | 16 | all 31 |
|---|---|---|---|---|---|---|---|---|
| Share of translated code, run 1 | 3.5% | 5.3% | 7.6% | 9.2% | 10.4% | 12.0% | 13.2% | 15.5% |
| Run 2 | 3.4% | 5.2% | 7.4% | 9.1% | 10.3% | 11.9% | 13.2% | 15.3% |

A sample can land a little after the instruction that cost the time, so the shares are
approximate. What the numbers mean for keeping registers in x86 registers is in the
[roadmap](ROADMAP.md).

```powershell
python tools/register-traffic.py --seconds 90 --hz 1500 --launch com.apple.mobilecal,com.apple.mobilenotes,com.apple.Preferences
```

## The iPad mini beside the iPhone 16

One run each on 2026-12-11 with the installed 0.5.21 on the test machine (i9-14900F, RTX 4080
SUPER, Windows 11), `tools/bench.py --settle 60 --runs 2` with three apps, started 60 s after the
Home Screen appeared. The iPad was on its third start since it was made, the iPhone 16 an older
phone. The iPad draws 1488 x 2266 pixels, 2.5 times as many as an iPhone 16 made at scale 2 (786 x 1704).

| | iPad mini | iPhone 16 |
|---|---|---|
| Scrolling Settings, frames/s (mean of 2 runs) | 28.5 | 57.6 |
| Scrolling, lowest second (mean of 2 runs) | 22.5 | 29.5 |
| Host cores used while scrolling | 5.05 | 7.62 |
| Settings, first start: appeared, s | 11.16 | 11.54 |
| Notes, first start: appeared, s | 8.79 | 5.19 |
| Calendar, first start: appeared, s | 8.28 | 5.34 |
| Settings / Notes / Calendar again: appeared, s | 7.83 / 6.35 / 5.51 | 6.36 / 5.07 / 4.98 |

So the iPad scrolled at half the iPhone's rate and opened apps up to three seconds later. Both
phones are given a 60 Hz picture. While scrolling, the iPad's log has 29 to 30 frames in every
second with the longest gap 35 to 44 ms, and the graphics card busy 2 to 3 ms a frame: a steady
every-second-refresh, which is what a frame that takes a little longer than one refresh to
prepare gives. The card is not the limit; the work per frame on the emulated processors is the
likely one, with 2.5 times the pixels. A smaller picture is not a way out: the maker's notes say iOS 27 does not draw below scale 2 (seen on the iPhone Duo; not tried on the iPad). Neither phone was idle: 60 s after the
Home Screen QEMU still used about 7 host cores on both (on the iPad `spotlightknowledged` and
`assetsd` were the busy ones), so the "idle" figure of this run is left out. One run each; no
repeat on another day or another graphics card.

## Longer translated blocks

2026-12-08, i9-14900F, RTX 4080 SUPER, the emulator after 0.5.5, iOS 27.0.1 on the iPhone 16 and the iPhone Duo's
own iOS, eight guest CPUs. Each comparison is one start of the phone in which the way of translating was switched back and
forth. A round ends and opens Settings, Calendar and Notes once uncounted, then three times counted (four in the
last row of the table). The first round after each start is left out. Values are medians over all counted launches.

| What was switched | Phone | Launches old / new | App appears, s: old / new | CPU cycles per launch, billions: old / new |
|---|---|---|---|---|
| Blocks go on past forward branches (`VPHONE_LONG_TB=3`) | iPhone 16 | 36 / 36 | 3.88 / 3.59 | 31.8 / 30.0 |
| The same | iPhone Duo | 36 / 27 | 6.46 / 5.85 | 74.2 / 68.0 |
| Return-address prefetch off | iPhone 16 | 27 / 36 | 3.37 / 3.30 | 27.7 / 27.2 |
| Condition flags that nothing reads are dropped (`VPHONE_FLAGS=1`) | iPhone 16 | 36 / 18 | 3.33 / 3.28 | 27.8 / 27.6 |
| Only the oldest translations are dropped when the buffer is full (`VPHONE_TB_RECYCLE=1`) | iPhone Duo | 36 / 48 | 5.09 / 5.18 | 65.0 / 65.9 |

- Rows are separate starts and cannot be compared with each other. The first two ran with the prefetch on for the
  iPhone 16 and off for the Duo.
- On the Duo, the medians of single rounds were 5.3 to 7.6 seconds in the second row, so 9% is a rough figure.
- In the flags row, two early rounds are left out because another program was running.
- The first two changes are on. The last two showed no clear gain and stay off.
- An average block went from 18 to 32 bytes of ARM code and from 413 to about 535 bytes of x86 code on the iPhone 16.
- Idle and scrolling, installed 0.5.6, iPhone 16, one start, four rounds each: idle 0.5–0.6 cores new, 0.5–2.2 old (the
  two high values came right after the switch, when the phone was probably still busy). Settings scrolled at 71, 88, 89 and 75 frames per second new,
  and 46, 74, 76 and 74 old (each the average of three scrolling runs).

## Comparing builds and profiling

These Windows developer tools use Python 3's standard library and ctypes and run
as a normal user. The profiler needs 64-bit Python. The results above were made with them.

`tools/bench.py` accepts `--launches N` and `--parts idle,launch,scroll` (any subset).
The defaults retain the previous measurements and JSON keys. With more than one
relaunch, it measures each app's first launch, then cycles through all apps once
per round. `again` is the first relaunch; `again_all` holds every relaunch and
`again_summary` holds per-app and overall statistics. Each metric records its
valid count, failures, mean, median and sample standard deviation; values of -1
are failures. Relaunch `cpu_s` is QEMU's host CPU seconds from the launch call to
the last significant screen change, confirmed by the existing quiet interval.
It excludes that confirmation interval and waiting for a late RPC reply.
`--cpu` also records CPU seconds with the default single relaunch.

```powershell
python tools/bench.py --vm PHONE_FOLDER --label repeat --launches 6 --parts launch
```

`tools/ab.py` boots every arm once per round and reverses their order in alternate
rounds. It uses the same phone folder throughout, so persistent guest caches and
app state carry over. Arms accept `name`, `qemu` and `env:VARIABLE=value` fields;
commas separate fields. `env:NAME=` with nothing after the sign removes a variable. Variables that the launcher overwrites are rejected.
The tool enables frame statistics, waits for health, unlocks, waits `--settle`
seconds, runs the benchmark and requests guest shutdown. It refuses an existing
QEMU and identifies its own child by parent PID, executable path and creation
time. A shutdown timeout permits termination of that process only and marks the
run failed. The launcher uses `-NoBar` to avoid a second control client.

```powershell
python tools/ab.py --vm PHONE_FOLDER --arm name=base,qemu=BASE_EXE --arm name=pgo,qemu=PGO_EXE,env:VPHONE_RAS=0 --boots 3 --settle 240 --launches 6 --out _work/ab/comparison
```

`tools/live-ab.py` switches a way of translating in a running phone instead, which shows smaller
differences than separate starts do. Its help text has the commands.

The output directory of `tools/ab.py` contains `results.json` and per-run launcher and benchmark
logs. `--resume` with the same arguments skips finished runs, including failures;
settings and executable hashes must match. An unfinished run is attempted again,
but a still-running QEMU is refused. Failures remain visible in JSON and the
printed report. Use a new output directory to retry a finished failed run.

The table averages app samples within each boot, then reports the arm mean and
sample standard deviation between boots. First launch means first appearance;
scroll FPS uses the benchmark's average. Percent differences use rounds in which
both arms succeeded. The percentile confidence interval resamples those paired
boot rounds, preserving all launches inside each boot; it does not treat launches
as independent experiments. Fewer than two paired boots cannot give an interval.
Failed runs and missing parts do not contribute values; boot counts are printed.

`tools/profile-cpu.py` samples threads named `CPU n/TCG`. Use `--pattern` to select
other thread descriptions and `--pid` when needed. `--hz` is the total requested
rate across threads, not a rate per thread. Sampling briefly suspends one thread,
reads its x64 instruction pointer and stack, and resumes it before processing.
Ctrl-C stops collection and still produces the report. Symbol lookup runs after
sampling, using local LLVM tools found through `--symbols` or PATH, with no symbol
server downloads. Missing symbols retain module offsets or nearest export names.

```powershell
python tools/profile-cpu.py --seconds 30 --hz 500 --out _work/profile.json
```

The report separates translated guest code, an ordered set of host function
groups, the top functions, waiting leaves and each thread's busy sample share.
The group regular expressions are in `GROUPS`. Cycle deltas above
`--cycle-threshold` distinguish busy intervals from waits; this is a heuristic
affected by suspension overhead; a thread sampled inside a waiting system call always counts as waiting. It is not scheduler tracing or exact CPU accounting.
The waiting report includes the first executable QEMU address among the top
stack words as a possible caller for ntdll leaves. This is not stack unwinding.
`--launch BUNDLE --repeat N` repeatedly terminates and launches an app during
collection. `--self-test` instead starts a local busy child with a sleeping
thread, checks sampling and verifies the busy thread resumes. No phone is needed.

## Installing an app

iSH 1.3.3 (4.6 MB), an open-source app, was uploaded and installed by script,
started successfully, and showed its shell. Both `vphoned.py install APP.ipa
--launch ID` and `vphone-ctl.ps1 -Install APP.ipa -Launch ID` worked on the phone.

## Where the host CPU goes, by thread

Taken with `tools/thread-cpu.ps1` on QEMU with Windows thread names
(in `external/qemu-vphone`), trimmed services, QEMU pinned to
the performance cores. Percent of one host core.

| | Idle home screen | Opening Notes (8 s) | Scrolling (11 s) |
|---|---|---|---|
| All of QEMU | 72 | 308 | 163 |
| The eight guest-CPU threads together | about 65 | about 290 | about 137 |
| Busiest guest-CPU thread | 18 | 54 | 32 |
| Graphics threads (reims-vgpu, metal2vulkan) | about 3 | about 7 | about 4 |
| Unnamed threads (main loop among them) | 5 | 7 | 19, two thirds of it in the kernel |

Graphics threads use under 5% of total host CPU; the table reports percentages of one core.
Almost all QEMU CPU time goes to the guest-CPU threads, and none of them is ever fully busy.

The guest's own view during an app launch (`vphoned.py top 8` while Calendar opens): the
processes together used 2.4 of the 8 guest CPUs. The app itself used half of one CPU over the
nine seconds, SpringBoard a quarter, backboardd a fifth. So the guest CPUs are idle most of the
time because iOS has nothing to run on them: an app launch is a chain of steps that wait for
each other, and it runs at the speed of one translated CPU. This agrees with upstream's
finding.

What follows from this:

- More guest CPUs or more host cores will not make launches faster. Fewer guest CPUs did not
  help either (see the early launcher and service-profile table).
- Launch time can only come down by making one guest CPU faster (the translation engine, which
  upstream works on) or by having iOS do less during a launch.
- Scrolling and idle respond to host-side settings; launches do not.

## The translated-code buffer

Measured on 2026-12-11: installed 0.5.30 as the baseline, then the QEMU changes for 0.5.31,
an iPhone 16 test phone, Intel Core i9-14900F, NVIDIA RTX 4080 SUPER, 32 GB and eight guest CPUs.
The test opened eight apps in three rounds (24 launches): Settings, Safari, Notes, Calendar,
Maps, Photos, Clock and Weather. Each configuration used a different start, one run each.
A drop means the buffer filled and QEMU discarded every translation.

| Configuration | Buffer bytes per block | Drops during boot | Drops in 24 launches | Median app-appears in round three |
|---|---|---|---|---|
| 0.5.30 with 2 GiB | about 870 | 2 | 6 | 3.47 s |
| Records moved out, 2 GiB | about 555 | 2 | 2 | 3.19 s |
| Records moved out, 8 GiB | about 555, plus 14 per block exit | 0 | 0 | 3.23 s |

Each block's record is 320 bytes; an average block's code is about 530 bytes. The record now
has memory of its own. Above 2 GiB, a jump between blocks beyond a direct jump's reach uses
an indirect jump placed after it, adding 14 bytes per block exit.

Opening one app for the first time translated 0.5 to 0.7 million blocks (about 480 to 590 MB).
After a drop, Clock appeared after 5.2 s with 0.83 million blocks made again, against 3.6 s
without that work. Opening Settings again with translations in place translated 635 blocks
instead of 207,000. The 8 GiB buffer held 4.2 GB at the end of the test.

- Cost: the buffer is memory the emulator takes on top of the phone's. After the 8 GiB test,
  the emulator's private memory was 13.4 GB, against about 4.8 GB right after boot with 2 GiB.
  These readings describe different points in the runs.
- Launches with translations in place did not become faster: the round-three medians came
  from single runs on different starts, and their differences are within what one run shows.
  On this PC, osu! drew 66 frames per second with the new emulator (median of 20 s), against
  63 to 65 before. The gain is fewer launches that must translate the app again after a drop.
- The launcher chooses 8 GB with 60 GB of PC memory or more, 6 GB with 30 GB or more,
  4 GB with 22 GB or more, otherwise 2 GB. The 8 GiB test on this 32 GB PC used a manual size;
  see [the buffer settings](command-line.md#translated-code-buffer-vphone_tb_size-and-vphone_tb_arena).
- Not verified: any other PC; PCs with 16 GB (they keep 2 GiB and get only the records moved
  out); a session of several hours.

## Opening an app by a tap

Measured on 2026-12-12 with 0.5.31 (the installed release, and a build of the same sources for
the experiments), the iPhone 16 test phone, Intel Core i9-14900F, NVIDIA RTX 4080 SUPER, 32 GB
and eight guest CPUs. A script tapped an icon on the Home Screen through the control service and
read the screen every 30 ms. "Appeared" is the time from the tap until more than 30% of the
picture differs from the Home Screen. Eight Apple apps a round (Settings, Safari, Notes,
Calendar, Maps, Photos, Clock, Health); all eight were ended after each round, so every launch
starts the app's process.

| When | Appeared, median of eight | Slowest | Host CPU time for the round |
|---|---|---|---|
| Right after the Home Screen came up | 1.74 s | 4.10 s (one launch of eight did not show within the limit) | 340 s |
| About 2 minutes later | 1.63 s | 1.76 s | 115 s |
| 4 to 8 minutes later, three rounds | 1.21 to 1.31 s | 1.45 s | 63 to 72 s |

What a launch consists of, on the settled phone:

- The first visible change (the icon reacting) comes 0.27 s after the tap. Then no new frame
  reaches the window for 0.67 to 0.79 s. After that the opening animation runs at 45 to 80
  frames a second. The gap is the lag one feels.
- During the gap SpringBoard's main thread computes without a pause, and after it the app's
  main thread does (a sample of both every 39 ms with iOS's own `spindump`). SpringBoard's time
  is spread over the Objective-C runtime (19%), UIKit (15%), QuartzCore and CoreFoundation (7%
  each): no single function stands out. It does not wait for another process.
- On the host, in the same windows: translated iOS code 62% of the busy CPU time, address
  translation 6%, locks and waits 6%, other helpers 6%, block lookup 5%, atomic operations 3%,
  translating 1%. Within the translated code the 1,000 busiest 64-byte places hold 30% of the
  samples, and there are more than 10,000 such places.
- A launch started through the control service's `apps.launch` (as `tools/try-app.py` and the
  earlier tables on this page do) takes about 1.8 s longer: the phone does nothing visible for
  that long after the request. Those numbers overstate what a tap feels like.

Tried against this, each with the same script, and none changed the launch time by more than the
difference between two runs of one build (about 0.05 s):

| Experiment | Appeared, median | Without it, same session or build |
|---|---|---|
| Each guest CPU thread held to its own physical core | 1.21 and 1.23 s | 1.25 to 1.27 s |
| Soft TLBs of 4,096 entries in place of 256 for the two that are never flushed whole | 1.30 and 1.34 s | 1.23 and 1.27 s |
| 1,024 unused bytes after every translated block, to see what code density is worth | 1.37 s in the third round (1.85 and 2.01 s before, with twice the CPU time) | 1.23 s |

The last line says that packing the translated code closer would gain little: making it four
times sparser cost about 10% once the code was made. Also counted: about 1.2 million soft-TLB
fills a second during launches, and 3,700 to 4,800 changes of address space a second, 73% of
them back to one of the last eight address spaces. Keeping TLB entries per address space could
save a part of the 6% for address translation; it was not built.

A second set of experiments on the same day went after the soft-TLB fills of the EL0 TLB,
which are 88% of all fills. Counted during the launches: 76% of them find another page in the
entry (iOS places its regions at multiples of 64 MiB and more, so their pages share the entries
of a direct-mapped table whatever its size), 24% find it empty, and the fills themselves take
about 230 ns each, 0.25 of a core in sum.

| Experiment | Fills a second | Appeared, median | Host CPU time for the round |
|---|---|---|---|
| As released | 1.1 to 1.5 million | 1.21 to 1.31 s | 63 to 72 s |
| The EL0 TLB kept per address space, guarded level and EL0 permissions (four parked TLBs; 80% of the switches found theirs) | 0.95 to 1.4 million | 1.28 and 1.37 s | 69 and 71 s |
| 64 victim entries in place of 8 | 0.4 to 0.7 million | 1.30 s | 68 s |
| Both, with 4,096-entry tables | 0.5 to 1.1 million | 1.53 s | 85 and 87 s |

Halving the fills did not move the launch time, and the three together cost more than they
saved (a parked TLB is copied with its victims). None of this is in a release. The phone ran
with each for 10 to 15 minutes and 16 to 24 launches without a crash line, which says nothing
about longer use.

Also tried the same day: an idle guest CPU looking for work for 200 microseconds before its
host thread sleeps. 8,000 to 13,000 waits a second ended that way without a sleep, and the
launch time stayed at 1.29 and 1.30 s, with a third more host CPU time (91 and 94 s a round).
So the time a sleeping thread takes to wake is not in the way either. iOS's `spindump` shows
SpringBoard's main thread running user code in every sample of the gap, 0.66 s on end.

The first minutes after a start, same day and build, rounds of eight launches begun as soon
as taps were accepted (one run each):

| Configuration | Start until unlocked | First round | About 2.5 minutes later | About 4 and 5 minutes later |
|---|---|---|---|---|
| Eight guest CPUs on the performance cores (the default) | 74 s | 1.80 s | 1.62 s | 1.28 and 1.18 s |
| The same with 64 victim entries | 74 s | 1.74 s | 1.63 s | 1.29 and 1.21 s |
| Twelve guest CPUs on all cores (`-Smp 12 -AllCores`) | 117 s | 4.02 s | 2.48 s | 1.52 and 1.35 s |

In the first 45 seconds all eight guest CPUs are busy (85% each); translating new code is 3.5%
of that, the translated code itself 51 to 58%. More guest CPUs than performance cores made
everything slower, the efficiency cores included.

Not verified: any other PC or phone model; apps that are not Apple's; games.

## A start from a saved state (test build)

Measured on 2026-12-12 on the PC of this page (i9-14900F, RTX 4080 SUPER, 32 GB) with the
iPhone 16 on iOS 27.0.1, 8 GB of memory and eight guest CPUs, in a test build of QEMU that is
not released (what it changes is in the [roadmap](ROADMAP.md)). The phone was started, left
for two minutes after the unlock, stopped, its state written to a file on an NVMe disk with
QEMU's `migrate file:`, QEMU ended, and a new QEMU started with that file. Three runs for the
times after the load (the second saved one minute after the unlock; the second and third
with the GPU device resumed before the surfaces were mapped again); five for the save.

| | Cold start (0.5.31) | From the saved state |
|---|---|---|
| Start of QEMU to a running phone | 74 s (to the unlock) | 7.5, 6.1 and 7.5 s |
| Control service answers the unlock request | 74 s | 7.8, 6.5 and 8.1 s |
| First picture taken through the control service | - | 9.7, 8.3 and 9.6 s |
| A tap is accepted | 96 to 103 s | 10.2, 12.0 and 10.2 s |

The save itself took 47 to 61 s for 6.2 to 8.2 GB after a short use, and up to 111 s and
11 GB in earlier runs.

Apps opened by taps on the restored phone of the second run, four rounds of eight starting
12 s after the start of QEMU: median 1.72 s until the app appeared (one of eight did not
appear), then 1.57, 1.29 and 1.20 s. On the third run, three rounds: 1.50, 1.28 and 1.23 s,
every app appeared. On a fourth run (7.4 s to a running phone, a tap accepted at 10.2 s),
four rounds: 1.57, 1.23, 1.24 and 1.18 s, every app appeared. The translated code is not saved, so the first rounds
translate everything again; a settled phone that was started cold gives 1.2 to 1.3 s.

What these numbers do not say: the restored phone is not shown to be stable. With the
surfaces mapped before the GPU device resumed, launches began to fail within the first
minute and the picture then stopped in two runs of three. No crash line was logged in any
run.

## Mapping a guest page on a fault (test program)

2026-12-12, test PC (Core i9-14900F, Windows 11), a standalone C program built with clang
`-O2`, not the emulator: a 64 GiB address range reserved as a placeholder, a pagefile-backed
section of 20,000 pages of 16 KiB, a vectored exception handler that on an access violation
splits a 16 KiB placeholder out of the range and maps the section's page there
(`MapViewOfFile3`), and a loop that touches each page once. Two runs.

| Step | Time |
|---|---|
| Access violation, mapping of 16 KiB, retry | 3.40 and 3.38 microseconds |
| Unmapping one such view | 1.16 and 1.10 microseconds |
| Changing the protection of one mapped 16 KiB (`VirtualProtect`) | 0.32 and 0.30 microseconds |

This is what one fill would cost if guest memory were mirrored into the emulator's own
address space in place of the software TLB; see the roadmap's note on translating memory
access another way. Not measured: the cost with several threads faulting at once, and how
many fills would be needed.

## What is busy after a cold start, and Reduce Motion

Measured on 2026-12-12 on the PC of this page with the iPhone 16 on iOS 27.0.1, eight guest
CPUs, in a build from the sources of 0.5.31. One run each.

After the unlock (79 s after the start), the busiest processes were listed every 20 s
through the control service. For the first two minutes iOS's own background work used 2.8 to
4.6 guest CPUs; from three minutes on it used almost none. The list shows only the thirteen
busiest processes at a time, so the sums are a lower bound.

| Seconds after the unlock | Guest CPUs busy (sum of the listed processes) | Busiest |
|---|---|---|
| 20 to 60 | 2.8 to 3.5 | mobileassetd, modelcatalogd, chronod, assetsd, StocksWidget |
| 80 to 120 | 3.5 to 4.6 | StocksWidget, fileindexerd, searchd, mediaanalysisd, spotlightknowledged |
| 140 to 160 | 1.1 | StocksWidget (one whole guest CPU for about 100 s) |
| 180 to 280 | 0.03 to 0.15 | none |

So the slow first minutes are Spotlight's indexing, media analysis, asset checks and a
widget, not the launches themselves.

Reduce Motion (Settings, Accessibility, Motion), set through the control service and set back
after the test, with the eight-app tap test of "Opening an app by a tap", two rounds of eight
each on the settled phone:

| | Off | On |
|---|---|---|
| First change after the tap | 0.28 s | 0.28 s |
| App appeared (median) | 1.29 s | 1.25 s |
| Screen settled (median) | 1.56 s | 1.39 s |
| Host CPU time per round | 69 to 76 s | 60 to 62 s |

The app does not appear sooner; the screen comes to rest 0.17 s sooner and a round costs
about 15% less CPU time. Whether SpringBoard had taken up the setting was not checked by
eye, only through these numbers.

## The screen texture in place on Windows (test build, not merged)

[atomsprout/metal2vulkan#3](https://github.com/atomsprout/metal2vulkan/pull/3) lets Windows run
the in-place check for textures over host pages imported by their pointer, which only Linux ran
before. Measured on 2026-12-15 on the test PC (i9-14900F, RTX 4080 SUPER, Windows 11), iPhone 16
with iOS 27.0.1, 8 guest CPUs: the 0.5.41 emulator against the same build with the pull request
merged, four starts alternating between them, each with `tools/bench.py --settle 180 --runs 3`,
default services, Auto-Lock off, frame statistics on.

NVIDIA's driver passed the check, so the 860x1864 RGBA16Float texture over the phone's screen
pages was used in place. In 0.5.41 it is shadowed: copied into an image before each use and back
after each write.

| | 0.5.41 | with the pull request |
|---|---|---|
| Scrolling Settings, frames/s (mean of 3 runs, per start) | 76.6, 77.9 | 48.2, 48.8 |
| App launches, settled (Settings, Safari, Notes, Calendar, Maps) | 3.2 to 4.4 s | the same, within noise |
| Idle on the Home Screen, host cores | 0.76, 0.89 | 0.50, 0.78 |
| QEMU's dedicated GPU memory | 1.60, 1.66 GB | 1.29, 1.28 GB |

Rendering into a linear image over host memory cost more on this card than the two copies the
shadow makes, so the pull request was not merged. Not measured: AMD and Intel cards, and
textures that are only sampled.

## Where Grimoji's frame time goes (0.5.59)

Measured on 2026-12-21 on the test PC (i9-14900F, RTX 4080 SUPER, Windows 11), the installed
0.5.59, iPhone 16 with iOS 27.0.1, 8 guest CPUs, frame statistics on. Grimoji 0.4.3 was played by
a script with random swaps (`_work` scratch scripts, not in the repository). Frame rates are the
guest's frames per second; guest cores are the processes' CPU time from the control service over
20 to 28 s.

| Screen | Frames/s (median, 10th percentile) | Grimoji's process, guest cores |
|---|---|---|
| Level map | 56, 52 (6 min) | 2.0 |
| Match board, music playing | 45, 35 (2 min) | 1.63 |
| Match board, Silent Mode on | 43, 38 (1 min) | about 1.4 |
| Match board, nobody touching | not measured | 1.36 |

- The 33 frames/s in [the games table](compatibility.md#games-played-ten-minutes-each-on-0555) is
  over ten minutes, most of them on the boosters screen; on the board it was about 45.
- The game's music costs about one guest core in other processes (audiomxd, mediaplaybackd,
  mediaparserd, AudioConverterService). Silent Mode stopped them but did not raise the frame rate:
  they run on other guest CPUs.
- The board keeps 1.36 guest cores busy with nobody touching it: its background moves every frame.
- On the host, QEMU used about 4 cores. Of the busy samples of its CPU threads
  (`tools/profile-cpu.py`, 30 s), 57% were in translated guest code, about 20% in memory access,
  TLB and translated-block lookup helpers, 4% in atomics and 7% in locks; no single function stood
  out. The thread that runs the graphics commands (`reims-vgpu.fifo`) used 58% of a core
  (`tools/thread-cpu.ps1`), so the graphics side was not the limit.
- So the frame rate is bound by how fast Grimoji's own threads (Flutter's engine) run on the
  emulated CPUs. There is no game-specific fault to fix; a gain would have to come from faster
  CPU emulation as a whole.

Not found: which guest functions take the time. Stopping the phone through QEMU's debugger stub to
read the program counters slowed the game to 10 frames/s, so those samples were not used; QEMU's
`-perfmap` is not built on Windows; and iOS does not show another process's threads to `ps`, even
as root. Foxwick was not measured again: it ran at 59 frames/s, the display's limit, in the games
table.

## Four translators compared, and what 0.5.61 took

Measured on 2026-12-22 on the test PC (i9-14900F), in a WSL2 distribution of its own (Ubuntu 26.04),
all built for Linux: our QEMU fork (`b960f23`, 0.5.60's), FastQVM (github.com/Kuddev/fastqvm,
`f50c892a`, a fork with the same base as ours), a64box (github.com/jgarzik/a64box, `f47f8b64`, a new
translator written in Rust) and Ubuntu's QEMU 10.2.1. The guest was a small Linux with 16 KiB pages,
4 CPUs and 2 GiB, not iOS: a64box cannot run iOS. The test programs were written for this
(`_work` scratch, not in the repository). Speed against ours, from the median of 6 runs (ours,
FastQVM) or 3 (the others); higher is faster. All four gave the same results from every program.

| Load | FastQVM | a64box | QEMU 10.2.1 |
|---|---|---|---|
| Code that runs for the first time | 1.54 | 9.06 | 1.50 |
| Objects and virtual calls | 1.50 | 1.63 | 0.85 |
| Strings | 0.94 | 0.97 | 0.67 |
| Large, scattered code | 1.30 | 0.20 | 1.05 |
| Floating point | 1.09 | 1.96 | 0.37 |
| Memory pages mapped and unmapped | 1.14 | 0.45 | 0.39 |
| Process switches on one CPU | 1.45 | 5.45 | 0.60 |
| Lua, SQLite, zstd | 1.17, 1.07, 1.12 | 0.99, 1.04, 0.94 | 0.41, 0.61, 0.61 |

With FastQVM's features switched off one at a time, only its cache of page table walks mattered
(process switches 0.73 without it). In ours, the slot of the jump cache used too few address bits:
with 16 KiB pages two places 1 KiB apart shared a slot. With the next bits folded in, as FastQVM does,
the objects program ran 1.23 times and the scattered code 1.07 times as fast (2 runs each).

The same change in iOS was not measured before the release; it was later, below. A first version of this page had a table of
iOS figures; the emulator they were taken with was built without the change, so they compared the same
code with itself and were removed on 2026-12-22.

## The same changes in iOS (0.5.62)

No gain in iOS could be measured from the changes of 0.5.61 and 0.5.62. In the table below, "0.5.63's three
and those of 0.5.61 and 0.5.62 off" is no slower than "0.5.63's three off".

Correction, 2026-12-23: this section had a table that said apps appeared 5% to 7% sooner and Grimoji drew
about 10% more frames with these changes. It was wrong. The features were switched while iOS ran, and
as long as a switch was on, the emulator compared its name as text in places that run very often. The
more features were switched off, the slower that made the emulator, so the old behaviour looked worse
than it was. Every line of that table was affected, and it was removed. A normal start has no such
switch and never had that cost.

In the Linux guest of the comparison above, against 0.5.61: process switches on one CPU 1.26 to 1.29
times as fast, on several CPUs 1.10, starting programs 1.08, the rest unchanged. FastQVM is still ahead
on the first (1.43 to 1.49).

## What 0.5.63 gives in iOS

Measured on 2026-12-22 and 23 on the test PC (i9-14900F, RTX 4080 SUPER, Windows), iPhone 16 with iOS
27.0.1, with the emulator built from qemu-vphone `43ac745`. One start of iOS; a file switched the
features while it ran, now at the cost of testing a flag, and the emulator's log confirmed each switch.
The order of the settings was turned round from round to round.

- Apps: Settings, Calendar, Notes and Reminders, each closed and opened three times per setting and
  round (first opening after the switch, then two more). Five rounds, 360 launches, none failed. The
  first round is left out. Time until the app has appeared, against 0.5.63; above 1 is slower.
- Grimoji: started again for each setting, then scripted play for 30 seconds on its map screen. Five
  rounds, all counted. Mean frames per second against 0.5.63; below 1 is slower.

The figure after ± is the standard error.

| Changed from 0.5.63 | First opening | Later openings | Grimoji's frames |
|---|---|---|---|
| Indirect branches: jump cache in the generated code off | 1.019 ± 0.013 | 1.012 ± 0.005 | 0.922 ± 0.031 |
| Atomic instructions in the generated code off | 1.008 ± 0.010 | 1.006 ± 0.006 | 1.008 ± 0.022 |
| Unaligned accesses in the generated code off | 1.016 ± 0.011 | 1.027 ± 0.009 | 1.033 ± 0.021 |
| 0.5.63's three off | 1.047 ± 0.012 | 1.062 ± 0.010 | 0.962 ± 0.040 |
| 0.5.63's three and those of 0.5.61 and 0.5.62 off | 1.044 ± 0.010 | 1.044 ± 0.006 | 0.979 ± 0.032 |

- So apps appear about 4% to 6% sooner. In Grimoji nothing can be concluded: with all three off the
  difference is within the error, and in the last round something slowed several settings, the
  unchanged one among them (47.5 frames a second there, 50.5 to 57.0 in the rounds before).
- The last line is close to 0.5.60, but not the same: the cheaper way to make translation entries and
  the three fixes have no switch and stayed on.
- In the Linux guest of the comparison above, the jump cache made the objects program 1.09 times and Lua
  1.12 times as fast, and large, scattered code and code that runs for the first time slower (0.94 and
  0.95). Atomic instructions made the objects program about 1.09 times as fast again.
- Unaligned accesses rely on the processor doing an access within 16 bytes in one piece. On the
  i9-14900F's two kinds of core, 1.28 billion test loads within a cache line showed no torn value.
  No such guarantee was found for AMD, so this part is off there by default and was not tried.
