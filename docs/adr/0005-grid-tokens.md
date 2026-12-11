# 5. One set of Grid tokens

## Context

The redesign ("Grid": flat surfaces, thin rules, one accent) has to look right
in light and dark on every screen. Colours chosen widget by widget drift apart.

## Decision

`AppColors` is a `ThemeExtension` with the same token names in both modes,
named for their job: `canvas`, `lane`, `card`, `line`, `ink`, `muted`,
`signal`, `overdue`. Widgets read tokens and never ask whether the mode is
dark.

- `signal` (lime) only ever fills the main action on a screen, with ink text.
  As text or as a thin line it would be unreadable on white.
- Priority is a code, a word and a border, so it doesn't depend on seeing
  colour.
- The Material theme is built from the same tokens, so dialogs, menus and
  fields match without local styling.

Golden tests hold the card, the priority tag and the column header in both
modes.

## Cost

- Material's own roles (`primary`, `surfaceContainer`) exist next to the
  tokens, and a contributor has to know to use the tokens.
- The single accent is a strict rule. A screen with two equal actions has to
  choose one.
