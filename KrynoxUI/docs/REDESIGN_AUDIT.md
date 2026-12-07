> Historical baseline documentation. For the 0.19.0-rc.1 release see [OBSIDIAN_V8_AUDIT.md](OBSIDIAN_V8_AUDIT.md).

# Audit — KrynoxUI 0.18.1-rc.1

## Root cause and changes
The supplied library does not declare Window:OnDestroy, although the earlier Blade Ball caller invokes it before constructing tabs. This is a plausible initialization abort; no console exception was provided, and other caller errors are not ruled out.

- Rebuilt header and theme; fixed search wrapping with fixed-size non-wrapping buttons.
- Replaced plain tab highlighting with selected fill, accent outline and marker; added page intros, section/card styling and compact toggle rows.
- Added opt-in responsive section columns and an empty-workspace diagnostic.
- Implemented disconnectable one-shot destroy subscriptions and alias OnUnloaded.
- Corrected multi-select dropdown closure ordering: Select all captures the local matches table rather than a global.
- Original gameplay scripts were not edited. No remote repository was updated.

## Verification
- Original named public method declarations retained: 108 / 108.
- Original direct public assignments retained: 67 / 67.
- Lua 5.4 syntax compile after mechanical translation of 23 simple Luau compound assignments: PASS for library, example and smoke-test script. This is a limited compatibility syntax check, not native Luau compilation or Roblox property validation.
- Native Luau compiler, analyzer, and Lune unavailable; additional parser installation unsuccessful.
- Roblox rendering, input, resizing, theme, dropdown and cleanup tests: NOT RUN. The smoke test is provided for runtime verification, not represented as executed.
- Release candidate chosen to avoid claiming a production-tested release.

## SHA-256
`a717b7bdbb3285bba8f9347a8e42e879041a555e2035281013d468f074933b89`
