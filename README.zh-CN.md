<p align="center">
  <img src="TaskMgr/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="128" height="128" alt="TaskMgr for macOS 应用图标">
</p>

# TaskMgr for macOS

**The Task Manager you miss from Windows, now on macOS.**

[English](README.md) · [技术说明](docs/ARCHITECTURE.md) · 由 **Ctrlcvs** 维护 · [MIT 许可证](LICENSE)

TaskMgr for macOS 是一款原生 macOS 任务管理器，界面布局参考 Windows 任务管理器。你可以按资源占用找出繁忙的应用，查看每个逻辑处理器的负载，或跟踪磁盘和网络活动。

**macOS 14 及以上** · 支持 Apple 芯片和 Intel · SwiftUI · 简体中文、繁體中文、English

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/performance-dark.png"><img src="docs/screenshots/performance-light.png" alt="TaskMgr 的 CPU 逐核图表和硬件概览"></picture>

## 安装

从 [GitHub Releases](https://github.com/CtrlcvsNya/TaskMgr-for-macOS/releases) 下载 `TaskMgr-<版本号>-Universal.dmg`，打开后将 `TaskMgr.app` 拖入“应用程序”。安装包使用临时签名，未经 Apple 公证，macOS 可能会阻止首次启动。也可以[从源码构建](#从源码构建)。

TaskMgr 默认跟随系统语言。系统语言不受支持时，界面显示英文。在 **设置 → 外观 → 语言**（**Settings → Appearance → Language**）中切换后立即生效，重启后仍保留选择。点击设置页底部的 **GitHub 项目** 可打开[项目仓库](https://github.com/CtrlcvsNya/TaskMgr-for-macOS)。

点击 **设置** 底部的 **检查更新**，即可将当前版本与 [GitHub 上的最新正式版](https://github.com/CtrlcvsNya/TaskMgr-for-macOS/releases/latest) 进行比较。仅在点击时联网检查。发现新版本后，点击 **查看发布页** 可阅读更新说明并下载 DMG，安装需手动完成。

## 常用功能

- **进程** 按应用合并子进程。按 **⌘F** 搜索名称、发布者或 PID，点击表头按资源占用排序。可以对进程取样或开启效率模式。在「详细信息」中可单独查看每个进程。
- **性能** 每张图保留最近 60 次采样。将鼠标悬停在图表或指标上即可查看说明。右上角的 **…** 菜单可以调整刷新速度或暂停采样。
- **应用历史记录** 在 TaskMgr 运行期间累计 CPU 时间、网络流量、磁盘写入和能耗。「用户」按账号汇总资源用量，并在可用时显示系统头像。
- **启动应用** 列出登录项和启动代理，可切换启动代理的启用状态，下次登录生效。「服务」支持查看、启动、停止和重启 launchd 任务。

### 读懂性能图表

| 设备 | 显示内容 |
| --- | --- |
| CPU | 悬停可见逻辑处理器编号、利用率和系统可识别的性能核或能效核。右键可切换到整体利用率或显示内核时间。部分 Apple 芯片支持按活跃时间加权估算实时频率。 |
| 内存 | 显示已安装容量和可用总容量。悬停在内存组成条上可查看使用中、已压缩、缓存和空闲内存。 |
| 磁盘 | 实线表示读取速度，虚线表示写入速度。 |
| 网络 | 收发速率自动切换 bps、Kbps、Mbps、Gbps 和 Tbps。 |
| GPU | 展示型号、可用的引擎计数器和显存用量。温度取受支持设备上 GPU 传感器的最高有效读数。已分配和使用中的内存有重叠。 |

**逐进程网络统计** 在前台「进程」或「用户」页显示网络列时每 2 秒更新一次，低速模式下每 4 秒更新一次，其他情况下每 8 秒更新一次。两次采样间已结束的短连接可能无法计入。关闭 **设置 → 网络 → 监视每个进程的网络使用情况** 可停止逐进程统计和网络历史记录，性能页曲线及整机总网速仍正常更新。

### 界面预览

截图使用示例账号和模拟活动数据。另可查看详细信息页的[浅色](docs/screenshots/details-light.png)和[深色](docs/screenshots/details-dark.png)版本。

<table>
  <tr>
    <td width="50%"><b>进程</b><br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/processes-dark.png"><img src="docs/screenshots/processes-light.png" alt="进程"></picture></td>
    <td width="50%"><b>GPU</b><br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/gpu-dark.png"><img src="docs/screenshots/gpu-light.png" alt="GPU"></picture></td>
  </tr>
  <tr>
    <td width="50%"><b>应用历史记录</b><br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/app-history-dark.png"><img src="docs/screenshots/app-history-light.png" alt="应用历史记录"></picture></td>
    <td width="50%"><b>用户</b><br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/users-dark.png"><img src="docs/screenshots/users-light.png" alt="用户"></picture></td>
  </tr>
  <tr>
    <td width="50%"><b>启动应用</b><br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/startup-dark.png"><img src="docs/screenshots/startup-light.png" alt="启动应用"></picture></td>
    <td width="50%"><b>服务</b><br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/services-dark.png"><img src="docs/screenshots/services-light.png" alt="服务"></picture></td>
  </tr>
</table>

## 权限与本地数据

TaskMgr 在应用沙盒外运行，以读取进程信息。macOS 会限制部分进程的访问权限。查看登录项时，系统可能请求授权通过「系统事件」读取信息。部分服务操作需要管理员授权。

应用历史记录保存在 `~/Library/Application Support/TaskMgr/app-history.json`，可在「应用历史记录」页点击 **删除使用情况历史记录** 清除。使用 **联机搜索** 会在浏览器中搜索所选名称。CPU 频率、GPU 温度和部分驱动指标依赖未公开的系统接口，某些设备上可能无法显示。

## 从源码构建

使用 Xcode 26 或更高版本。如果 Xcode 支持仓库中的项目格式，可以直接打开 `TaskMgr.xcodeproj`。也可以在仓库根目录运行以下命令，生成与 CI 一致的工程。

```sh
brew install xcodegen
xcodegen generate
open TaskMgrCI.xcodeproj
```

选择 **TaskMgr** 方案和 **My Mac**，按需选择签名团队，然后按 **⌘R** 运行。项目使用本地 Swift 包 [TaskMgrCore](Packages/TaskMgrCore/README.md)，没有第三方运行时依赖。安装完整 Xcode 后可运行测试。

```sh
swift test --package-path Packages/TaskMgrCore
```

通用安装包的构建和校验方法见[发布说明](docs/RELEASING.md)。
