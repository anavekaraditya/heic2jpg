# Dropline demo: rehearsal notes

An animated illustration (not a screen recording) of Dropline's loop, built with the Stageshow kit and exported to `docs/dropline-demo.gif` and `docs/dropline-demo.mp4`.

## Story (about 15.5 s, loops)

1. The cursor clicks Dropline's menu-bar icon. The panel opens: *Watching Downloads*, 41 processed, latest export `IMG_4820.jpg`.
2. `IMG_4821.HEIC` arrives in Finder's Downloads list (an AirDrop arrival).
3. The status changes to *Converting* (orange), and a copy of the thumbnail flies from the Finder row into **Latest Export**.
4. It lands: `IMG_4821.jpg`, 42 processed, back to *Watching Downloads*. This frame is held for about 2.8 s and is also the poster.
5. A click on the icon closes the panel, and the arrival leaves with it.

## Built from

- Gold example copied: `finder` (Finder list chrome, sidebar, stripes). Motion borrowed from `subscriptions` (a `Fly` into a row, then a rolling count).
- Panel content mirrors `Sources/MenuBarContentView.swift`: hero card, processed count, Source and Output rows, Latest Export.
- The menu-bar glyph is the app's own `MenuBarIcon` asset.

## Rehearsal gate

`film.mjs --gate` passes every check except one line, which is deliberate:

> `div.ss-popover opens within a gutter of the stage's top edge`

A menu-bar extra's panel hangs directly under the macOS menu bar, and the menu bar is the top of the screen. Moving the panel 50 px down would make it look detached from its icon.

## Not checked

- No `compact` (358 px) design. The README embeds a fixed-size GIF, which GitHub scales down on phones.
- Dark mode was not filmed.

## Rebuild

1. Copy `index.tsx`, `dropline.css` and `menubar.png` into `examples/dropline/` of the Stageshow skill. That directory holds `kit/`, `examples/wikipedia/*.jpg` and the playground.
2. Run `npx vite playground --config playground/vite.config.ts --port 5199`.
3. Run `CHROME_PATH=<chrome> node record.mjs ./frames` from the skill folder. It captures one loop at 4× slow motion, about 25 fps of scene time.
4. Assemble the frames:

```bash
ffmpeg -f concat -safe 0 -i frames/list.txt -vf "fps=25,scale=1200:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=192:stats_mode=diff[p];[b][p]paletteuse=dither=sierra2_4a:diff_mode=rectangle" -loop 0 dropline-demo.gif
```

## Pipeline drawing (`sorting-line.js`)

A Hairline figure, built with the `hairline-create` skill. It is a self-contained page: `hairline-sorting-line.html`.

- **What it is:** a conveyor belt. Photo tiles go from an inbox tray, under a sensor gate (the monitor), past a kiosk whose dial counts conversions (the coordinator, linked by a dashed guide to a ledger, the dedupe index), and through a press that flattens each thick HEIC tile into a thin JPEG. They end on the outbox pile.
- **What the pointer does:** hovering a station slows the belt to a fifth of its speed, gives that station the bright edge, and names it in the read-out. At rest, the press is the bright mark. The slider sets the belt speed.
- **Tour:** gate, kiosk, ledger, press, outbox, then off the figure.
- **Look check:** `look.mjs` passes the frame, read-out and console checks. It warns that hovering changes only about 27% of the ink at 240 px. That's expected, because the answer slows the belt and moves the highlight rather than moving parts.
- **Rebuild:** run `node <hairline-create>/build.mjs sorting-line.js`. Then run `node record-pipeline.mjs "file://$PWD/hairline-sorting-line.html?theme=light" ./frames 13` and assemble the frames with ffmpeg, cropping to the plate. The GIF is the first 12.1 s, one lap.
