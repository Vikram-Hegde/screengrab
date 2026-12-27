---
name: screengrab
description: Capture, annotate, copy, pin or record the Linux screen with the `screengrab` CLI (X11). Use when asked for a screenshot or crop, an annotated image, screen recording (MP4/GIF), clipboard/pinned captures, scripted/headless captures (including under Xvfb/Xephyr), or driving the interactive overlay/editor and hotkey workflow.
---

ScreenGrab is a one-shot Linux CLI: it captures a region, window, full screen or last region; annotates in a GUI editor; saves PNG, copies to the X11 clipboard, pins on screen, or records MP4/GIF via ffmpeg. Use it for real desktop captures and for scripted image capture. `screengrab --help` is the authoritative option list; `README.md` in the ScreenGrab repo covers the exhaustive GUI reference.

## Mental model

- **X11 only.** Every capture needs a working `DISPLAY` (X11 session or XWayland) at 32bpp with 24-bit depth TrueColor. Native Wayland capture is unsupported.
- **One-shot process.** No daemon; each invocation starts, captures, outputs and exits. Pins and recordings last only while their process/window is open.
- **Two modes.** Interactive (`screengrab area|window|record` without `--region`/`full`) opens the selection overlay and optional editor. Non-interactive uses `--no-edit` with `--region`, `full`, `last` or `--stdout` and never waits for pointer or keyboard. Scripts should always use the non-interactive form.
- **Output flags.** With `--no-edit`, `--save PATH` writes PNG, `--copy` copies to clipboard, `--pin` pins, `--stdout` streams PNG bytes. With none of these it saves a default timestamped PNG. `--copy`/`--pin` require `--no-edit`; `--stdout` implies it. `--print-geometry` also prints `WxH+X+Y` (to stderr when `--stdout` is used). Inapplicable flag combinations are rejected with exit `2`, and `--` ends option parsing so flag-like file names work.
- **Multi-monitor aware.** Xinerama monitor rectangles keep overlay hints/help, the countdown, the editor toolbar and `pin FILE` centring on the pointer's / selection's monitor; the editor toolbar stays inside the monitor fully containing the selection (or the whole screen when the selection spans monitors). `full` captures the whole X root (all monitors); `--region` uses root coordinates. Window snapping trims invisible CSD shadow margins (a maximized window reported larger than its monitor snaps to the monitor), and a drag selection that overshoots a monitor edge by <5% snaps back to that monitor on release; genuinely cross-monitor selections are untouched.

## Headless / scripted recipes

```sh
# Clean PNG to stdout (status and errors go to stderr)
screengrab full --no-edit --stdout > shot.png
screengrab area --region 100,100,800,600 --no-edit --stdout > region.png
screengrab window --region 100,100,800,600 --no-edit --stdout > win-region.png

# Explicit path: overwrites the target and creates parent folders
screengrab area --region 0,0,800,600 --no-edit --no-notify --save /tmp/shot.png

# Timestamped default save (auto-unique); prints "Saved /path/..."
path=$(screengrab full --no-edit --no-notify | sed -n 's/^Saved //p')

# Copy a fixed rectangle to the clipboard (needs xclip)
screengrab area --region 0,0,800,600 --no-edit --copy --no-notify

# Record a region: MP4 with fixed duration, or animated GIF
screengrab record --region 200,150,640,480 --fps 30 --duration 10 --save clip.mp4 --no-notify
screengrab record --region 200,150,640,480 --gif --fps 10 --duration 5 --save demo.gif --no-notify

# Pin an existing image (blocks until the pin closes); bare pin uses latest save
screengrab pin shot.png
screengrab pin
screengrab history 5
screengrab version
```

Combine `--stdout` with `--save PATH` to get PNG bytes on stdout and `Saved PATH` on stderr. Status lines otherwise go to stdout as `Saved PATH` or `Copied to clipboard (W × H)`. `--delay N` adds a cancelable countdown before capture/recording; `--fps` accepts 1–60 (default 30). `record` without `--duration` records MP4 until `Ctrl+C`; `--gif` always requires `--duration` (converted in a second pass). Recording rounds odd region dimensions down to even and records no audio. `pin` accepts PNG/JPEG/GIF/WebP/BMP/QOI/PPM.

## Virtual display (no physical screen)

Use Xvfb when available; it needs no existing X session:

```sh
xvfb-run -a -s "-screen 0 1920x1080x24" \
  screengrab full --no-edit --no-notify --stdout > shot.png
```

If only Xephyr is installed, start it on any X display and point `DISPLAY` at it:

```sh
Xephyr :9 -screen 1280x800 -ac -br -noreset &
# wait until xdpyinfo -display :9 succeeds
DISPLAY=:9 screengrab full --no-edit --no-notify --stdout > shot.png
kill %1
```

Keep the server depth at 24-bit TrueColor (32bpp); 16-bit/30-bit layouts fail with a clean error. Isolate test runs with temporary `SCREENGRAB_DIR`, `SCREENGRAB_VIDEO_DIR` and `XDG_STATE_HOME`, and pass `--no-notify` so automation never sends desktop notifications. Start Xephyr on an existing `DISPLAY`; remove any stale `/tmp/.X<N>-lock` from your own dead test server before reusing `<N>`.

## Interactive use (GUI / hotkey workflow)

The desktop hotkey `Super+Shift+X` typically runs `screengrab area`.

