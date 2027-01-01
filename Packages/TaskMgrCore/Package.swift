// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "TaskMgrCore",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "TaskMgrCore", targets: ["TaskMgrCore"]),
        .executable(name: "taskmgr-sample", targets: ["taskmgr-sample"]),
    ],
    targets: [
        .target(name: "TaskMgrCore"),
        .executableTarget(name: "taskmgr-sample", dependencies: ["TaskMgrCore"]),
        .testTarget(name: "TaskMgrCoreTests", dependencies: ["TaskMgrCore"]),
    ]
)
