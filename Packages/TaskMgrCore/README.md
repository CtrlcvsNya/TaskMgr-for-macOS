# TaskMgrCore

[TaskMgr](../../README.md) uses this local Swift package for process sampling, hardware readings and display logic. It targets macOS 14 or later and uses only system frameworks.

## Contents

| Component | Purpose |
| --- | --- |
| `ProcessSampler` and `ProcessSnapshot` | Read per-process CPU, memory and disk counters through libproc. |
| `ProcessorSampler` | Calculate CPU usage for each logical processor. |
| `CPUFrequencySampler` and `GPUTemperatureSampler` | Read supported Apple silicon counters with IOReport and AppleSMC. Availability depends on the chip and OS. |
| `NettopSnapshot`, `NettopParser` and `LaunchctlParser` | Parse macOS command output and calculate process network rates from cumulative counters. |
| `BundlePath` and `ProcessClassifier` | Resolve app bundles and place processes into groups. |
| `ProcessFormat`, `Format`, `HeatTier` and `StartupImpact` | Format measurements and classify activity levels. |
| `taskmgr-sample` | Print the top 15 processes by CPU usage once a second. |

## Usage

```swift
import TaskMgrCore

let sampler = ProcessSampler()
_ = await sampler.sample()                 // first call primes the deltas; rates are zero
try? await Task.sleep(for: .seconds(1))
let processes = await sampler.sample()     // CPU and disk rates are now meaningful
```

- **CPU** is a share of the whole machine (100% means every core is busy), like Windows Task Manager.
- **Memory** is the physical footprint, which is what Activity Monitor calls "Memory".
- **Disk** rates are bytes per second of reads and writes since the previous sample.
- Processes that exit mid-sample, or that macOS doesn't let you inspect, are skipped.

## Test and run

From this package directory with a full Xcode installation, run the tests or start the terminal sample. Press Control-C to stop the sample.

```sh
swift test
swift run taskmgr-sample
```
