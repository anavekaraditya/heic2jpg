# Dropline

Dropline is a native macOS menu-bar app that watches a folder for new `.heic` or `.heif` images, converts them to JPEG, and saves the finished files into an output folder you choose.

<p align="center">
  <img src="docs/dropline-demo.gif" alt="A photo arrives over AirDrop in Downloads; Dropline's menu-bar panel switches to Converting, the JPEG appears as Latest Export and the processed count goes from 41 to 42." width="860">
</p>

<p align="center"><sub>AirDrop a photo, and the JPEG is waiting in your output folder. (<a href="docs/dropline-demo.mp4">MP4 version</a>)</sub></p>

## How it works

The demo above shows the whole loop:

1. **You pick two folders.** The *source* is where HEIC photos land (usually `Downloads`, where AirDrop saves them). The *output* is where JPEGs go. Dropline only accesses these two folders.
2. **A photo arrives.** Dropline watches the source folder, so any new file there triggers a scan. You don't need to open the app.
3. **It waits for the file to finish copying.** Each candidate is checked twice, and it is only converted once its size and modification date stop changing, so a half-written AirDrop transfer is never converted.
4. **It converts the photo on your Mac.** The image is decoded with ImageIO and written as a JPEG at the quality you choose (92% by default), and its orientation is kept. The original HEIC is left where it was.
5. **It records what it did.** The panel switches from *Converting* back to *Watching*, shows the file as **Latest Export**, and adds one to the processed count.

<p align="center">
  <img src="docs/dropline-pipeline.gif" alt="An isometric line drawing of a conveyor belt. Photo tiles leave an inbox tray, pass under a sensor gate and by a kiosk whose dial counts conversions, with a ledger across the belt, then go through a press that flattens each thick HEIC tile into a thin JPEG and land on an outbox pile. The label in the corner names each stage in turn: monitor, scan, index, convert, output." width="720">
</p>

<p align="center"><sub>The pipeline as a sorting line. The label in the top-right corner names the station the pointer is on. (<a href="docs/dropline-pipeline.mp4">MP4 version</a>)</sub></p>

| In the drawing | Label | Piece | File | Role |
|---|---|---|---|---|
| Inbox tray | `source` | Source folder | (chosen in settings) | Where HEIC photos land, usually `Downloads`. |
| Sensor gate | `monitor · fs` | Folder watcher | [`Sources/FolderMonitor.swift`](Sources/FolderMonitor.swift) | A `DispatchSource` on the source folder that fires on every change. |
| Kiosk with a dial | `scan · stable` | Coordinator | [`Sources/ConversionCoordinator.swift`](Sources/ConversionCoordinator.swift) | Debounces events (about 600 ms), scans the folder, skips files that are still being written or already processed, and reports `watching`, `converting`, `converted` and `failed` to the UI. |
| Ledger across the belt | `index · dedupe` | Dedupe index | [`Sources/ProcessedIndexStore.swift`](Sources/ProcessedIndexStore.swift) | Remembers each file by a hashed path, its size and its modification date, so relaunching the app or a repeated folder event never creates a duplicate. |
| Press (thick tile in, thin tile out) | `convert · jpeg` | Converter | [`Sources/HEICConversionSupport.swift`](Sources/HEICConversionSupport.swift) | Rejects symlinks and non-regular files, picks a free output name (`IMG_4821.jpg`, then `IMG_4821-converted-1.jpg`, and so on), and writes the JPEG. |
| Outbox pile | `output · jpg` | Output folder | (chosen in settings) | Where the finished JPEGs are saved. |

Two more pieces don't appear in the drawing:

| Piece | File | Role |
|---|---|---|
| Folder access | [`Sources/BookmarkStore.swift`](Sources/BookmarkStore.swift) | Saves security-scoped bookmarks so the folders stay accessible across launches in sandboxed release builds. |
| Menu-bar UI | [`Sources/MenuBarContentView.swift`](Sources/MenuBarContentView.swift) | The panel in the demo: status, processed count, source and output folders, and the latest export. |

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

1. Open `HeicAirDropConverter.xcodeproj` in Xcode.
2. Select the `HeicAirDropConverter` scheme and `My Mac`.
3. Press Run.
4. Choose a source folder and output folder from the menu bar app.

## Build a shareable beta

### Xcode flow

1. Open `HeicAirDropConverter.xcodeproj`.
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
- Both animations are illustrations, not screen recordings. The demo at the top is built with the Stageshow kit; [`docs/demo/REHEARSAL.md`](docs/demo/REHEARSAL.md) explains how to rebuild it. The pipeline drawing is a Hairline figure, [`docs/demo/sorting-line.js`](docs/demo/sorting-line.js). Open [`docs/demo/hairline-sorting-line.html`](docs/demo/hairline-sorting-line.html) in a browser to hover it yourself, or press play to watch the tour.
