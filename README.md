# ScreenGrab

A native, macshot-inspired screenshot, annotation and recording tool for Linux — written in
[Blood](https://blood-lang.org). Agent-facing usage skill: [`skills/screengrab/SKILL.md`](skills/screengrab/SKILL.md).

ScreenGrab freezes the screen, lets you drag a region or click a window, annotates in place with a
floating two-row toolbar, then copies the result to the clipboard, saves a PNG, pins it on screen
or records the region with ffmpeg. It is one small native binary: Xlib and Cairo are called
directly from Blood (no Electron, no GTK/Qt, no C shim), and PNG encoding/decoding comes from
Blood's pure `pkg/image`.

![Selection overlay](docs/demo-selection.png)

![Editor toolbar and annotations](docs/demo-editor.png)

Shape-tied selection: clicking the ellipse curve selects it and its handles sit on the curve; a
line gets endpoint handles (no bounding box):

![Shape-tied selection](docs/demo-shapes.png)

The flattened result of the editor session above (`docs/demo-output.png`), with the Select tool
(`V`) showing the editable bounding box and handles for the ellipse:

![Annotated output](docs/demo-output.png)

Every successful save, copy or recording sends a native desktop notification (GNOME banner /
notification center) with the saved path or copied pixel size; pass `--no-notify` to skip it.

## Features

**Capture**

- Area selection on a frozen, dimmed desktop with crosshair guides, live `W × H` badge and a 6×
  pixel loupe with coordinates. **Releasing the drag opens the annotation editor immediately —
  no confirmation key** (the same applies to `--no-edit`: releasing captures straight away)
- Window snapping: hover highlights the top-level window under the cursor (title-less bounds,
  dimensions badge); click to grab that window immediately
- `Tab` toggles window mode, `F` captures the full screen at once, `Esc` / right-click cancels,
  `?` / `F1` shows a shortcut help card
- Full-screen capture (`screengrab full`), repeat last region (`screengrab last`), explicit
  rectangles for scripts (`--region X,Y,W,H`)
- Capture delay with a compact countdown card (`--delay 5`, `Esc` cancels)
- **Multi-monitor aware** (Xinerama): the selection overlay hints/help, countdown card, editor
  toolbar and `pin FILE` centring use the monitor under the pointer / containing the selection.
  The editor toolbar is confined to the monitor that fully contains the selection (or the whole
  screen when a selection spans monitors), so it never spills onto a neighbouring monitor's top
  bar. **Window snapping trims invisible CSD shadow margins** — a maximized Chrome window that X
  reports as 1952×1122 at (-16,-10) on a 1920×1080 monitor snaps to exactly 1920×1080 instead of
  leaking the next monitor's top bar. **Drag selections that overshoot a monitor edge by less
  than 5%** snap back to the fully covered monitor on release; selections that genuinely span
  monitors (or `--region`) keep their exact bounds. Full-screen capture and cross-monitor drags
  still use the whole X11 root

**Annotate** (in-place editor over the frozen desktop)

- Ten tools: **Select**, **Arrow, Line, Rectangle, Ellipse, Pencil, Marker (highlighter), Text,
  Number (auto-incrementing), Censor (pixelate redaction)**
- **Select tool (`V`)**: click an annotation's own shape — not a loose bounding box — to select
  it. Selection chrome hugs the shape: ellipses, lines, arrows, freehand strokes and numbered
  markers show accent highlights along their actual geometry with handles placed on the shape
  (points on the ellipse curve, round endpoint handles for lines/arrows, extreme-point handles
  for pencil/marker, diagonal circle handles for numbers; rectangles/censor/text keep frame
  handles). Drag to move, drag a handle to resize — lines/arrows drag their endpoints, numbers
  drag their radius — `Delete`/`Backspace` deletes, arrow keys nudge (Shift = 10 px), and
  `1`–`8` / `[` `]` restyle the selected annotation directly
- **Edit the capture area too** (Select tool): the blue handles on the capture border resize the
  screenshot area and re-crop it from the frozen full-screen grab; dragging empty space inside
  the area moves it; annotations stay anchored to the pixels they were drawn over. With no
  annotation selected, arrow keys move the capture area and `Alt`+arrows resize its right/bottom
  edge. Undo/redo covers area changes as well
- Eight-colour palette and three stroke sizes; tool shortcuts `A L R O P M T N B`, `[`/`]` for
  size, `1`–`8` for colour
- `Shift` constrains rectangles/ellipses/censor boxes to squares/circles and lines/arrows to 45°
- Single-line text editing with live caret, Enter to commit, Esc to cancel
- Unlimited undo/redo (`Ctrl+Z`, `Ctrl+Shift+Z` / `Ctrl+Y`)
- Single-key actions: `C` copy, `S` save, `Tab` / `Shift+Tab` cycles tools, `?` / `F1` opens an
  in-editor shortcut card covering every action

**Output**

- `Enter` or `Ctrl+C`: copy PNG to the X11 clipboard (`xclip`)
- `Ctrl+S` or the **Save** button: write PNG (default `~/Pictures/Screenshots/Screenshot_*.png`,
  never clobbers existing files; an explicit `--save PATH` is used verbatim)
- `Ctrl+P` or **Pin**: float the annotated image in a draggable, always-on-top window
  (left-drag moves, right/middle-click or Esc closes). `screengrab pin [FILE]` works standalone
- Named colours and a modern frosted-glass toolbar: layered elevation shadow, dark gradient panel with top gloss, gradient accent tiles for the active tool/size and Copy, icon+label action buttons, inset wells for swatches and sizes, tactile colour chips and a tool-name + keycap tip
- **Native completion notifications**: saving, copying or recording sends a real desktop
  notification through the freedesktop.org notification service (GNOME banner + notification
  center, via `gdbus` or `notify-send`), e.g. "Copied to clipboard — 880 × 480 px" or
  "Screenshot saved — /path.png". `--no-notify` or `--stdout` skips it. If no notification
  service/helper exists (bare X server), a small in-app card with the same text is used instead

**Extras**

- **Recording** to MP4 (H.264) or animated GIF through `ffmpeg -f x11grab`
  (`screengrab record`, with the same selection overlay; `--fps`, `--duration`, `--gif`)
- **History**: recent saves listed by `screengrab history [N]`; `screengrab pin` with no argument
  pins the most recent save
- **Scriptable / headless**: `--no-edit`, `--region`, `--stdout`, `--copy`, `--pin`, `--save`
  (see [Headless and scripting](#headless-and-scripting))

## Requirements

| Purpose | Needs |
|---|---|
| Build | Blood 0.0.25 (`~/.blood/bin/blood`), Clang 16+, Linux x86-64/arm64 |
| Runtime capture/UI | An X11 display (an X11 session, or XWayland), `libX11.so.6`, `libXinerama.so.1`, `libcairo.so.2` |
| Clipboard copy | `xclip` on `PATH` |
| Recording | `ffmpeg` on `PATH` with `x11grab` and `libx264` |

> **Wayland note:** ScreenGrab talks to X11 directly. On a native Wayland session it can only see
> XWayland clients and cannot capture the full desktop; log into an X11/Xorg session (or test
> against Xvfb/Xephyr) for full-screen capture. This is the main difference from macshot, which
> uses Apple's ScreenCaptureKit.

## Build and install

```sh
make                 # prepares vendor/lib, builds bin/screengrab (release)
make dev             # debug build with dbg() output: bin/screengrab-dev
make test            # runs the Blood test suite
make check && make lint
make install         # installs to ~/.local/bin + desktop entry + icon (PREFIX=... to override)
```

`make` first runs `scripts/setup-libs.sh`, which copies the system's `libX11.so.6`,
`libXinerama.so.1` and `libcairo.so.2` into `vendor/lib` as regular files named `libX11.so` /
`libXinerama.so` / `libcairo.so`. Runtime
packages on most distros do not ship the unversioned linker names, and Blood refuses symlinks
inside a package, hence the copy. The installed binary itself loads the system libraries at
runtime, just like any other X11/Cairo program. On Debian/Ubuntu the build-time runtime packages
are `libx11-6`, `libxinerama1` and `libcairo2`.

To build manually without `make`:

```sh
./scripts/setup-libs.sh
blood build -o bin/screengrab
```

Then put `bin/screengrab` (or the installed `~/.local/bin/screengrab`) on your `PATH`.

### Global hotkey (desktop integration)

ScreenGrab is a one-shot CLI, so it composes with your desktop's shortcut manager.

- **GNOME**: Settings → Keyboard → View and Customize Shortcuts → Custom Shortcuts → `+`
  - Name: `ScreenGrab area`, Command: `screengrab area`, Shortcut: e.g. `Super+Shift+X`
  - Optional: `screengrab full`, `screengrab record --duration 15`, `screengrab last`
- **KDE Plasma**: System Settings → Shortcuts → Custom → Add Command
- **Xfce**: Keyboard → Application Shortcuts → Add `screengrab area`

`make install` also adds a **ScreenGrab** application-menu entry (`packaging/screengrab.desktop`).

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
| `-d, --delay SECONDS` | Countdown before the screen is frozen (or before recording starts) |
| `-s, --save PATH` | Save to `PATH`; also pre-fills the editor's **Save** button. Explicit paths are written verbatim (overwrite); default names never clobber |
| `-c, --copy` | With `--no-edit`: copy straight to the clipboard |
| `-p, --pin` | With `--no-edit`: pin the capture on screen |
| `--no-notify` | Do not send a desktop notification after save/copy/record |
| `--no-edit` | Skip the editor and save/copy/pin immediately |
| `--stdout` | With `--no-edit`: write PNG bytes to stdout; implies `--no-edit`; status/errors go to stderr |
| `--region X,Y,W,H` | Skip the selection overlay and use this rectangle (clamped to the screen) |
| `--gif` | `record`: write an animated GIF (requires `--duration`) |
| `--fps N` | `record`: frame rate, 1–60 (default 30) |
| `--duration N` | `record`: seconds to record (default: until `Ctrl+C` for MP4) |

`--delay=3`, `--save=PATH`, `--region=X,Y,W,H`, `--fps=N`, `--duration=N` are accepted too.

### Examples

```sh
screengrab                                  # select, annotate, Enter copies, Ctrl+S saves
screengrab window                           # click a window to grab it
screengrab full --delay 3                   # countdown, then edit a full-screen grab
screengrab last --no-edit --save latest.png # re-capture the previous rectangle silently
screengrab area --no-edit --copy            # select and copy without the editor
screengrab area --no-edit --pin             # select and pin without the editor
screengrab record --gif --fps 10 --duration 5 --save demo.gif
screengrab pin shot.png                     # pin an existing image
screengrab history 5
```

### Selection overlay

| Input | Action |
|---|---|
| Drag | Select an area — releasing opens the editor immediately (or captures with `--no-edit`) |
| Click a window | Capture the window under the cursor immediately (window bounds are exact) |
| Hover a window | Highlight the top-level window under the pointer; `Enter` captures the hovered window |
| `Tab` | Toggle between area mode and window mode |
| `F` | Capture the whole screen immediately |
| `?` / `F1` | Toggle the selection shortcut help card |
| `Esc` / right-click | Cancel the overlay |

The capture area is moved/resized **inside the editor** with the Select tool (`V`) — see below —
so there is no extra confirmation state in the overlay. The loupe follows the cursor during
selection and shows zoomed pixels with coordinates.

### Editor shortcuts and toolbar

| Input | Action |
|---|---|
| `Enter` / `Ctrl+C` / `C` | Copy PNG to clipboard and close |
| `Ctrl+S` / `S` | Save PNG and close |
| `Ctrl+P` | Pin image on screen and close the editor |
| `Esc` | Deselect the selected annotation first (in Select tool); otherwise cancel (right-click first drops an in-progress draft, then cancels) |
| Arrows | In Select tool: nudge the selected annotation; if nothing is selected, move the capture area (`Shift`: 10 px) |
| `Alt` + arrows | In Select tool with nothing selected: resize the capture area's right/bottom edge (`Shift`: 10 px) |
| `Ctrl+Z` / `Ctrl+Shift+Z` / `Ctrl+Y` | Undo / redo |
| `V` | **Select tool** — click an annotation, drag to move, drag handles to resize, `Del`/`Backspace` to delete, `1`–`8` / `[` `]` to restyle |
| `A` `L` `R` `O` `P` `M` `T` `N` `B` | Arrow, Line, Rectangle, Ellipse, Pencil, Marker, Text, Number, Censor |
| `Tab` / `Shift+Tab` | Next / previous tool |
| `[` / `]` | Smaller / larger stroke (text size, marker thickness, marker radius) |
| `1`–`8` | Colour: red, orange, yellow, green, blue, purple, white, black |
| Hold `Shift` while dragging | Square/circle for rectangles/ellipses/censor; 45° snap for lines/arrows |
| `Backspace` while typing | Delete last character (UTF-8 aware) |
| `Enter` / `Esc` while typing | Commit / discard text (while typing, other keys are inserted as text) |
| `?` / `F1` | Toggle the in-editor shortcut card (any key or click closes it) |
| Right-click while typing / drawing | Discard the draft |

The complete shortcut reference is also available at any time from inside the app: press `?`
(or `F1`) in the selection overlay or in the editor.

Toolbar row 1: Select plus the nine annotation tools, undo, redo, **Copy**, **Save**, **Pin**.
Toolbar row 2: colour swatches, size dots, and a contextual tip. Clicking the **Copy**/**Save**/**
**Pin** buttons behaves exactly like the shortcuts. Failed copies (for example when `xclip` is
missing) keep the editor open and show a red toast instead of losing the capture.

#### Select tool (`V`) — annotations **and** the capture area

With Select active the capture border shows eight blue handles and a small **Capture area** pill
(when no annotation is selected).

*Annotations — shape-tied hit testing and selection*

- **Hit testing follows the drawn shape**, not its bounding box: click an ellipse's curve (not
  the empty corners or centre), a line/arrow's stroke or head, a rectangle's outline, a
  pencil/marker's path, a circle marker, or anywhere inside text or a censor block. Overlapping
  shapes resolve topmost-first.
- The selected shape is highlighted along its own geometry and gets handles placed on the shape:
  - **Ellipse**: 8 handles on the curve (cardinal + diagonal points); no bounding box.
  - **Line / Arrow**: round handles at the two endpoints; dragging one moves that endpoint
    directly (the arrow head follows automatically).
  - **Number**: 4 diagonal handles on the circle; dragging any sets the radius from the pointer
    distance to the centre.
  - **Pencil / Marker**: 4 handles at the stroke's leftmost/rightmost/topmost/bottommost points;
    dragging one resizes along that axis.
  - **Rect / Censor / Text**: the outline or text box is highlighted with 8 frame handles.
- Drag the shape/box to move it (clamped inside the captured area); hover shows the move cursor
  on the shape and the matching resize cursor over each handle. A small label names the
  annotation type.
- `Delete` or `Backspace` deletes the selected annotation (undo restores it).
- Arrow keys nudge the selection by 1 px (`Shift`: 10 px).
- `1`–`8` recolours the selected annotation; `[` / `]` changes its stroke size / font size /
  radius.
- `Esc` deselects but keeps the editor open; clicking empty canvas also deselects.

*Capture area*

- **Move**: drag empty space inside the capture area (this also deselects any annotation in the
  same gesture). The area shifts inside the frozen full-screen capture, clamped to the screen.
- **Resize**: drag any of the eight blue handles on the capture border; the opposite edge/corner
  stays fixed and the screenshot is re-cropped from the frozen full-screen grab (minimum 8 px).
- **Keyboard**: with no annotation selected, arrow keys move the capture area and `Alt`+arrows
  resize its right/bottom edge (`Shift`: 10 px).
- Annotations stay anchored to the pixels they were drawn over: their region-local coordinates
  shift automatically, so moving/expanding the area never drags drawings off the content.
- Undo/redo (`Ctrl+Z`, `Ctrl+Shift+Z`, `Ctrl+Y`) restores the capture area together with the
  annotations, and the toolbar re-positions itself around the new area.
- Switching to any other tool clears the annotation selection and hides the Select chrome;
  drawing with another tool works as before.

### Pinned windows

Pins are borderless override-redirect windows containing the annotated PNG with a thin frame.
Left-drag moves one; right-click, middle-click, `Esc` or `Q` (after clicking the pin) closes it.
`screengrab pin FILE` pins any PNG/JPEG/GIF/WebP/BMP/QOI/PPM file; without `FILE` it uses the most
recent save from history.

## Headless and scripting

There are two levels of "headless":

1. **No human interaction, on a real/virtual X display.** Use `--region` (or `full`/`last`) with
   `--no-edit` and `--save`, `--copy`, `--pin` or `--stdout`. Nothing waits for the pointer or
   keyboard. Exit codes: `0` success, `1` runtime failure (capture/encode/save/copy/ffmpeg),
   `2` bad usage/missing display, `130` cancelled during a delay countdown.
2. **No physical display at all.** Run against a virtual X server. `Xvfb` is the usual choice:

   ```sh
   xvfb-run -a -s "-screen 0 1920x1080x24" \
     screengrab full --no-edit --stdout > screenshot.png
   ```

   (For interactive annotation under a nested X server, `Xephyr :7 -screen 1440x900` works too;
   the whole test suite and demo images in this repository were verified under Xephyr.)
   The X server must use a 32-bit BPP, 24-bit depth TrueColor visual (the normal Xorg default);
   16-bit and 30-bit layouts are rejected with a clean error.

Pipeline-friendly behaviour:

- `--stdout` writes only PNG bytes to stdout; all status lines and errors go to stderr, so
  `screengrab area --region … --no-edit --stdout | pngoptimizer` is safe.
- Explicit `--save PATH` paths overwrite deterministically. Default timestamped filenames use
  `-2`, `-3`, … suffixes before the extension instead of clobbering.
- `--region X,Y,W,H` bypasses the overlay and needs no pointer. (Driving the overlay with
  synthetic mouse events works too: a drag release immediately yields the selection.)
- `record` with `--duration N` exits on its own; without it, stop MP4 recording with `Ctrl+C`
  (the terminal delivers SIGINT to ffmpeg too, which finalizes the MP4). GIF always needs
  `--duration` because it is converted in a second pass.
- No daemon or lingering process is left behind (clipboard ownership is handed to `xclip`).
- Native notifications are sent asynchronously through the session D-Bus and return in a few
  milliseconds, so the default save/copy/record exits immediately. `--no-notify` (or `--stdout`)
  suppresses the notification call entirely; only the in-app fallback card (used when neither
  `gdbus` nor `notify-send` works) keeps the process alive for ~1.7 s.

```sh
# Copy a fixed rectangle to the clipboard from a script
screengrab area --no-edit --copy --region 0,0,800,600

# Timestamped default save, print the saved path on stdout
path=$(screengrab full --no-edit | sed -n 's/^Saved //p')

# Record a region without interacting with the overlay
screengrab record --region 200,150,640,480 --fps 30 --duration 10 --save clip.mp4
```

## Files and environment

| Variable | Purpose |
|---|---|
| `DISPLAY` | X11 display to use (required) |
| `SCREENGRAB_DIR` | Default PNG output folder (overrides `$XDG_PICTURES_DIR/Screenshots` / `~/Pictures/Screenshots`) |
| `SCREENGRAB_VIDEO_DIR` | Default recording folder (overrides `~/Videos/Screenshots`) |
| `XDG_STATE_HOME` | Where `screengrab/` state lives (default `~/.local/state/screengrab`) |

State kept in `$XDG_STATE_HOME/screengrab`:

- `history.tsv` — timestamp, dimensions and path of saved captures
- `last-capture` — path of the most recent save (used by bare `screengrab pin`)
- `last-region` — `x y w h` of the last selected area (used by `screengrab last`)

Temporary clipboard PNGs go to `$XDG_RUNTIME_DIR` (or `/tmp`) and are removed once `xclip` has
taken ownership; temporary recording intermediates are removed after GIF conversion.

## How it works

Everything is Blood (`src/*.blood`, package `image` from Blood's standard packages):

| File | Role |
|---|---|
| `src/x11.blood` | Direct `extern service` bindings to Xlib (`XGetImage`, `XCreateWindow`, `XPutImage`, grabs, event decoding, window tree, pointer query) and Xinerama monitor rectangles, with C structs mirrored via `@repr(C)` |
| `src/cairo.blood` | Direct bindings to Cairo's software rasterizer (`cairo_image_surface_create_for_data`, paths, text, patterns) |
| `src/gfx.blood` | `Canvas`: an owned ARGB32 pixel buffer plus Cairo context, rounded rectangles, lines, arrows, circles, ellipses, text metrics/shadow, bitmap blitting, nearest-neighbour zoom |
| `src/image_ops.blood` | `Rect`, `Rgba`, `Bitmap` (BGRA), PNG decode/encode via `pkg/image`, crop, pixelation redaction |
| `src/annotations.blood` | Annotation model, Shift constraints, tool metadata (Select + 9 annotation tools), rendering of every tool, `flatten` |
| `src/selection.blood` | Pure selection geometry shared by the editor's capture-area editing (and tests): handle positions/hit-testing, move/resize/edge-resize with bounds and minimum-size rules |
| `src/edit.blood` | Pure geometry for the Select tool: shape-aware hit tests (ellipse curve, line/stroke distance, arrow head, etc.), shape-tied handles, topmost picking, move, endpoint/radius/handle resize, text scaling, restyling, deletion and area-shift helpers |
| `src/capture.blood` | Root-window capture, top-level window enumeration, topmost window hit-testing, monitor-trimmed window rects and drag-selection overshoot snapping |
| `src/window.blood` | Override-redirect app window backed by a `Canvas` and pushed with `XPutImage` |
| `src/overlay.blood` | Selection overlay (dim/bright regions, badge, loupe, window hover, live drag, help card, countdown card) |
| `src/editor.blood` | Editor state machine, monitor-confined toolbar layout/hit-testing/drawing, all tools + Select-tool annotation move/resize/delete and capture-area move/resize/recrop, snapshot undo/redo, text entry, single-key actions, shortcut help card, error toasts |
| `src/notify.blood` | Native freedesktop.org notifications (`gdbus` → `org.freedesktop.Notifications.Notify`, `notify-send` fallback, GVariant quoting) with an in-app fallback card when no notification service exists |
| `src/pin.blood` | Floating pin windows (drag, raise, focus, close) |
| `src/record.blood` | ffmpeg command construction for MP4 and two-pass GIF |
| `src/state.blood` | Default paths, timestamps, history, last region, non-clobber naming, `xclip` clipboard |
| `src/cli.blood` | Argument parser (including `--no-notify`) and help text |
| `src/main.blood` | Entry point and capture pipeline |
| `src/tests.blood` | 42 tests: geometry, selection handles/move/resize, shape-tied hit-testing and shape handles, endpoint/radius editing, annotation move/resize/restyle/delete, area-shift anchoring, stacked/side-by-side monitor resolution, monitor-confined toolbar placement, CSD window trimming and drag overshoot snapping, CLI, bitmaps/PNG round-trip, pixelation, Shift constraints, Cairo canvas, annotation flattening, naming, GVariant quoting |

Design notes:

- **No C shim.** Blood's FFI declarations stand in for `Xlib.h`/`cairo.h`; `src/x11.blood` mirrors
  the handful of C structs it reads (`XImage`, `XEvent` as 24 longs, `XWindowAttributes`,
  `XSetWindowAttributes`). The linker only needs the two shared libraries.
- **Software rendering everywhere.** Xlib and Cairo speak little-endian 32-bit BGRX/ARGB32, so
  the same buffer layout flows from `XGetImage` to `Bitmap` to `Canvas` to `XPutImage` and back to
  PNG with only two channel swaps at the PNG boundary.
- **Override-redirect windows** mean no window manager cooperation is required for the overlay,
  toolbar, countdown or pins, and the overlay never appears in its own frozen capture (the screen
  is grabbed before the overlay is mapped).
- **Zero lingering state**: each invocation is a normal process; pins live only while their
  windows are open.

## Tests

`make test` runs 42 tests, all passing: geometry and rect math, selection handle hit-testing,
moving/resizing/edge-resizing with bounds and minimum-size rules, shape-tied hit tests and
handles (ellipse curve, lines, arrows, freehand extremes, circles), endpoint and radius editing,
shifting annotations with the capture area, stacked/side-by-side monitor resolution,
monitor-confined toolbar placement, maximized-window shadow trimming and drag-selection
overshoot snapping, GVariant quoting, Select
tool annotation boxes/hit-testing/move/resize (shapes, lines, freehand, text, numbered markers),
restyling and deletion helpers, CLI parsing/validation, BGRA bitmaps, PNG round-trip through
`pkg/image`, pixelation block averages, Shift constraints, annotation deep-copy and numbering,
Cairo canvas drawing/measuring, flattening strokes, text and redaction onto the base image, and
`unique_path` extension handling. `make lint` reports 0 findings (`blood-lint.json` allows
`large_copy_struct` for the mirrored `XImage` header).

## macshot comparison and limitations

Inspired by [sw33tLie/macshot](https://github.com/sw33tLie/macshot): the pipeline (overlay →
selection → in-place annotation toolbar → copy/save/pin) and many interaction details follow it.
This project is an independent Linux implementation in Blood and deliberately keeps a tight
scope.

Not implemented (yet): native Wayland capture/portal, scroll capture, OCR/translation, QR/barcode
detection, beauty/background filters, auto-redaction of PII, uploads/cloud services, a full video
editor (trim/zoom/cursor effects), multi-select or rotating annotations, rich text formatting, a
menu-bar agent/daemon, or configurable preferences UI. Recording has no audio and no live HUD.
The text tool is single-line and uses Cairo's toy text API (`Sans`).

## Why "ScreenGrab"?

A plain, descriptive name for a tool that grabs the screen. **Blood** appears only where it
belongs: the language the app is written in ([blood-lang.org](https://blood-lang.org)).

## License

No license file has been added yet; add one before distributing.
