# TaskMgr for macOS technical notes

How TaskMgr is built, where its numbers come from and what it can't do. For an overview and screenshots, see the [README](../README.md).

## Contents

- [Features](#features)
- [Requirements](#requirements)
- [Build and run](#build-and-run)
- [Project layout](#project-layout)
- [Architecture](#architecture)
- [Data sources](#data-sources)
- [How the Processes page works](#how-the-processes-page-works)
- [Permissions and limitations](#permissions-and-limitations)
- [Conventions](#conventions)
- [App history](#how-app-history-works)
- [Startup apps](#how-startup-apps-works)
- [Users](#how-users-works)
- [Details](#how-details-works)
- [Services](#how-services-works)
- [Settings](#how-settings-works)

## Features

**Processes page**

- Live list refreshed every second at normal speed, with processes grouped into **Apps**, **Background processes** and **macOS processes**. Helper processes roll up under their parent app (for example every Chrome helper appears under "Google Chrome").
- CPU, Memory, Disk, Network, GPU and Energy impact columns per app and per process.
- Page headings, column headers and list backgrounds share the Performance surface. Only resource values have a blue heat map. Hover and selection highlights preserve the heat map.
- Column headers show **machine-wide** totals. Clicking a header sorts by that column.
- Status column: **Efficiency** (the process is throttled) and **Not responding** (the app is hung).
- Toolbar and context-menu actions: Run new task, End task, Force Quit, Efficiency mode, Resource Values (memory as size or percent), Sample Process, Reveal in Finder, Search Online, Go to Details, Get Info.
- Search by name, publisher or exact PID. Signing names are read off the main thread on the first text search and cached by path.

**Look and feel**

- Collapsible navigation rail, page command bars, SF Symbols, centered toolbar search, native sheets, automatic light and dark mode.

## Requirements

| | |
|---|---|
| macOS | 14 (Sonoma) or later |
| Xcode | 26 or later (the project uses default main-actor isolation) |
| Swift | Swift 5 language mode |
| Hardware | Apple silicon or Intel. GPU and Energy columns depend on what the GPU driver and kernel report. |

## Build and run

Follow the [build instructions](../README.md#build-from-source) or the [universal release guide](RELEASING.md). The application runs outside the App Sandbox to inspect process statistics. Keep the entitlements in [TaskMgr.entitlements](../TaskMgr/TaskMgr.entitlements) when signing.

## Project layout

| Path | Responsibility |
| --- | --- |
| `TaskMgr/App` | SwiftUI entry point, navigation, toolbar, search and long-lived stores |
| `TaskMgr/Processes`, `TaskMgr/Model` | Process actions, grouping, sorting and visible rows |
| `TaskMgr/Performance`, `TaskMgr/Sampling` | Hardware information, live samples, graphs and tooltips |
| `TaskMgr/AppHistory`, `TaskMgr/Startup` | Local usage totals, login items and launch agents |
| `TaskMgr/Users`, `TaskMgr/Details`, `TaskMgr/Services` | Account views, individual processes and launchd jobs |
| `TaskMgr/Settings`, `TaskMgr/Support` | Preferences, visual styles, cached icons and lookups |
| [TaskMgrCore](../Packages/TaskMgrCore/README.md) | Local Swift package with samplers, parsers, formatting, tests and a command-line sample |
| `TaskMgr.xcodeproj`, `project.yml` | Checked-in project and XcodeGen configuration |
| `.github/workflows`, `scripts` | Build checks and release packaging |

## Architecture

```
                 normal interval of 1 second
   ┌───────────────────────────────────────────────────────────┐
   │                      ProcessStore.run()                    │
   │                                                            │
   │  TaskMgrCore.ProcessSampler ─► [ProcessSnapshot]  (CPU, memory, disk per pid)
   │  NetworkSampler (separate) ─► bytes/s per pid               │
   │  GPUSampler               ─► GPU % per pid, device GPU %    │
   │  EnergySampler            ─► watts per pid                  │
   │  Responsiveness           ─► set of hung pids               │
   │  SystemStats              ─► machine-wide totals            │
   │                                                            │
   │  ProcessGrouping.build ─► [ProcessGroup]  (published)       │
   └──────────────────────────────┬────────────────────────────┘
                                  │ @Observable
                                  ▼
   ProcessesPage ── store.rows(matching:) ─► [ProcessRow] ─► ProcessRowView × N
                 └─ store.headerTotals    ─► HeaderTotals ─► ProcessTableHeader
```

`RootView` owns `ProcessStore`, `PerformanceStore` and `AppHistoryStore`. Their sampling tasks run across page changes. The refresh preference controls the main sample interval. Per-process network sampling runs independently. The first sample establishes a baseline for rates such as CPU, network and disk throughput.

`ProcessStore+Rows` filters, sorts and expands process groups for a `LazyVStack`. The process table header reads machine-wide totals separately. `PerformanceStore` maintains 60 samples per series. `AppHistoryStore` integrates rates over elapsed time to calculate cumulative usage.

## Data sources

| Column / value | Source | Notes |
|---|---|---|
| Per-process CPU, memory, disk | `TaskMgrCore.ProcessSampler` using `proc_pid_rusage` (`RUSAGE_INFO_V4`) | CPU is a share of the whole machine. Memory is the physical footprint. Disk is the read + write rate. |
| Per-process network | `nettop -P -L 1 -c -n -x -J bytes_in,bytes_out` | Subtract cumulative counters for the same PID and name and divide by the measured interval. A decrease resets that direction. |
| Per-process GPU | IORegistry: `IOAccelerator` children. `IOUserClientCreator` names the pid, `AppUsage.accumulatedGPUTime` is the counter | Percent of one GPU's time between two samples. |
| Whole-GPU total | `PerformanceStatistics["Device Utilization %"]` | Falls back to the per-process sum (capped at 100%) if the driver doesn't report it. |
| Per-process energy | `proc_pid_rusage` (`RUSAGE_INFO_V6`) `ri_energy_nj` | Converted to watts, then mapped to Very low / Low / Moderate / High / Very high (see `ProcessFormat.energyLevel`). |
| Header CPU | `host_statistics(HOST_CPU_LOAD_INFO)` tick deltas | Fraction of ticks that were not idle. |
| Header Memory | `host_statistics64(HOST_VM_INFO64)` | App memory + wired + compressed, divided by usable RAM when reported and installed RAM otherwise. |
| Header Disk | IOKit `IOBlockStorageDriver` `Statistics` | Bytes read + written across all physical storage. |
| Header Network | `sysctl(NET_RT_IFLIST2)` | Bytes in + out on `en*` interfaces (Wi-Fi and Ethernet). |
| Not responding | WindowServer `CGSEventIsAppUnresponsive` (private) | See [limitations](#permissions-and-limitations). |
| Row icons | `NSWorkspace.icon(forFile:)`, cached | TaskMgr's own row uses the running app's icon. |

Why the header totals don't sum the rows: per-process memory footprints overlap (shared and compressed pages), so their sum can exceed 100% of RAM. The machine-wide counters above match Activity Monitor.

### Performance page sources

| Value | Source |
|---|---|
| CPU user / system / total | Performance averages the per-processor load samples, falling back to `host_statistics` tick deltas when per-processor data is unavailable. |
| Logical CPU utilization and kernel time | `ProcessorSampler` takes per-processor tick deltas from `host_processor_info(PROCESSOR_CPU_LOAD_INFO)`. Apple silicon P/E labels come from the device tree's `logical-cpu-id` and `cluster-type`. |
| CPU speed | `CPUFrequencySampler` pairs IOReport's per-core active states with the `pmgr` frequency tables in IODeviceTree. Each frequency is weighted by its change in residency since the previous sample. Idle, down and off states have zero weight. The largest table entry supplies Max speed. Intel base speed comes from `hw.cpufrequency`. |
| CPU details | `hw.packages`, `hw.perflevel*` cache sizes and `kern.num_files`. L1 includes the instruction and data caches of each core. Shared L2 is counted once per cluster. |
| Memory hardware | Installed capacity from `ProcessInfo.physicalMemory`, usable capacity from `hw.memsize_usable` if present. The store reads `system_profiler SPMemoryDataType -json` once off the main thread. |
| Memory in use, wired, compressed, cached | `host_statistics64`; swap from `vm.swapusage`; pressure from `kern.memorystatus_vm_pressure_level` |
| Disk active time, throughput, response time | IOKit `IOBlockStorageDriver` statistics (bytes, operations, total time), one set per physical disk |
| Disks and volumes | One Disk card per physical disk (internal, USB, Thunderbolt). Volumes are mapped to their disk by walking the IORegistry parents from each mounted volume (via DiskArbitration). Disk images are skipped. Capacity from `IOMedia`, free space from `URLResourceValues`; FileVault from `fdesetup status` for the startup disk |
| Network throughput | `sysctl(NET_RT_IFLIST2)` on `en*` |
| Adapter, IP addresses, Wi-Fi standard and signal | `getifaddrs`, CoreWLAN |
| GPU utilization, renderer, tiler, memory | The default Metal device's registry ID selects the accelerator. Its `PerformanceStatistics` reports device and engine activity, `Alloc system memory` and `In use system memory`. Core count and driver version come from `gpu-core-count` and `IOSourceVersion`. |
| GPU temperature | On Apple silicon with a unified-memory GPU, `GPUTemperatureSampler` discovers [AppleSMC GPU sensor keys](https://github.com/sebhildebrandt/macos-smc/blob/main/docs/smc-keys.md#temperature-keys-per-chip) once off the main thread. Each refresh shows the highest valid `Tg` float reading in °C. These keys are undocumented and vary by chip. The field disappears when no valid sensor returns a value. |
| Chip, cores, architecture | `machdep.cpu.brand_string`, `hw.perflevel*`, `hw.optional.arm64` |

The GPU page shows available engine counters, including renderer and tiler utilization, plus memory use. Allocated and in-use GPU memory can refer to the same allocations.

### Per-process network sampling

The active Processes or Users page requests a snapshot every 2 seconds when network rates are visible, or every 4 seconds at Low speed. Other pages, hidden columns and inactive windows use an 8-second interval for App history. Pausing updates or disabling per-process network monitoring stops new requests and clears the rate baseline.

`NetworkSampler` shares one in-flight request across windows. It reads a single CSV block on a worker queue, limits the helper to one second and backs off for 8 to 60 seconds after failures. Each window compares distinct snapshots and starts a new baseline after a gap longer than 20 seconds. Short-lived sockets can disappear between snapshots, so per-app figures are estimates. System-wide graphs and header totals come directly from interface counters.

## How the Processes page works

**Grouping** (`ProcessGrouping`). Each process's executable path is read with `proc_pidpath`. The outermost `.app` bundle in the path becomes the group, so helpers fold into their parent app.

- A group whose bundle belongs to a running Dock app (`NSWorkspace` activation policy `.regular`) goes under **Apps**.
- Otherwise, executables under `/System`, `/usr`, `/sbin`, `/bin`, `/Library/Apple` or `/private/var` go under **macOS processes**.
- Everything else goes under **Background processes**.
- Processes whose path can't be read (protected ones such as `kernel_task`) are grouped by name under **macOS processes**.

**Resource colors.** Processes, Users, Details and App history use the thresholds in `Support/Heat.swift`. Resource cells start with a light blue or navy background and brighten with activity. The totals in the header keep the page background.

**Actions** (`ProcessActions`).

- *End task / Force Quit*: Dock apps are asked to quit through `NSRunningApplication.terminate()` / `forceTerminate()`; other processes get `SIGTERM` / `SIGKILL`.
- *Efficiency mode*: `setpriority(PRIO_DARWIN_PROCESS, pid, PRIO_DARWIN_BG)` moves the process to the background class. It only works on processes you own.
- *Sample Process*: runs `/usr/bin/sample <pid> 3` and opens the report.
- *Run new task*: opens a path with its default app, or runs the text as a shell command (optionally with administrator privileges via AppleScript).

## How App history works

The table opens in name order. Click a column to sort, then click again to reverse the order. The ellipsis menu switches between apps and all processes.

`AppHistoryStore` reads the live `ProcessStore` at the selected refresh interval and adds the interval’s CPU time, disk writes and energy to each group’s running totals. Each network snapshot contributes its byte delta once, independently of the table refresh rate. The totals are saved as JSON in `~/Library/Application Support/TaskMgr/app-history.json` every 30 samples and when the app quits. "Delete usage history" clears them and restarts the "since" date. The Energy impact column is the app's average power over the time it was running, mapped to the same five levels as the Processes page.

macOS has no system-wide usage log like Windows' App history, so TaskMgr only counts time while it is running. `ProcessStore` and `AppHistoryStore` live in `RootView` so recording continues on every page.

## How Startup apps works

`StartupScanner` lists two kinds of item. **Launch agents** are the plists in `~/Library/LaunchAgents` and `/Library/LaunchAgents` that run at load or stay alive; whether each is switched off comes from `launchctl print-disabled gui/<uid>`. **Login items** are the entries under System Settings ▸ General ▸ Login Items ▸ Open at Login, read from System Events with `osascript` (macOS asks for Automation permission the first time; if it's refused, no login items are listed). The developer is the signer's name from the item's code signature.

Disable and Enable run `launchctl disable|enable gui/<uid>/<label>` for launch agents, and take effect at the next login. Login items can't be toggled from here, because macOS offers no way to disable them short of removing them.

**Startup impact is an estimate.** TaskMgr can't observe the login itself, so impact is the item's average CPU use while TaskMgr has been recording it (from App history): None, Low, Medium or High, and "Not measured" until 30 seconds of data exist or when the item isn't running.

## Permissions and limitations

- **No App Sandbox.** Required to read other processes' statistics. TaskMgr is therefore not suitable for the Mac App Store as it stands.
- **Private API for "Not responding".** `CGSEventIsAppUnresponsive` is an undocumented WindowServer call (the same one Activity Monitor uses). `GetProcessForPID` is marked unavailable in Swift, so TaskMgr looks it up at runtime with `dlsym`. If either call disappears in a future macOS release, the Status column simply stops showing "Not responding".
- **Other users' processes.** macOS only lets you change priority of, signal or sample processes you own. TaskMgr shows a message when an action is refused. Some processes report no path or no statistics.
- **`nettop` per-process network** relies on a system tool whose output format could change. Totals in the header do not depend on it.
- **CPU frequency.** TaskMgr loads the undocumented IOReport functions at runtime. Live GHz is an estimate based on reported performance states. The [IOReport channel and frequency table notes](https://github.com/sebhildebrandt/macos-smc/blob/main/docs/smc-keys.md#ioreport-not-smc) describe how the data varies by chip. Unsupported hardware or mismatched tables fall back to the base speed or load average. The first sample after launch or resuming establishes a baseline.
- **Performance page gaps.** TaskMgr shows thermal state without measuring CPU temperature. GPU frequency, power state and media engine load are unavailable. The renderer and tiler graphs appear only if the GPU driver reports them.
- **Disk active time** is the share of each second that requests were in flight. The driver adds up the time of concurrent requests, so a busy SSD with deep queues can read higher than Activity Monitor or Windows would.
- **Wi-Fi network name** needs Location permission, so it shows "–" until that is granted.
- **Startup apps** does not list launch daemons (they run as root at boot), and items registered through the newer Background Items mechanism (`SMAppService`) only appear if they are also launch agents or login items.
- **App Nap** is not shown in the Status column.

## Conventions

- **Concurrency.** The target uses `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` (Swift 5 language mode), so types are main-actor-isolated by default. The main actor coordinates shared network requests. A utility queue runs the blocking helper and parses its output in a nonisolated function. The resulting snapshot is a Sendable value.
- **Files.** One main type per file, named after it. Extensions that add a distinct concern go in `Type+Concern.swift`. Every file starts with a short header saying what it is for.
- **Views stay presentational.** Formatting lives in `ProcessFormat`, thresholds in `Heat`, widths in `ProcessColumn`, state in `ProcessStore`.
- **No third-party dependencies.**

## How Users works

Account rows load the macOS profile picture by UID through the Collaboration framework. The lookup runs off the main thread and the row retains the image in memory across samples. A missing picture uses a person icon. The combined System row uses a gear.

Processes are grouped by owning account (`proc_pidinfo` uid, cached in `ProcessOwners`). Real accounts (uid 500+) get their own row; root and `_` service accounts roll into one "System" row. Each user's processes are listed as apps with CPU, memory, disk and network. The console user shows "Active". TaskMgr can only sample processes macOS lets it read, so other users' and root's processes may be missing. "Switch user…" shows the login window with `CGSession -suspend`.

## How Details works

One flat row per process: name, PID, status (Running / Not responding / Efficiency), owner, CPU, memory, architecture and a short description. Architecture is "Apple" for native arm64 code and "Intel" for x86-64 (Rosetta-translated or on an Intel Mac), read from the process's `P_TRANSLATED` flag. Description is the app name for app processes, otherwise "macOS process" or "Background process". Every column sorts, search matches name, PID or user, and "Go to Details" on the Processes page jumps here with that process selected.

## How Services works

Lists launchd jobs from `launchctl print system` and `launchctl print gui/<uid>` (the `services = { … }` block), refreshed every 3 seconds. Status is Running when the job has a PID. Description comes from the job's launchd plist (the app or program it runs), falling back to a shortened label. Per-launch `application.*` jobs are hidden. Start, Stop and Restart use `launchctl kickstart` and `launchctl kill SIGTERM`; system-domain jobs ask for an administrator password through the standard macOS prompt. The Domain menu filters to system or your user domain.

## How Settings works

Preferences live in `AppPrefs` (UserDefaults, observable) and take effect immediately:

- **Default start page**: the page TaskMgr opens to.
- **Window management**: float above other windows; show in the Dock; keep running in the menu bar when the window is closed (a small menu bar item with Open TaskMgr and Quit). Hiding the Dock icon forces the menu bar item on, so the app stays reachable. With the menu bar item off, closing the window quits TaskMgr.
- **Refresh interval**: High (0.5 s), Normal (1 s), Low (4 s) or Paused, for process, performance and App history sampling. Graphs on the Performance page keep one point per sample, so they cover less or more time at High or Low. Paused also stops App history recording.
- **Language** defaults to the system language. `AppLanguage` resolves the preferred language to `en`, `zh-Hans` or `zh-Hant`. The `appLanguage` preference stores the choice, including `system`, so following the system survives a restart. `AppStrings` reads the selected `.lproj` bundle. Keep the same keys and format arguments in all three `Localizable.strings` files. Translate display text with `tr` and keep stored identifiers and sampled data stable.
- **Theme**: match system, light or dark.
- **Other options**: full or short user names (Users and Details), App history scope (apps or all processes), confirm before ending a task, and which optional Processes columns (Disk, Network, GPU, Energy impact) are shown.
- **Check for updates** sends a single user-initiated `HEAD` request to the repository’s [latest release link](https://docs.github.com/en/repositories/releasing-projects-on-github/linking-to-releases). `ReleaseCheck` follows the redirect and compares the numeric tag with `CFBundleShortVersionString` locally. Both `1.2.3` and `v1.2.3` are supported. Only release links under the configured repository are accepted. The user opens the release page to download the installer.
