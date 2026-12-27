# ScreenGrab

A native, macshot-inspired screenshot, annotation and recording tool for Linux, written in
[Blood](https://blood-lang.org). One small binary: Xlib and Cairo via direct FFI, PNG via Blood's
pure `pkg/image`. Agent-facing usage skill: [`skills/screengrab/SKILL.md`](skills/screengrab/SKILL.md).
Visual direction: [`DESIGN.md`](DESIGN.md).

Freeze the screen, drag a region or click a window, annotate in place with a floating toolbar,
then copy to the clipboard, save a PNG, pin it on screen, or record the region with ffmpeg.

![ScreenGrab editor](docs/demo-editor.png)

| Selection overlay with pixel loupe | Flattened annotated output |
|---|---|
| ![Selection overlay](docs/demo-selection.png) | ![Annotated output](docs/demo-output.png) |

Shape-tied selection: handles sit on the shape itself (ellipse curve, line endpoints, freehand
extremes, number radius, rect/text frames):

![Shape-tied selection](docs/demo-shapes.png)

## Features

**Capture**
- Area, window, full-screen (`screengrab full`), last region (`screengrab last`), or fixed
  `--region X,Y,W,H`.
- Releasing the drag opens the editor immediately (no Enter needed). The overlay has a dimmed
  desktop, live `W × H` badge, 6× pixel loupe, `Tab` window mode, `?`/`F1` shortcut card,
  `Esc`/right-click cancel, and a `--delay N` countdown.
- Multi-monitor aware (Xinerama): overlay hint, toolbar and `pin` use the active monitor;
  maximized-window CSD shadow margins are trimmed; near-miss drags snap back to the covered
  monitor.

**Annotate**
- 10 tools: Select, Arrow, Line, Rect, Ellipse, Pencil, Marker, Text, Number (auto-increment),
  Censor (pixelate redaction).
- Select (`V`) does shape-tied hit-testing and handles: drag to move, drag handles to resize,
  `Delete`/`Backspace` to remove, arrows to nudge (`Shift` = 10 px), `1`–`8` / `[` `]` to restyle.
- Edit the capture area too: drag inside to move, drag border handles to resize and re-crop from
  the frozen screen, or use arrows / `Alt`+arrows when nothing is selected. Undo covers it.
- 8-colour palette, 3 stroke/text sizes, Shift constraints (squares/circles, 45° lines), unlimited
  undo/redo, contextual tool-name + keycap tip, graphite toolbar.

**Output**
- Copy PNG to clipboard (`Enter` / `C` / `Ctrl+C`), save (`Ctrl+S` / `S`), or pin (`Ctrl+P`).
- Native freedesktop notifications on save/copy/record (`--no-notify` to skip), with an in-app
  fallback card on bare X servers.
- Recording to MP4 (H.264) or GIF via `ffmpeg -f x11grab` (`screengrab record`, `--fps`,
  `--duration`, `--gif`).
- History (`screengrab history`), scriptable headless modes (`--no-edit`, `--region`, `--stdout`,
  `--copy`, `--pin`, `--save`).

## Requirements

| Purpose | Needs |
|---|---|
| Build | Blood 0.0.25, Clang 16+, Linux x86-64/arm64 |
| Runtime | X11 display, `libX11.so.6`, `libXinerama.so.1`, `libcairo.so.2` |
| Clipboard | `xclip` on `PATH` |
| Recording | `ffmpeg` on `PATH` with `x11grab` and `libx264` |

**Wayland:** ScreenGrab talks to X11 directly; on native Wayland it only sees XWayland clients.
Use an X11/Xorg session (or Xvfb/Xephyr for testing) for full-screen capture.

## Build and install

```sh
make               # prepares vendor/lib and builds bin/screengrab
make dev           # debug build with dbg() output: bin/screengrab-dev
make test          # 43 tests
make check && make lint
make install       # ~/.local/bin/screengrab + desktop entry + icon (PREFIX=... to override)
```

`make` runs `scripts/setup-libs.sh`, which copies the system's versioned X11/Xinerama/Cairo
libraries into `vendor/lib` as regular files (Blood rejects symlinks inside a package). Build-time
packages on Debian/Ubuntu: `libx11-6 libxinerama1 libcairo2`. The installed binary loads the system
libraries at runtime.

For a global hotkey, bind your desktop's custom shortcut to `screengrab area`
(GNOME: Settings → Keyboard → Custom Shortcuts, e.g. `Super+Shift+X`; similar on KDE/Xfce).
`make install` also adds a ScreenGrab application-menu entry.

## Usage

```
screengrab [area] [options]     Select a region or click a window, then annotate
screengrab window [options]     Start in window-pick mode
screengrab full [options]       Capture the whole screen at once
screengrab last [options]       Recapture the last selected region
screengrab record [options]     Record a selected region (ffmpeg x11grab)
screengrab pin [FILE]           Pin an image on screen (defaults to the latest save)
screengrab history [N]          Show the last N saved captures (default 10)
screengrab help | version
```

| Option | Meaning |
|---|---|
| `-d, --delay SECONDS` | Countdown before freeze / recording starts (`Esc` cancels) |
| `-s, --save PATH` | Save to `PATH` (explicit paths overwrite; default names never clobber) |
| `-c, --copy` | With `--no-edit`: copy straight to clipboard |
| `-p, --pin` | With `--no-edit`: pin the capture on screen |
| `--no-notify` | Skip desktop notification |
| `--no-edit` | Skip the editor and save/copy/pin immediately |
| `--stdout` | With `--no-edit`: PNG bytes to stdout, status to stderr |
| `--region X,Y,W,H` | Skip the overlay and capture this rectangle (clamped to screen) |
| `--gif`, `--fps N`, `--duration N` | `record`: GIF output (requires duration), 1–60 fps, seconds |

### Selection overlay

| Input | Action |
|---|---|
| Drag | Select an area; releasing opens the editor (or captures with `--no-edit`) |
| Click / hover a window | Capture it immediately / highlight it, `Enter` captures |
| `Tab` | Toggle area / window mode |
| `F` | Capture the whole screen immediately |
| `?` / `F1` | Toggle shortcut help card |
| `Esc` / right-click | Cancel |

### Editor shortcuts

| Input | Action |
|---|---|
| `Enter` / `Ctrl+C` / `C` | Copy PNG to clipboard and close |
| `Ctrl+S` / `S` | Save PNG and close |
| `Ctrl+P` | Pin image on screen and close |
| `Ctrl+Z` / `Ctrl+Shift+Z` / `Ctrl+Y` | Undo / redo |
| `V` | Select tool: edit annotations or the capture area |
| `A` `L` `R` `O` `P` `M` `T` `N` `B` | Arrow, Line, Rect, Ellipse, Pencil, Marker, Text, Number, Censor |
| `Tab` / `Shift+Tab` | Next / previous tool |
| `[` / `]` | Smaller / larger stroke, text size or number radius |
| `1`–`8` | Red, orange, yellow, green, blue, purple, white, black |
| Hold `Shift` | Square/circle for rect/ellipse/censor; 45° snap for line/arrow |
| `Enter` / `Esc` while typing | Commit / discard text (`Backspace` deletes a UTF-8 char) |
| `?` / `F1` | Toggle in-editor shortcut card (any key or click closes it) |
| `Esc` | In Select: deselect first, then cancel. Right-click: drop draft, then cancel |

Toolbar row 1: tools, undo/redo, **Copy**, **Save**, **Pin**. Row 2: colour swatches, size dots,
contextual tip. The full reference is always available in-app via `?` / `F1`.

### Pinned windows

Pins are borderless override-redirect windows showing the PNG. Left-drag moves; right/middle-click,
`Esc` or `Q` closes. `screengrab pin FILE` pins any common image format; with no argument it pins
the latest save.

## Headless and scripting

Use `--region` / `full` / `last` with `--no-edit` and `--save`, `--copy`, `--pin` or `--stdout` for
fully non-interactive runs on a real or virtual X display. Exit codes: `0` success, `1` runtime
failure, `2` usage/display error, `130` cancelled countdown. Under a bare virtual server:

```sh
xvfb-run -a -s "-screen 0 1920x1080x24" \
  screengrab full --no-edit --stdout > screenshot.png

# Copy a fixed rectangle to the clipboard
screengrab area --no-edit --copy --region 0,0,800,600

# Record without touching the overlay
screengrab record --region 200,150,640,480 --fps 30 --duration 10 --save clip.mp4
```

`--stdout` emits only PNG bytes on stdout so it pipes cleanly. The default timestamped filenames
use `-2`, `-3`, … suffixes; `--save PATH` writes exactly there. No daemon is left behind. Under
Xephyr, a drag release immediately yields the selection; the X server must be 32-bit BPP,
24-bit depth TrueColor (16-bit and 30-bit layouts are rejected).

## Files and environment

| Variable | Purpose |
|---|---|
| `DISPLAY` | X11 display to use (required) |
| `SCREENGRAB_DIR` | Default PNG output folder (overrides `~/Pictures/Screenshots`) |
| `SCREENGRAB_VIDEO_DIR` | Default recording folder (overrides `~/Videos/Screenshots`) |
| `XDG_STATE_HOME` | State root (default `~/.local/state/screengrab`) |

State files: `history.tsv` (saved captures), `last-capture` (path for bare `screengrab pin`),
`last-region` (`x y w h` for `screengrab last`). Temporary clipboard PNGs live in
`$XDG_RUNTIME_DIR` until `xclip` takes ownership.

## How it works

| File | Role |
|---|---|
| `src/x11.blood`, `src/cairo.blood` | Direct `extern service` FFI bindings (Xlib + Xinerama, Cairo) |
| `src/icons.blood`, `src/icon_data.blood` | Phosphor icon lookup and Cairo path fill; generated path opcodes (`scripts/gen_phosphor_icons.py`) |
| `src/gfx.blood` | `Canvas`: ARGB32 buffer + Cairo context, shapes, gradients, text, bitmap blit/zoom |
| `src/image_ops.blood`, `src/capture.blood` | `Rect`/`Rgba`/`Bitmap`, PNG via `pkg/image`, pixelation; root capture, window picking, monitor trim/snap |
| `src/annotations.blood`, `src/edit.blood`, `src/selection.blood` | Annotation model/render/flatten, Shift constraints; Select-tool geometry; capture-area handle geometry |
| `src/overlay.blood`, `src/editor.blood` | Selection overlay; editor state machine, toolbar layout/drawing, tools, undo/redo, help card |
| `src/window.blood`, `src/pin.blood`, `src/notify.blood`, `src/record.blood` | Override-redirect app/pin windows, notifications, ffmpeg commands |
| `src/state.blood`, `src/cli.blood`, `src/main.blood` | Paths/history/clipboard, CLI parser, entry pipeline |
| `src/tests.blood` | 43 tests; `make lint` reports 0 findings |

Design notes: no C shim (Xlib/Cairo structs mirrored with `@repr(C)` in Blood); software rendering
everywhere: little-endian BGRX/ARGB32 flows from `XGetImage` → `Bitmap` → `Canvas` → `XPutImage`
→ PNG; override-redirect windows need no window-manager cooperation and the overlay is mapped after
the screen is grabbed, so it never appears in its own capture.

## Tests

`make test` runs 43 tests covering geometry, selection and shape-tied Select-tool math, annotation
edit/flatten, monitor resolution and toolbar placement, CSD window trimming and drag snapping, CLI
parsing, bitmap/PNG round-trips, pixelation, Shift constraints, Cairo canvas and icon rendering,
and GVariant quoting. `make lint` reports 0 findings. Demo images are captured under Xephyr from
the Field Notes desktop in `docs/demo-scene.html`.

## Limitations

Inspired by [sw33tLie/macshot](https://github.com/sw33tLie/macshot). Not implemented: Wayland
capture/portal, scroll capture, OCR/translation, QR/barcode detection, background filters,
auto-redaction, uploads, video editing/audio/live HUD, multi-select/rotating annotations, rich
text, a daemon or preferences UI. The text tool is single-line and uses Cairo's toy text API.
