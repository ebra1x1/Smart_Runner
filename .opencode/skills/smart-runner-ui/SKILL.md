---
name: smart-runner-ui
description: Smart Runner's UI/UX design language for Flutter. Use for ANY task that creates, restyles or reviews a screen, widget, theme, bottom sheet, list, form, empty/error state or visual layout in Smart Runner, even if the request does not mention design.
---

# Smart Runner UI/UX

A calm, field-ready interface: cool light canvas, white surfaces, deep ink text, one confident blue action, and soft tinted chips for meaning. The user is a card distributor, often outdoors, one-handed and in a hurry. Every screen should answer "What should I do right now?".

This skill governs looks and interaction only. `AGENTS.md`, `docs/ARCHITECTURE.md` and `docs/business/` win on any conflict.

## Read
- `references/tokens.md` before touching color, type, spacing, shape or theme.
- `references/patterns.md` before building or changing a screen or component.

## Principles
1. **One primary action per screen.** Full width, pinned at the bottom, within thumb reach. Its label names the result and the object ("Restore card"), never "OK" or "Submit".
2. **Urgency by position first, color second.** Color always comes with an icon or text.
3. **Group by surface and space.** White on canvas with little or no shadow. Do not nest cards. Do not box every line.
4. **Identity is stable.** The ZIP5 tag looks and sits the same everywhere. It is the signature element; keep the rest quiet.
5. **Detail on demand.** Rows show what drives a decision; the details page holds the rest.
6. **Arabic is a first-class layout**, not a mirrored afterthought.

## Workflow
1. Inspect `lib/core/theme`, `lib/core/widgets` and the nearest existing screen. Extend what exists; never create a parallel theme.
2. Decide routine visual choices without asking. Token/theme changes, and unapproved data, status, action or navigation, still need approval.
3. Before coding, write a short plan: user's goal, hierarchy (top to bottom), primary action, states, components reused or new, and a rough wireframe.
4. If the plan needs data, a status, an action or navigation that is not approved, stop and ask.
5. Build with `Theme.of(context)` and tokens. No hex values, raw text styles or user-facing literals in widgets.
6. Test and inspect (checklist below).

A token or theme change affects every screen: propose it as its own task and get approval first.

## Business guardrails for UI
- Local actions must read as local. Never imply official delivery, return, transfer or closing.
- Keep the official, custody, local, attempt and closing/voucher statuses as separate indicators. Never merge them into one chip.
- Deadlines are alerts. Do not design automatic returns or status changes.
- Today section order is fixed by FR-061: appointments, route (or prompt to create one), return alerts, pending vouchers. Daily productivity is also shown.
- Route and Closing navigation placement is open (OQ-043). Do not finalize it.
- No maps, prices, payments or booking patterns unless an approved requirement asks.

## Required states and quality
Each screen handles loading, empty (says what to do next), error (says what happened and how to recover, keeps typed input), content and disabled. Destructive or bulk actions show a preview or confirmation with the count.

Check before reporting done:
- Arabic RTL and English LTR, light and dark
- 360 dp wide, text scale 2.0, keyboard open: nothing clipped or unreachable
- Touch targets at least 48 dp; icon-only buttons have a semantic label
- Long names and addresses wrap or truncate deliberately
- Long lists are built lazily
- Widget tests cover states, the primary action and RTL
- Screenshots use fake data only. If you could not view the rendered UI, say so.

## Report
State the screens changed, tokens or components added, which checks ran with results, and which did not.