- **Selection overlay:** drag an area; releasing the drag opens the editor immediately (no Enter needed); the dragged corner snaps to monitor/window edges and centers with cyan guides, and holding `Alt` bypasses snapping; click a window to capture it at once; `Enter` captures the hovered window; `Tab` toggles area/window mode; `F` captures the full screen immediately; `?`/`F1` shows help; `Esc` or right-click cancels.
- **Editor:** `V` Select, `A` Arrow, `L` Line, `R` Rect, `O` Ellipse, `P` Pencil, `M` Marker, `T` Text, `N` Number, `B` Censor, `U` Blur; `1`–`8` colours, `[`/`]` or wheel stroke/text size; `G` colour picker (click copies hex and sets active colour, `Esc` cancels); hold `Shift` to constrain shapes/lines or symmetrically resize the capture area; drawing/moving/resizing snaps to region midlines and other annotations' edges/centers (`Alt` bypasses); `Tab`/`Shift+Tab` cycle tools.
- **Editor output/undo:** `Enter`/`Ctrl+C`/`C` copy and close, `Ctrl+S`/`S` save and close, `Ctrl+P` pin and close, `Ctrl+O` open in external app (`$SCREENGRAB_OPEN_CMD` or `xdg-open`), `Ctrl+Z`/`Ctrl+Shift+Z`/`Ctrl+Y` undo/redo, `?`/`F1` shortcut card, `Esc` deselects an annotation else cancels. Select (`V`) moves/resizes annotations and the capture area; `Delete`/`Backspace` deletes a selected annotation.
- **Pins:** left-drag moves a pin; right/middle-click or `Esc` closes it; `C` copies image, `S` saves a copy, `P` copies source path, `+`/`-`/wheel zoom, `0` resets zoom.
- **History:** `screengrab history --pick [N]` opens a centered MacShot-style history viewer window (no screen capture backdrop; thumbnail rail + large preview + action bar). Select with arrows/wheel/click; `Enter`/`P` or Pin pins; `C` copies the image; `O` opens externally; `Y` copies the file path; `Delete` removes the history entry (file stays); `Esc`, right-click or the close button closes. It never grabs the keyboard/pointer, so desktop shortcuts stay available.

If you are driving an existing interactive session, prefer non-interactive commands for reproducible captures; use the overlay only when a human or synthetic pointer/keyboard interaction is intended. `--region X,Y,W,H` bypasses the overlay entirely.

## Paths, state and environment

| Variable / location | Meaning |
|---|---|
| `DISPLAY` | X11 display (required) |
| `SCREENGRAB_DIR` | PNG output folder; default `$XDG_PICTURES_DIR/Screenshots` or `~/Pictures/Screenshots` |
| `SCREENGRAB_VIDEO_DIR` | Recording folder; default `~/Videos/Screenshots` |
| `${XDG_STATE_HOME:-~/.local/state}/screengrab` | `history.tsv` (timestamp, dimensions, path), `last-capture` (latest saved path), `last-region` (last interactive selection) |
| `$XDG_RUNTIME_DIR` (fallback `/tmp`) | Temporary clipboard PNGs and GIF-intermediate MP4s, removed after use |

Default filenames are `Screenshot_YYYY-MM-DD_HH-MM-SS.png` and `Recording_YYYY-MM-DD_HH-MM-SS.mp4|gif`; collisions get `-2`, `-3`, … before the extension.

## Exit codes and gotchas

- `0` success (also cancelling the selection overlay or editor); `1` runtime failure (capture/encode/save/copy/ffmpeg error); `2` usage error or missing/unsupported `DISPLAY` (unknown option, inapplicable flags, malformed `--region`, GIF without `--duration`, no previous region, `pin` with no saved capture); `130` delay countdown cancelled.
- Explicit `--save PATH` overwrites the target; default timestamped saves auto-unique. `--stdout` writes only raw PNG bytes to stdout; keep stdout clean and parse status from stderr.
- `--region` is honored by `area`, `window`, and `record`; passing it with `full` or `last` is rejected with exit `2`. Use `area --region ...` for fixed-rectangle captures.
- `last` needs a prior **interactive** selection; an `area --region` capture does not update `last-region`. Pass the same explicit region in scripts instead.
- Notifications default on: native via `gdbus`/`notify-send`, with an in-app fallback card that holds the process ~1.7 s when no notification service exists; `--no-notify` skips them and `--stdout` suppresses them.
- Clipboard copy uses `xclip`; if missing the command exits `1` with `copy failed. Is xclip installed and DISPLAY set?`.
- `record --region` requires a non-empty region; empty/out-of-screen regions fail with a clean error. Do not combine `--stdout` with `record`.

## Verify, and when not to use

After capture, check the exit code and file: `file shot.png` shows `PNG image data, W x H`; `[ -s shot.png ]` catches empty output. For video use `ffprobe -v error -select_streams v:0 -show_entries stream=width,height,codec_name -of default=nw=1 clip.mp4` (H.264 MP4) and `file demo.gif`. Redirect stderr when using `--stdout` so error text never contaminates PNG data.

ScreenGrab does not do native Wayland/portal capture, OCR/translation, scrolling capture, QR/barcode detection, cloud uploads, video editing/audio, or configurable preferences. For those, use another tool; for X11/Xvfb captures this CLI is the intended path.
