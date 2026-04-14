# Dropline Beta 1

Dropline is a lightweight macOS menu-bar app that watches a folder for new HEIC photos and automatically converts them into JPEGs.

## What’s included

- Automatic HEIC and HEIF to JPEG conversion
- Folder-based setup for source and output locations
- Duplicate protection across relaunches
- Local-only processing with no uploads or analytics
- Repair flow for resetting folder access if permissions go stale

## Install

1. Download `Dropline-beta.zip`
2. Unzip it
3. Move `Dropline.app` into `Applications`
4. Right-click `Dropline.app` and choose `Open`
5. Confirm the macOS security prompt if shown
6. Choose your source and output folders on first launch

## Notes for testers

- This is a direct-download beta and is not notarized yet.
- macOS may ask you to manually approve the app on first launch.
- All conversions happen locally on your Mac.
- If Dropline stops accessing a folder, use `Reset Access` in the menu and choose the folders again.

## Known beta limitations

- The app is not notarized yet, so first launch has extra Gatekeeper friction.
- Launch at login is intentionally not included in this beta.
- This build focuses on HEIC and HEIF input only.
