# Design tokens

These are the target values. Map them into the existing Material 3 files in `lib/core/theme` (`app_colors`, `app_text_styles`, `app_spacing`, `app_theme`). If they differ from what is there, report the difference and get approval before replacing. Status colors belong in a `ThemeExtension`.

**Status**: The explicit color token overrides (canvas, surface, ink, muted, outline, primary, onPrimary, primaryContainer, onPrimaryContainer) and the `StatusTones` theme extension are owner-approved and fully implemented in `lib/core/theme/`.

## Color & Theme Foundation
- Seed color: `#1F5FD0` (`AppColors.seed`)
- Light and dark themes derived from one seed color using Material 3 `ColorScheme.fromSeed()` with explicit token overrides.
- English uses the platform font. Arabic uses the bundled `Tajawal` family (`assets/fonts/Tajawal-*.ttf`), applied app-wide when the active locale is Arabic.

| Role | Light | Dark |
|---|---|---|
| canvas (scaffold) | #F3F5F9 | #0E1424 |
| surface | #FFFFFF | #172035 |
| ink (onSurface) | #14213D | #E8ECF6 |
| muted (onSurfaceVariant) | #56627D | #A7B2CC |
| outline (dividers) | #DDE2EC | #2C3752 |
| primary | #1F5FD0 | #9DBBFF |
| onPrimary | #FFFFFF | #0A2454 |
| primaryContainer | #E6EEFC | #20345F |

| Status tone | Light text / fill | Dark text / fill | Use |
|---|---|---|---|
| info | #1F4FA8 / #E6EEFC | #B7CCFF / #20345F | appointment, neutral notice |
| success | #176B47 / #E2F3EA | #8FDDB5 / #143B2B | confirmed complete |
| warning | #855000 / #FFF0D4 | #FFD08A / #43300D | due today, voucher pending |
| danger | #A8241C / #FCE8E6 | #FFB4AB / #4E1D1A | return alert, destructive |
| neutral | #47536E / #E9ECF3 | #C3CCE0 / #27314A | informational status |

Text on a status fill must reach 4.5:1. Success green must never suggest official completion for a local action.

## Type
Arabic: bundled Tajawal; other languages: platform font. Set size and weight only; do not force line height or letter spacing (Flutter handles Arabic line heights automatically; forcing height/letterSpacing breaks Arabic letter joining).

| Style | Size / weight | Use |
|---|---|---|
| titleLarge | 22 / 700 | screen title |
| titleMedium | 17 / 700 | customer name, section title |
| bodyLarge | 16 / 400 | inputs, address |
| bodyMedium | 14 / 400 | supporting text |
| labelLarge | 15 / 600 | buttons |
| labelMedium | 12 / 600 | chips, tags |

## Spacing, shape, depth, motion
- Spacing (`AppSpacing`): `xs: 4`, `sm: 8`, `md12: 12`, `md: 16`, `lg: 24`, `xl: 32`. Screen padding 16, card padding 16, card gap 12, section gap 24.
- Radius: chips and tags 8; inputs and buttons 12; cards 16; sheet top 24.
- Elevation: 0 for list content. Shadow only for things that float (sheet, pinned action bar).
- Buttons: 52 dp high.
- Motion: 150 to 250 ms, only to show the result of a user action. Respect reduced motion.
- Icons: one Material outlined/rounded family; 20 dp inline, 24 dp actions.
