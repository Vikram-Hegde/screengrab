# ScreenGrab design direction

ScreenGrab has two surfaces that share one idea: precise edits on honest material.

Design Read: a screenshot annotation tool and its demo desktop for Linux power users, in a
graphite darkroom plus warm print studio language, dial ENERGY 2 / RHYTHM 2 / MOTION 1.

- **ENERGY 2:** confident editorial serif and solid cut-paper color, restrained by quiet chrome.
- **RHYTHM 2:** varied hierarchy (floating toolbar, help sheet, article, dark palette card,
  light checklist) with a consistent spacing scale.
- **MOTION 1:** hover and pressed states only; no loops, parallax or entrance animation.

## 1. App chrome: darkroom

The overlay, toolbar and editor are a dark graphite darkroom around the captured pixels.

- **Why dark:** chrome floats over arbitrary screenshot content (light or dark). A neutral
  graphite surface stays legible over both and keeps attention on the capture, not the tool.
- **Palette:** ink `#16171c`, panel top `#22242c`, panel bottom `#16171d`, white text, muted
  text at 62% white or higher, accent blue `#2563eb`, selection blue `#3b82f6`, capture red
  `#ff453a`, danger red `#b3261e`, success green `#30d158`.
- **Accent budget:** solid `#2563eb` only on the active tool tile, the active size preset and
  the Copy button. No halos or glow rings around controls. Selection chrome uses outline blue.
  Capture red appears on recording accents and error states; green only on the success badge. The
  app icon is purely two-tone ink and warm paper, with no red.
- **Elevation:** the toolbar is the only floating surface and carries one shadow. Help cards
  and badges use solid ink plus a single hairline border.
- **Radii:** panel 18, tool tiles and action buttons 10, wells 12, size presets 9, keycaps 5,
  colour swatches round. No full-pill control rows.
- **Typography:** system sans, sentence case for headings, no letter-spaced uppercase labels,
  no em dashes in UI copy. Text meets WCAG AA on its surface.
- **Icons:** Phosphor Icons (regular weight, MIT) picked for relevance and consistent fill
  weight, rendered at 18 to 24 px: Cursor, ArrowUpRight, LineSegment, Rectangle, Circle,
  PencilSimple, Highlighter, TextT, NumberCircleOne, Checkerboard, ArrowUUpLeft,
  ArrowUUpRight, Copy, DownloadSimple, PushPin, Check, X. No icon is decorative.
- **Demo scene icons:** the same Phosphor set in the in-universe Field Notes desktop, using
  BookOpen for the masthead, Quotes on the pull quote, Palette on the palette card and
  CheckSquare on the checklist. The app icon is an ink-and-paper S-fold: one continuous
  warm-paper stroke folding two stacked capture frames into an S on a deep ink tile, with open
  corners reading as crop hooks.

## 2. Demo scene: warm print studio

The README demo desktop is a light editorial workspace so the dark toolbar, selection frame
and annotations read clearly against it.

- **Palette:** neutral paper `#f6f0e6` and sheet `#fbf7f0`, ink `#1f2a24`, muted ink `#4a554e`;
  terracotta `#c65d3b` is the single text and emphasis accent; sage `#5c7f67` and ochre `#d5a13b`
  are secondary print inks used only as flat wallpaper shapes and small icon tints.
- **Typography:** Bitstream Charter for editorial headlines and pull quote, Fira Sans for UI
  and body, Fira Mono only for small meta labels. Chosen for a print field-guide character,
  not a default SaaS look.
- **Composition:** a field guide article ("Make every screenshot say one thing."), a real
  working palette card with hex values, and a pre-send checklist card that holds a clearly
  marked example address for the redaction demo. No invented metrics, no fictional people,
  no fake terminal, no dead navigation, no dot grid or gradient orbs. The reading window is
  the single focal point; whitespace inside the article is reserved for the annotation demo,
  and the colophon closes the page.
- **Wallpaper:** flat cut-paper arcs and circles in the scene palette, sized to frame the
  windows without reading as a background pattern.
- **Annotations in the demo:** blue ellipse around the pull quote, red arrow and markers on
  the checklist, black text note, censor block over the example address. Each demonstrates a
  real ScreenGrab tool rather than decorating the backdrop.

## Asset provenance

- `packaging/screengrab.svg`: ScreenGrab ink-and-paper app icon, one continuous warm-paper
  `#f4f1ea` stroke folding two stacked capture frames into an S on an ink `#111318` tile.
- `src/icon_data.blood`: generated from `assets/phosphor/*.svg` by
  `scripts/gen_phosphor_icons.py`.
- `docs/demo-scene.html`: authored in this repository, rendered at 1440x900 with headless
  Chrome and captured under Xephyr.
