This is a Blood package (`package.blood` + `.blood` files).
Run `blood guide` for syntax/laws, `blood guide std` for typed stdlib signatures, and `blood guide list` for all topics.
Run `blood check`, `blood lint`, and `blood test` after edits (they auto-sync disk).
Agent-facing CLI usage skill: `skills/screengrab/SKILL.md`.

## Explicit state machines

ScreenGrab is a set of interacting state machines: overlay interaction/decision,
editor canvas/modal/help/undo-burst, pin lifecycle, countdown, recorder signal
relay and toast visibility.

- Model mutually exclusive modes/flows as `@derive(Copy, Eq)` enums, not
  parallel booleans or loosely coupled fields (e.g. `dragging` + `closing`,
  `has_draft` + `text_active` + `edit_drag`).
- Put state-specific data in enum variants; match exhaustively so adding a state
  forces every transition/renderer to be updated.
- Keep transitions in small helpers or at event boundaries. A boolean is fine
  for an independent predicate or config option, not for encoding a mode.
- Add transition/regression tests when adding or changing a state machine.
