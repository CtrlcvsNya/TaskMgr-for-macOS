<p align="center">
  <img src="TaskMgr/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="128" height="128" alt="TaskMgr for macOS app icon">
</p>

# TaskMgr for macOS

**The Task Manager you miss from Windows, now on macOS.**

[简体中文](README.zh-CN.md) · [Technical notes](docs/ARCHITECTURE.md) · Maintained by **Ctrlcvs** · [MIT License](LICENSE)

A native macOS task manager with a layout inspired by Windows Task Manager. Find the app using your CPU, check disk traffic or watch each logical processor update in real time.

**macOS 14+** · Apple silicon and Intel · SwiftUI · English, 简体中文, 繁體中文

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/performance-dark.png"><img src="docs/screenshots/performance-light.png" alt="CPU graphs for each logical processor and live device summaries"></picture>

## Install

Download `TaskMgr-<version>-Universal.dmg` from [GitHub Releases](https://github.com/CtrlcvsNya/TaskMgr-for-macOS/releases). Open the disk image and drag `TaskMgr.app` into **Applications**. The app is signed ad hoc and has not been notarized by Apple. macOS may block the first launch. You can also [build from source](#build-from-source).

TaskMgr follows the system language by default and uses English for unsupported languages. Go to **Settings → Appearance → Language** to switch immediately. The choice is saved. The **GitHub project** link at the bottom of Settings opens [this repository](https://github.com/CtrlcvsNya/TaskMgr-for-macOS).

Choose **Check for updates** at the bottom of **Settings** to compare your version with the [latest GitHub release](https://github.com/CtrlcvsNya/TaskMgr-for-macOS/releases/latest). Checks run only when requested. If an update is available, select **View release** to read the notes and download the DMG. Installation is manual.

## Explore the app

- **Processes** groups apps with their helpers. Press **⌘F** to search by name, publisher or PID. Sort by resource use, sample a process or enable Efficiency mode. **Details** lists each process separately.
- **Performance** keeps 60 samples per graph. Hover over a graph or metric for an explanation. Change the update interval or pause sampling from the **…** menu.
- **App history** totals CPU time, network traffic, disk writes and energy use while TaskMgr is running. **Users** groups running apps by account and shows the local profile picture when available.
- **Startup apps** lists login items and launch agents. You can toggle launch agents for the next login. **Services** lets you inspect, start, stop and restart launchd jobs.

### Reading the graphs

| Device | What to look for |
| --- | --- |
| CPU | Hover for the processor number, utilization and core type when available. Right-click to switch to total CPU usage or show kernel time. On supported Apple silicon Macs, GHz is an activity-weighted estimate. |
| Memory | Compare usable and installed memory. Hover over the composition bar for in-use, compressed, cached and free memory. |
| Disk | The solid line tracks reads and the dashed line tracks writes. |
| Network | Download and upload rates scale automatically from bps through Kbps, Mbps, Gbps and Tbps. |
| GPU | Check the model, available engine counters and memory usage. The temperature is the hottest valid GPU sensor reading on supported hardware. Allocated and in-use memory overlap. |

**Per-process network usage** updates every 2 seconds when the Network column is visible in the active Processes or Users page, every 4 seconds at Low speed and every 8 seconds elsewhere. TaskMgr compares short snapshots, so brief connections between readings can be missed. Turn off **Settings → Network → Monitor per-process network usage** to stop per-app readings and network history. The Performance graph and machine-wide totals still update.

### Screenshots

These previews use sample accounts and activity. See also the Details page in [light](docs/screenshots/details-light.png) or [dark](docs/screenshots/details-dark.png) mode.

<table>
  <tr>
    <td width="50%"><b>Processes</b><br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/processes-dark.png"><img src="docs/screenshots/processes-light.png" alt="Processes"></picture></td>
    <td width="50%"><b>GPU</b><br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/gpu-dark.png"><img src="docs/screenshots/gpu-light.png" alt="GPU"></picture></td>
  </tr>
  <tr>
    <td width="50%"><b>App history</b><br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/app-history-dark.png"><img src="docs/screenshots/app-history-light.png" alt="App history"></picture></td>
    <td width="50%"><b>Users</b><br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/users-dark.png"><img src="docs/screenshots/users-light.png" alt="Users"></picture></td>
  </tr>
  <tr>
    <td width="50%"><b>Startup apps</b><br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/startup-dark.png"><img src="docs/screenshots/startup-light.png" alt="Startup apps"></picture></td>
    <td width="50%"><b>Services</b><br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/services-dark.png"><img src="docs/screenshots/services-light.png" alt="Services"></picture></td>
  </tr>
</table>

## Permissions and local data

TaskMgr runs outside the App Sandbox to inspect processes. macOS can restrict access to other users’ processes. Startup apps may request Automation access to System Events. Some service actions require administrator approval.

Usage history is stored in `~/Library/Application Support/TaskMgr/app-history.json`. Choose **Delete usage history** in App history to clear it. **Search online** opens the selected name in your browser. CPU frequency, GPU temperature and some driver counters depend on undocumented interfaces and may be unavailable.

## Build from source

Use Xcode 26 or later. Open `TaskMgr.xcodeproj` if your Xcode supports the checked-in project format. Otherwise, generate the same project used by CI from the repository root.

```sh
brew install xcodegen
xcodegen generate
open TaskMgrCI.xcodeproj
```

Choose the **TaskMgr** scheme and **My Mac**, select a signing team if prompted, then press **⌘R**. The local [TaskMgrCore](Packages/TaskMgrCore/README.md) Swift package has no third-party dependencies. Run its tests with a full Xcode installation.

```sh
swift test --package-path Packages/TaskMgrCore
```

See [build and release instructions](docs/RELEASING.md) for universal packages and checksums.
