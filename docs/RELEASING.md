# Building a TaskMgr release

The [CI workflow](../.github/workflows/ci.yml) tests TaskMgrCore and builds the app for pull requests and pushes to `main`. The [release workflow](../.github/workflows/release.yml) runs separately when a tag beginning with `v` is pushed. A successful release job creates a GitHub Release and uploads its packages and checksums.

## Before tagging

1. Set the same `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` in [project.yml](../project.yml) and [project.xcproj](../TaskMgr.xcodeproj/project.xcproj). Use three numeric components for the marketing version.
2. Run the tests and make a local package. Check both appearances, performance graphs, process search and startup permissions on a Mac. Keep private data out of screenshots.
3. Use a tag matching the marketing version, such as `v1.0.7` for `1.0.7`. The packaging script rejects mismatched tags.

## Local build

Run these commands at the repository root on macOS with Xcode 26 or later and XcodeGen installed.

```sh
swift test --package-path Packages/TaskMgrCore
xcodegen generate
xcodebuild build \
  -project TaskMgrCI.xcodeproj \
  -scheme TaskMgr \
  -configuration Release \
  -destination 'generic/platform=macOS' \
  ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO
scripts/package-release.sh
```

The [packaging script](../scripts/package-release.sh) checks both architectures and copies the built app to a temporary folder. It signs the copy ad hoc with the app entitlements and verifies its signature. Both the DMG and the ZIP include the [MIT license](../LICENSE) as `LICENSE.txt` next to `TaskMgr.app`. Keep the license with the app when redistributing it. This workflow does not use a Developer ID certificate or notarization. Mention this when distributing builds.

The script writes a DMG, a ZIP of the app and a SHA-256 file for each under `build/release/`. To verify a downloaded DMG, put it and its matching checksum in the same folder and run the following command there, substituting the release version.

```sh
shasum -a 256 -c TaskMgr-1.0.7-Universal.dmg.sha256
```

## Repository contents

Keep build products, signing material, generated Xcode projects and personal settings out of the source tree committed to Git. The tracked `TaskMgr.xcodeproj` and `project.yml` are the two build configurations. The generated `TaskMgrCI.xcodeproj` is disposable.

TaskMgr uses the bundle identifier `com.ctrlcvsnya.TaskMgr` and stores usage history in `~/Library/Application Support/TaskMgr`.

The update checker uses [TaskMgr for macOS releases](https://github.com/CtrlcvsNya/TaskMgr-for-macOS/releases/latest).
