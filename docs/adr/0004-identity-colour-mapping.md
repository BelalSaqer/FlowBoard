# 4. Map stored colours when drawing, don't migrate them

## Context

Members and boards store a colour in Firestore. It is copied into every task,
comment and notification that mentions a person. The first design used bright
colours; Grid uses ten muted ones.

## Decision

The stored values never change. `displayColor()` in
`lib/theme/identity_colors.dart` turns a stored colour into a Grid swatch at
the moment it is drawn. Known values have a fixed swatch, anything else goes to
the nearest hue, and near-greys go to stone. Colour pickers show the swatches
and write the old values.

## Why

- A migration would rewrite copies inside documents that clients can't reach:
  the rules let you edit only your own boards.
- While a new version rolls out, old and new clients share boards. Both keep
  seeing valid colours.
- Changing the palette again means editing one table.

## Cost

- The value in the database isn't the colour on screen. Anyone reading
  documents by hand has to know that.
- `lib/domain/stored_colors.dart` keeps colours that no longer appear anywhere.
