# ScreenGrab

[![BloodPkg](https://bloodpkg.org/badge/vikram-hegde/screengrab.svg)](https://bloodpkg.org/pkg/vikram-hegde/screengrab/)

ScreenGrab takes screenshots on Linux, lets you mark them up in place, and can record a region
to video or GIF. It is written in [Blood](https://blood-lang.org) and builds as one native
binary that uses Xlib and Cairo directly.

Drag out a region or click a window, and the editor opens over a frozen copy of the screen. Draw
an arrow, circle a detail, hide a private line, then copy the image, save a PNG, pin it on screen,
or press Escape to cancel.

![ScreenGrab editor](docs/demo-editor.png)

| Selecting a region | Saved PNG with annotations |
|---|---|
| ![Selection overlay](docs/demo-selection.png) | ![Annotated output](docs/demo-output.png) |

When you click an annotation with the Select tool, its handles follow the shape itself. An
ellipse has handles on its curve, a line has handles at its two ends, and a rectangle has handles
on its frame:

![Shape-tied selection](docs/demo-shapes.png)

## Install

Prebuilt files are attached to [GitHub releases](https://github.com/Vikram-Hegde/screengrab/releases):
a `.deb` for Debian and Ubuntu on amd64 or arm64, and a `.tar.gz` with the binary, desktop entry,
icon and docs. To install a downloaded package:

```sh
sudo apt install ./screengrab_0.2.1_amd64.deb
```

The `.deb` depends on `libx11-6`, `libxinerama1`, `libxext6` and `libcairo2`, and recommends
`xclip` and `ffmpeg`.

### From source

You need Blood 0.0.25 and Clang 16 or newer, plus the X11, Xinerama, Xext and Cairo libraries. On
Debian or Ubuntu the packages are `libx11-6`, `libxinerama1`, `libxext6` and `libcairo2`. Clipboard
copy needs `xclip`; recording needs `ffmpeg` built with `x11grab` and `libx264`.

```sh
make               # builds bin/screengrab
make install       # installs to ~/.local/bin plus a desktop entry and icon
make dist          # builds dist/screengrab_<version>_<arch>.deb, tarball and SHA256SUMS
```

`make` first copies the system X11, Xinerama, Xext and Cairo libraries into `vendor/lib` (Blood does
not follow symlinks inside a package) and fetches the locked `image` package with `blood pkg
fetch`. Set `PREFIX` if you want to install somewhere other than your home directory.

To start a capture or open the history viewer from the keyboard, bind `screengrab area` and
`screengrab history --pick` in your desktop settings. In GNOME that is Settings, Keyboard, Custom
Shortcuts; `Super+Shift+X` and `Super+Shift+G` work well (the installer cannot set these
automatically for every desktop). KDE and Xfce have similar panels.

Other targets: `make test` (112 tests), `make check`, `make lint`, and `make dev` (debug binary).
Pushing a tag such as `v0.2.1` runs the release workflow, which tests amd64 and arm64, builds the
`.deb` and tarball for both, and attaches them with checksums to a GitHub release.

## Usage

```
screengrab [area] [options]     Pick a region or window, then open the editor
screengrab window [options]     Start by picking a window
screengrab full [options]       Capture the whole screen
screengrab last [options]       Capture the previous region again
screengrab record [options]     Record a region with ffmpeg
screengrab pin [FILE]           Pin an image window (default: latest save)
screengrab history [N]          List recent saves (default: 10)
screengrab help | version
```

| Option | What it does |
|---|---|
| `-d, --delay SECONDS` | Wait before freezing the screen or starting a recording (`Esc` cancels) |
| `-s, --save PATH` | Save to `PATH`. Explicit paths overwrite; default names never do |
| `-c, --copy` | With `--no-edit`, copy to the clipboard without opening the editor |
| `-p, --pin` | With `--no-edit`, pin the capture without opening the editor |
| `--no-edit` | Save, copy or pin straight away |
| `--no-notify` | Skip the desktop notification |
| `--stdout` | Write PNG bytes to stdout instead of opening the editor |
| `--region X,Y,W,H` | Use this rectangle and skip region picking |
| `--gif` | For `record`, write an animated GIF instead of MP4 (needs `--duration`) |
| `--fps N` | For `record`, frames per second from 1 to 60 (default 30) |
| `--duration N` | For `record`, stop after `N` seconds |
| `--print-geometry` | Print the chosen geometry as `WxH+X+Y` (to stderr when `--stdout` is used) |
| `--pick` | With `history`, show the interactive thumbnail grid instead of a text list |

### Picking a region

Drag to mark an area. When you let go of the mouse, the editor opens straight away. Clicking a
window captures that window at once; hovering highlights it and `Enter` captures it. `Tab`
switches between area and window picking, `F` captures the whole screen, `?` or `F1` opens a card
with all the shortcuts, and `Esc` or right-click cancels.

While you drag, a small loupe follows the pointer and magnifies the pixels under it, and a badge
shows the current width and height. The dragged corner snaps to monitor and visible window edges
and centers with dashed cyan guides; hold `Alt` to bypass snapping. On a multi-monitor desktop,
the overlay and toolbar stay on the monitor you are working on. If a selection extends just past
a monitor edge, it snaps back to the monitor when you release; if you really do span two
monitors, the selection stays as drawn.

### Editing

The editor keeps the captured area bright and dims the rest of the screen. Pick a tool from the
toolbar or press its letter, then draw inside the captured area.

| Tool | Key | What it draws |
|---|---|---|
| Select | `V` | Move, resize, restyle or delete an annotation, or edit the capture area |
| Arrow | `A` | Arrow with a filled head |
| Line | `L` | Straight line |
| Rect | `R` | Rectangle; hold `Shift` for a square |
| Ellipse | `O` | Ellipse; hold `Shift` for a circle |
| Pencil | `P` | Freehand pencil stroke |
| Marker | `M` | Thick translucent highlighter stroke |
| Text | `T` | One line of text; `Enter` keeps it, `Esc` discards it |
| Number | `N` | Numbered marker; each new one takes the next number |
| Censor | `B` | Pixelates whatever sits underneath; hold `Shift` for a square |
| Blur | `U` | Box-blurs whatever sits underneath; hold `Shift` for a square |

Useful keys while drawing or editing:

- `1` to `8` choose red, orange, yellow, green, blue, purple, white or black.
- `[` and `]` or the mouse wheel change the stroke, text or number marker size.
- `Tab` and `Shift+Tab` cycle through the tools.
- `Ctrl+Z` undoes; `Ctrl+Shift+Z` or `Ctrl+Y` redoes.
- Hold `Shift` to snap lines and arrows to 45° angles. Layer `Shift` while dragging a capture-area handle to resize symmetrically around the center.
- Drawing, moving and resizing annotations snaps to the capture-area midlines and other annotations' edges and centers; hold `Alt` to bypass it.
- `G` starts the colour picker: move over the frozen screen to preview the hex/RGB value, then click to copy the hex to the clipboard and use that colour for new or selected annotations (`Esc` cancels).
- `Enter` or `Ctrl+C` copies the PNG, `Ctrl+S` saves it, `Ctrl+P` pins it, and `Ctrl+O` opens the flattened image in an external app (`$SCREENGRAB_OPEN_CMD` if set, else `xdg-open`).
- `Esc` closes the editor, or clears the selected annotation first.
- `?` or `F1` shows the shortcut card. Right-click drops a draft stroke or cancels.

**Select tool and capture area.** Clicking an annotation with `V` selects its real outline
instead of a box around it. Drag the shape to move it, drag a handle to resize it, click the
small × button beside its type label (or press `Delete` / `Backspace`) to remove it, and use
`1` to `8` or `[` `]` to restyle it. Arrow keys nudge the selection by one pixel, or ten with
`Shift`.

The capture area always shows its blue resize handles, in every tool. Drag a border handle from
any tool to resize it (hold `Shift` for symmetric resizing); the image is cropped again from the
original screen grab and snapping guides line it up with monitor/window edges. With the Select
tool active and nothing selected, Arrow keys move the area and `Alt` plus arrow keys resize its
right and bottom edges. Annotations stay attached to the pixels they were drawn over, and undo
covers area changes as well.

**Pinned images.** Pinning opens a borderless window showing the PNG. Drag it with the left mouse
button; right-click, middle-click, `Esc` or `Q` closes it. While a pin is focused, `C` copies the
image, `S` saves a copy, `P` copies its source path, `+`/`-` or the mouse wheel zoom, and `0`
resets zoom. `screengrab pin FILE` works with PNG, JPEG, GIF, WebP, BMP, QOI and PPM files. With no
file argument it pins the most recent save. Copies and pins also get a private copy under the
state `history/` folder so they appear in history even without saving to Pictures.
`screengrab history --pick [N]` opens a centered history viewer window (no screen capture
backdrop): a scrollable thumbnail rail on the left, a large preview on the right, and quick actions
for the selected capture. `↑`/`↓` or the mouse wheel scroll and select, `Enter`/`P` or the Pin
button pins it, `C` copies the image, `O` opens it externally, `Y` copies its file path, `Delete`
removes the history entry (the file stays on disk), and `Esc`, right-click or the close button
closes. The viewer does not grab the keyboard or pointer, so desktop shortcuts such as `Alt+Tab`
keep working while it is open.

**Recording.** `screengrab record` shows the same region picker, then passes the rectangle to
`ffmpeg -f x11grab`. Without `--duration` it records until `Ctrl+C`. GIF output is converted in a
second pass and needs `--duration`.

### Notifications

Saving, copying and recording send a notification through the freedesktop notification service
using `gdbus`, with `notify-send` as a fallback. Pass `--no-notify` to turn them off. If no
notification service or helper is available, ScreenGrab shows a small card in the corner for a
moment instead.

## Scripts and headless use

For scripts, combine `--region`, `full` or `last` with `--no-edit` and one or more of `--save`,
`--copy`, `--pin` or `--stdout`. Nothing waits for a mouse or key press. These examples work
against a normal X display or a virtual one:

```sh
xvfb-run -a -s "-screen 0 1920x1080x24" \
  screengrab full --no-edit --stdout > screenshot.png

screengrab area --no-edit --copy --region 0,0,800,600

screengrab record --region 200,150,640,480 --fps 30 --duration 10 --save clip.mp4
```

`--stdout` writes only PNG bytes to stdout and sends status lines and errors to stderr, so it
pipes cleanly. Default file names get `-2`, `-3` and so on rather than overwriting an older
capture; an explicit `--save PATH` is written as given. Each command exits when done and leaves
no daemon behind. Exit codes are `0` for success, `1` for a runtime failure, `2` for bad
arguments or a missing display, and `130` when a countdown is cancelled.

The X server must use a 32-bit BPP, 24-bit depth TrueColor visual. 16-bit and 30-bit layouts are
rejected with an error.

**Wayland:** ScreenGrab talks to X11 directly. On a native Wayland session it only sees XWayland
windows and cannot capture the whole desktop, so use an X11/Xorg session for full-screen
captures.

## Files and environment

| Variable | Purpose |
|---|---|
| `DISPLAY` | X11 display to use (required) |
| `SCREENGRAB_DIR` | Default folder for saved PNGs (overrides `~/Pictures/Screenshots`) |
| `SCREENGRAB_VIDEO_DIR` | Default folder for recordings (overrides `~/Videos/Screenshots`) |
| `XDG_STATE_HOME` | State root; the default is `~/.local/state/screengrab` |

State is kept in `$XDG_STATE_HOME/screengrab`. `history.tsv` lists saved captures, `last-capture`
holds the path used by bare `screengrab pin`, and `last-region` holds `x y w h` for
`screengrab last`. Temporary clipboard PNGs go in `$XDG_RUNTIME_DIR` until `xclip` takes over.

## Project layout

- `src/main.blood`, `src/cli.blood`: entry point and argument parser.
- `src/x11.blood`, `src/cairo.blood`, `src/gfx.blood`: FFI bindings and the Cairo `Canvas`.
- `src/image_ops.blood`, `src/blur.blood`, `src/capture.blood`: bitmaps, PNG, pixelation, blur, screen and window capture.
- `src/annotations.blood`, `src/edit.blood`, `src/selection.blood`, `src/snap.blood`: tools, Select geometry, handles and magnetic snapping.
- `src/overlay.blood`, `src/editor.blood`, `src/history_picker.blood`: region picker, editor, toolbar, help cards and history viewer.
- `src/window.blood`, `src/pin.blood`, `src/notify.blood`, `src/record.blood`: windows, pins, notifications and ffmpeg commands.
- `src/state.blood`, `src/icons.blood`, `src/icon_data.blood`: state, history and icons.
- `src/tests*.blood`: 109 tests. `make lint` reports 0 findings.

Xlib and Cairo are called directly from Blood; there is no C wrapper. `src/x11.blood` mirrors the
few C structs it reads with `@repr(C)`. All drawing happens in software into an ARGB32 buffer:
the same little-endian BGRA pixels move from `XGetImage` to `Bitmap`, `Canvas` and `XPutImage`,
with a channel swap when a PNG is written or read. The overlay, editor and pins are
override-redirect windows, so they need no window manager. The overlay is mapped only after the
screen has been grabbed, which keeps it out of its own screenshot.

Design notes are in [`DESIGN.md`](DESIGN.md). The demo desktop is
[`docs/demo-scene.html`](docs/demo-scene.html), rendered at 1440×900 and captured under Xephyr.
An agent-facing usage guide is in [`skills/screengrab/SKILL.md`](skills/screengrab/SKILL.md). The
icons come from [Phosphor Icons](https://phosphoricons.com); `scripts/gen_phosphor_icons.py`
regenerates `src/icon_data.blood` from the SVGs in `assets/phosphor/`.

## Limitations

Inspired by [sw33tLie/macshot](https://github.com/sw33tLie/macshot). ScreenGrab does not do native
Wayland capture through a portal, scroll capture, OCR or translation, QR or barcode reading,
background blur, automatic redaction, uploads, or video editing with trimming, zoom or audio.
There is no live recording overlay, no multi-select or rotated annotations, no rich text, no
background daemon and no settings window. Text entry is single-line and uses Cairo's toy text
API.

## License

MIT. See [`LICENSE`](LICENSE). Phosphor Icons are MIT too; license in `assets/phosphor/LICENSE`.
