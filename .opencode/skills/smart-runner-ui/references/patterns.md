# Component and screen patterns

Reuse an existing widget first. Put a shared one in `core/widgets` only when two features need it; features must not import each other. Build a component only when the task needs it.

## Components & Layout Rules
- **Zip5Tag:** small neutral tag, tabular figures, always left-to-right inside RTL (wrap in `Directionality(textDirection: TextDirection.ltr, child: ...)` or use bidi isolation).
- **StatusChip:** tone + icon + short label. One chip per status dimension. Show at most two in a row item; the rest go to details.
- **CardRow:** name and Zip5Tag; bank and card type; one address line; status chips. Whole row tappable.
- **MetaLine:** 16 dp muted icon + text for address, time, phone.
- **FilterChips:** one horizontally scrolling row, tinted when selected, with a check or filled icon so color is not the only cue.
- **SearchField:** white, 12 radius, with filter button beside it.
- **ChoiceTiles:** equal tiles for 2 or 3 exclusive options (IN / OUT / RESTORE); selected is primary fill. Wrap or stack at large text.
- **QuickActions:** tonal icon+label buttons (Call, Directions, WhatsApp), only for actions that are actually implemented.
- **SummaryBlock:** white block of label/value rows, label at start, value at end; stack them when text is large.
- **BottomActionBar:** primary button above safe area and keyboard.
- **DetailSheet:** drag handle, title, facts, actions. For quick looks and short choices, not long forms.

## Directionality, Accessibility & Semantics
- **RTL / LTR support:** Use direction-aware geometry (`AlignmentDirectional`, `EdgeInsetsDirectional`, `Row`, `Column`). Avoid hardcoded left/right alignments or padding.
- **Localized Semantics & Tooltips:** Use `Semantics(label: ...)` for custom interactive controls, provide tooltips on `IconButton`s, and ensure all user-facing text comes from ARB localization files.
- **Color Pairs:** Use contrasting ColorScheme color pairs (e.g. `onErrorContainer` on `errorContainer`) for badges and containers. Status is never conveyed by color alone.

## Screens
**Today:** header with date, then sections in FR-061 order. Each section has a title, a count and its rows. An empty section collapses to one quiet line, except route, which offers "Create route". Return alerts use danger tone on the chip or icon, not a fully red card.

**Cards list:** search, filter chips, lazy list of CardRow.

**Card details:** identity block (name, Zip5Tag, chips), quick actions, then sections: Company data, Custody, Local data. The separation must be visible.

**Forms:** one column, labels always visible, grouped by meaning, inline errors under the field, numeric/phone keyboards, primary action pinned.

**Confirmation of bulk or destructive work:** count, list, a plain sentence saying the change is local only, then a button naming the action and count.

## Avoid
Copying any reference mock-up's layout or brand, a dashboard of equal tiles, gradients, decorative illustrations on work screens, color-only meaning, `left`/`right` paddings or alignments (use directional variants).
