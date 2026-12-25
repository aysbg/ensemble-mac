# PROGRESS

## Preflight (2026-12-25)
- Xcode 27.3 (27C47), Swift 6.4.4, macOS 27.3 arm64. PASS.
- Disk: 417 GiB free. PASS.
- Web search: available. PASS.
- Launch app: `open -a TextEdit` works. PASS.
- Screen capture: `screencapture` fails with "could not create image from display" (no Screen Recording permission). WORKAROUND: in-app self-snapshot via NSView cacheDisplay / ImageRenderer, triggered by launch argument. This captures the real running app without TCC screen recording.
- UI scripting: `osascript` System Events keystroke/accessibility denied (1002 / -1719). WORKAROUND: in-app automation harness (launch arguments + menu actions + unit tests), plus XCUITest if it works. Core interaction must be testable in-process.
- No human available for TCC dialogs. Prefer an idea with no required permissions.

## Phase 1
- In progress: idea generation and uniqueness searches.
