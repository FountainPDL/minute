<img src="branding/icon-source.png" width="120" alt="MINUTE icon">

# MINUTE
**Small problems. Instant solutions.** A FountainPDL's Ministry product.

Offline-first utilities, a Daily Drop and local progress, for Android, iOS,
web, Windows, macOS and Linux from one Flutter codebase.

## Get a build (no local tools needed)
- **Releases → Latest build** has the files from the last successful run on `main`.
- **Actions → Build → Run workflow** builds everything, including iOS and macOS.
- Editing files on github.com and committing triggers a new build.

| File | Platform | Note |
|---|---|---|
| `MINUTE-android.apk` | Android | Test build signed with a debug key; not for Play Store |
| `MINUTE-web.zip` | Web | Upload to any static host |
| `MINUTE-windows.zip` | Windows | Unzip and run `minute.exe` |
| `MINUTE-linux.tar.gz` | Linux | Needs GTK 3 |
| `MINUTE-macos.zip` | macOS | Not notarised; right-click → Open |
| `MINUTE-ios-unsigned.ipa` | iOS | Must be signed with an Apple developer account before it installs |

## Avoiding package conflicts
One third-party package (`shared_preferences`, exact version), a pinned Flutter
version, and native projects generated fresh on every build.

## Layout
`lib/engine` pure logic (tested) · `lib/tools` tool catalogue · `lib/screens` UI ·
`lib/core` storage and theme · `tool/`, `platform_assets/` CI packaging.

To change the icon, replace `branding/icon-source.png` and run `branding/make_icons.py`.

See [docs/STATUS.md](docs/STATUS.md) for what is and is not built yet.
