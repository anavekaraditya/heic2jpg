# Dropline

Dropline is a native macOS menu-bar app that watches a folder for new `.heic` or `.heif` images, converts them to JPEG, and saves the finished files into an output folder you choose.

## Privacy

- All processing happens locally on the Mac.
- No uploads, no analytics, no background syncing.
- The app only works with folders the user explicitly chooses.

## What it does

- Watches a chosen source folder for incoming HEIC and HEIF images.
- Converts each new image into JPEG with preserved orientation.
- Avoids duplicate conversions across repeated folder events and app relaunches.
- Rejects symlinks and non-regular files during scans.
- Stores folder access using security-scoped bookmarks for release builds.

## Run locally

1. Open [HeicAirDropConverter.xcodeproj](/Users/adityaanavekar/Downloads/heic2jpg/HeicAirDropConverter.xcodeproj) in Xcode.
2. Select the `HeicAirDropConverter` scheme and `My Mac`.
3. Press Run.
4. Choose a source folder and output folder from the menu bar app.

## Build a shareable beta

### Xcode flow

1. Open [HeicAirDropConverter.xcodeproj](/Users/adityaanavekar/Downloads/heic2jpg/HeicAirDropConverter.xcodeproj).
2. Select `Any Mac` or `My Mac`.
3. Choose `Product > Build` for a quick release validation.
4. Choose `Product > Archive`.
5. In the Organizer, export the archived app as a direct-download macOS app.
6. Compress the exported `Dropline.app` into a ZIP before sharing it with testers.

### Command-line beta ZIP

Run:

```bash
./scripts/package-beta.sh
```

This builds the Release app and creates:

```text
build/release/Dropline-beta.zip
```

## Release notes for testers

- Direct-download beta build.
- The first launch may require right-clicking the app and choosing `Open`.
- Users must choose the folders Dropline can access on first setup.
- If permissions become stale, use `Reset Access` in the menu panel and choose the folders again.

## Release checklist

- `swift test`
- `xcodebuild -project HeicAirDropConverter.xcodeproj -scheme HeicAirDropConverter -configuration Release build`
- Fresh first-launch test on a clean macOS user account
- Folder reselection and stale-bookmark recovery
- HEIC conversion, output collision handling, and deleted-output-folder behavior

## Notes

- The app watches a folder instead of subscribing to a private AirDrop-only event.
- The current release flow is ready for direct-download beta sharing.
- Notarization can be added later once an Apple Developer account is available.
