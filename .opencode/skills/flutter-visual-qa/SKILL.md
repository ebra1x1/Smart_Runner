---
name: flutter-visual-qa
description: Use after any UI change to verify the rendered screens.
---

# Flutter Visual QA

Use after any UI change to verify actual rendered output. Refer to `smart-runner-ui` for design rules.

## Requirements
- **Execution**: Run the app on an available emulator or device.
- **Screenshots**: Capture screenshots using fake data only.
- **Breakpoints**: Test at 360x800 and 1000x800 logical pixels (confirming the rail breakpoint `_wideBreakpoint = 720` in `app_shell.dart`).
- **Locales & Modes**: Verify Arabic RTL and English LTR, light and dark themes, text scale 2.0.
- **Scope**: Verify changed screens and their states (loading, empty, error, success, content, disabled) only.
- **Reporting**: Report what was verified and what was not verified (e.g. if emulator/device was unavailable).
