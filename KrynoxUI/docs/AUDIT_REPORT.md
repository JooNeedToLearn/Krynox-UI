> Historical baseline documentation. For the 0.19.0-rc.1 release see [OBSIDIAN_V8_AUDIT.md](OBSIDIAN_V8_AUDIT.md).

> Historical baseline report for 0.18.0-rc.1. For the current redesign see [REDESIGN_AUDIT.md](REDESIGN_AUDIT.md) and [TEST_RESULTS.txt](TEST_RESULTS.txt).

# KrynoxUI 0.18.0-rc.1 — Audit and implementation report

## Baseline

Input baseline: `KrynoxUI_0.17.0-rc.1(2).zip`. Reference archive: `01_Roblox_Script_UI.zip`, including original source trees for Obsidian, WindUI, NextUI, Fluent-Renewed, Linoria, Rayfield, Starlight, and other libraries. Existing baseline audit and inventory were reviewed, then the source units were re-opened for the 0.18 changes.

## Main findings and changes

| Area | 0.17.0 finding | 0.18.0 implementation | Status |
|---|---|---|---|
| GUI parenting | Defaulted directly to PlayerGui; no protected parent fallback or runtime report. | Explicit parent priority, `ParentMode`, gethui/CoreGui/PlayerGui candidate ordering, protected ScreenGui assignment, failure report, shared stable-ID registry when available. | Implemented; executor runtime NOT TESTED |
| Command Palette | `OpenCommandPalette` and `CloseCommandPalette` were aliases to control search. | Dedicated registry, register/unregister/get/execute, fuzzy search, categories, descriptions, icons, shortcuts, disabled state, recent history, keyboard selection. | Implemented in source; runtime NOT TESTED |
| Searchable Dropdown | `AddSearchableDropdown` was an alias; search visibility depended only on option count. | Explicit search flags, threshold, fuzzy matching, labels, disabled options, max visible items, multi-select actions. | Implemented in source |
| Segmented Control | Alias to RadioGroup. | Separate component with active indicator, descriptors, icons, disabled options, scrolling and state methods. | Implemented in source |
| DataTable | Static row renderer without sorting, filtering, pagination or selection. | Sorting, search, pagination, selection, loading, dynamic rows, formatter callback. | Partial; no virtual scrolling / cell diff |
| ConfigPanel | Only Save, Load and List actions. | Save/Load/Delete/Rename/Duplicate/Autoload/Default/JSON Import/Export and overwrite toggle. ConfigManager gains Duplicate/Import/Export/GetAutoload. | Partial; confirmations and adapter-specific recovery not implemented |
| Theme system | Six primary color tokens. Theme Manager only selected preset/reset. | Expanded semantic color tokens and live editor for five primary color values plus JSON round-trip. | Partial; typography/spacing/shape tokens not implemented |
| Runtime capabilities | Filesystem/clipboard flags only. | GUI candidate availability, selected parent, fallback, failure list, environment label. Capability status registry added. | Implemented as diagnostic, not runtime proof |
| Lifecycle | Search, dialog and minimize were not aware of a dedicated command overlay. | Command palette closes on search, dialog, hide, minimize and destroy; registry cleanup added. | Implemented in source |

## Module dependency map

See `ARCHITECTURE.md` for the full module map. The primary sequence is Core → Control Engine → Navigation/Search → Window Runtime → Containers/Themes/Profiles → Adapters/Advanced Widgets → Keybind List/Navigation/Notices/Storage → Command Palette → Export.

## Deliberate limitations

- DataTable is paginated and redraws the visible page; it is not virtualized and does not diff a single cell instance.
- Theme tokens cover semantic colors only. Typography, spacing, shape, elevation, and shadows are not implemented as theme tokens.
- The code viewer still does not include a tokenizing Lua/Luau syntax highlighter.
- Context menu nesting, gamepad navigation, and full mobile safe-area management are not implemented.
- Watermark providers remain limited compared with the requested dynamic status panel.
- Config import checks schema and appearance shape before writing, while control-specific validation still occurs during `Window:ImportConfig` when a profile is loaded.
- gethui/CoreGui access is runtime-dependent. Capability detection and protected assignment do not prove compatibility with every executor build.

## Verification status

Final bundle: 7,462 lines, SHA-256 `dbd509c26dd537bbb97cdcf8680ae833b37c6257c3a77e6da923f16ceef8e7e6`.

The distribution build and XML integrity checks were run for this artifact. The environment did not provide `luau-compile`, `luau-analyze`, `lune`, or a connected Potassium client during this pass. Therefore the newly added Luau test cases are present but **NOT TESTED** here. No executor-runtime pass is claimed. See `TEST_RESULTS.txt`.
