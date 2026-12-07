> Core API reference from the previous release; see [OBSIDIAN_V8_AUDIT.md](OBSIDIAN_V8_AUDIT.md) for current visual defaults and additions.

# Testing KrynoxUI 0.19.0-rc.5

## Automated runner

The full runner requires the official Luau CLI and Lune:

```bash
python build/build.py
python tests/static_audit.py
python tests/run.py
```

`tests/run.py` rebuilds the distribution, invokes `luau-compile` on all Lua/Luau sources, checks bundle/model equality and known globals, then runs `Artifact.luau` and `Regression.luau` with Lune. The regression suite includes the 0.17 baseline cases and new 0.18 scenarios for command registry/search/history, searchable dropdown options, segmented control state, DataTable sorting/filtering/pagination/selection, GUI parent resolver, semantic theme editing, and config profile duplicate/import/export.

## Current result for this artifact

The build, lexical structural audit, artifact integrity checks, and Lua 5.4 compatibility compile/model tests pass. Run `python tests/compat_mock.py` on Linux with liblua5.4 to reproduce the integrated logic fixture. The environment used for this release did not contain `luau-compile`, `luau-analyze`, or `lune`; therefore compiler and Lune test results are **NOT TESTED**. The new test cases are committed in the package but must be run in an environment with those tools. Potassium live-client and Roblox renderer/device tests were also **NOT TESTED**. See `TEST_RESULTS.txt`.

The redesign smoke test at `tests/Smoke_Test.client.lua` is a separate manual runtime test; it was not executed in this packaging pass. Run it in an owned experience with the current library installed. Check desktop/mobile column reflow, header actions, visual contrast and one-shot destroy callbacks.

## Coverage boundary

The client model simulates Roblox datatypes, instance reflection, signals, timers, and selected services. It does not render pixels or measure a real device. A passing Lune case proves the modeled behavior only. It does not prove CoreGui/gethui access, executor compatibility, actual video playback, GPU output, mobile safe-area behavior, or visual parity with reference libraries.

## Manual target-runtime checks

1. Create a window using `ParentMode = "Auto"`; inspect `GetRuntimeCapabilities().GUIParenting` and confirm the selected parent.
2. Force `ParentMode = "PlayerGui"`; verify the fallback remains usable.
3. Create two windows with different IDs, then re-execute one stable ID and confirm only its prior window is replaced.
4. Register, fuzzy-search, navigate, execute, disable, and unregister commands. Confirm Ctrl+K and Ctrl+Shift+P remain distinct.
5. Test searchable dropdowns with small and large option sets, fuzzy query, disabled values, multi-select, and dynamic option updates.
6. Test segmented control with long labels, disabled options, narrow viewport, and dynamic replacement.
7. Test DataTable sorting, search, page changes, selection, loading, and large data sets. Measure memory/performance separately; virtualization is not included.
8. Export/import a custom theme and profile; verify invalid schema and overwrite refusal.
9. Destroy windows externally and through `Destroy()`; verify input, overlays, command callbacks, notifications, and connections are released.
10. Repeat on desktop and mobile clients. Renderer and device QA remain outstanding until performed.

## RC.5 launcher runtime checklist
- Minimize, click/tap to restore, drag without restoring; repeat with a mouse and touchscreen.
- Move to a screen edge, shrink and expand the viewport, and verify position recovery.
- Check gamepad/keyboard, focus loss, multi-touch, and destroy during a drag.
- Confirm the official PNG displays on both header and launcher on a supported runtime; test an explicit image URI and the offline fallback.
- Confirm `RestoreDraggable=false` and an alternate `RestoreButtonSize` work.
