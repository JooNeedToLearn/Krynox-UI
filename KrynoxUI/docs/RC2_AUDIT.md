# KrynoxUI 0.19.0-rc.2 — release audit

## Scope
Baseline: KrynoxUI 0.19.0-rc.1 GitHub package. Visual reference: the approved Obsidian V8 template. Reference archive: `01_Roblox_Script_UI.zip`, especially Obsidian/Library.lua and its dropdown, groupbox and window APIs. No gameplay content is added. The library remains an unmounted module until Window() is called.

## Findings and changes
- Disabled sliders and range sliders now guard pointer and keyboard input; disabling or hiding a core control releases the current drag. Programmatic SetValue remains intentionally permitted.
- Search skips explicitly hidden controls and hidden container records; changes to auxiliary/media visibility refresh results. Search reveal traverses ancestor sections and attempts to expand groupboxes and select nested tabbox pages. Nested reveal is not exhaustively runtime-tested.
- Responsive two-column layout uses the width of the narrower column instead of a fixed overall-width threshold. Tab:SetColumns(1 or 2, ratio) and Section:SetColumn(1 or 2) allow moving existing top-level sections without recreating controls; Tab:SetDescription updates its subtitle.
- Workspace clipping, fixed pagination and selection toolbar dimensions, compact dropdown result viewport, and a padding-free resize grip reduce overlap risks. Core UI styling continues to use neutral graphite, racing red, rounded corners and the compact 800x490 default. Existing advanced widgets are not individually pixel-audited.
- AddStepper implements numeric text entry and increment/decrement, including non-divisible Max endpoints. CommitOnBlur is opt-in for Input/NumberInput and default for Stepper; demo text inputs use it so Apply works without Enter.
- Dropdown handles support SetDisabledOptions and GetDisabledOptions at runtime, filtering current selections and emitting a change when necessary. This fills a specific gap found in the Obsidian reference (dynamic disabled values). The existing SetOptions API is retained.
- Notify({Mode="Status"}) writes non-action notifications into the footer; Duration=0 persists, positive durations expire. A generation guard prevents stale notifications from clearing newer status. Window:GetStatus reads the footer. Without a footer or with actions, the existing toast path is retained. Destroy cancels the pending status timer.
- Starter factory supports per-window configuration overrides. Build produces separate executable local demo and starter bundles; the canonical library has no prebuilt tabs or automatic mounting.

## Remaining gaps
No claim of complete parity with Obsidian: reference includes dropdown value images, configurable groupbox maximum height and richer live dialog editing; those are not added in this release. Existing DataTable, PlayerList, overlays, theme/profile managers, advanced widgets and external asset availability need full client testing. No actual Roblox pixel/layout measurement, native Luau compilation, Lune resource-count regression or Potassium runtime executed here. Lua compatibility translation is limited to the bundle's simple compound assignments; the logic fixture does not emulate Roblox property reflection, true viewport layout, timers or OS input. No zero-bug guarantee. Test at 800x490, narrow viewport, long labels, open dropdowns, popouts, multiple windows and repeated unload/reopen before publishing a stable release.

## Reproduce
- `python build/build.py`
- `python tests/static_audit.py`
- `python tests/compat_mock.py` (Linux liblua5.4; logic and compatibility only)
- `python tests/run.py` (requires native luau-compile, luau-analyze and lune; not executed in this release)
- In an owned Roblox test environment, execute `dist/KrynoxUI_Demo.lua` as a client script or import the ModuleScript and run `tests/Obsidian.client.lua`. Verify scrolling, touch, keyboard, icon availability and resizing visually.
