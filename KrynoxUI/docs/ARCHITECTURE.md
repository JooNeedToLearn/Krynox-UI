> Core API reference from the previous release; see [OBSIDIAN_V8_AUDIT.md](OBSIDIAN_V8_AUDIT.md) for current visual defaults and additions.

# KrynoxUI Architecture — 0.18.1-rc.1

## Source assembly

Source modular berada di `src/parts/`. Build mengurutkan nama unit secara leksikal lalu menggabungkannya ke satu bundle Luau. Unit berbagi lingkup leksikal; helper lokal yang didefinisikan pada unit awal dapat digunakan oleh unit berikutnya. `99_export.lua` harus menjadi unit terakhir dan mengembalikan objek `KrynoxUI`.

## Dependency map

| Unit | Ownership / responsibility | Depends on |
|---|---|---|
| `00_core.lua` | Window/Tab/Section metatables, control state, dependencies, input helpers, GUI parent resolver, dropdown/color picker popup | Roblox client services, primitive factories |
| `01_control_engine.lua` | Standard control creation, handle lifecycle, values, validation, callbacks | Core state and render factories |
| `02_navigation_search.lua` | Tab/section rendering, control search, responsive layout and optional two-column sections | Core, control engine |
| `03_window_runtime.lua` | Dialog, minimize/restore, input routing, lifecycle, destroy subscriptions, redesigned window creation | Core, navigation, animation helpers |
| `04_containers.lua` | Auxiliary controls, nested containers, visibility and tab queries | Core, control engine |
| `04_themes.lua` | Global/per-window palettes, semantic color tokens, recoloring | Core color-role registry |
| `04_z_profiles.lua` | Config serialization, import validation, profile manager, watermark | Core controls, theme tokens, adapters |
| `05_media_layouts.lua` | Media, layouts, locale, interface manager, capability registry | Core factories and theme system |
| `06_adapters.lua` | Optional filesystem and Potassium-named adapter | Runtime capability lookup |
| `06_advanced_widgets.lua` | Radio/segmented, TextArea, DataTable, config/theme panels, player list and utilities | Core, config/theme managers |
| `07_version.lua` | Version and initial theme selection | Theme registry |
| `08_keybind_list.lua` | Floating keybind overlay | Input state and theme tokens |
| `09_navigation.lua` | Tab groups, header actions, maximize, blur, window menu | Window runtime |
| `10_motion_notices.lua` | Shared tween helpers and notification queue | Window lifecycle and theme |
| `11_controls_storage.lua` | Memory adapter, theme registration, accent and text utilities | Config/theme managers |
| `12_command_palette.lua` | Command registry, fuzzy matching, history, command palette UI | Core factories, window input, notifications |
| `99_export.lua` | Public library return | All preceding units |

## Lifecycle ownership

A Window owns its ScreenGui, tabs, sections, controls, input action, connections, overlays, notifications, keybind lists, and command registry. Child handles must disconnect their listeners and destroy owned instances before removing their references from the parent collection. External ScreenGui destruction triggers window disposal.

## Input routing

`03_window_runtime.lua` routes keyboard events by active window, focused text box, capture state, modal state, search state, command palette state, and keybind registry. The command palette handles Escape, Up/Down, and Enter before text-box early return; ordinary characters remain with the focused search box. `Ctrl+K` remains search, while `Ctrl+Shift+P` opens commands.

## GUI parent resolution

`00_core.lua` tests each candidate by assigning a temporary ScreenGui. Explicit `Parent` is the only candidate when supplied. `Auto` orders gethui, CoreGui, then PlayerGui. Failed candidates are recorded. A successful ScreenGui is retained for the actual window instead of repeating the assignment. `GetRuntimeCapabilities()` reports candidate availability and the active window's selected parent.

## Compatibility boundary

Executor-specific globals are accessed only through capability lookup and protected calls. Potassium adapter methods use the documented executor-facing filesystem/clipboard function names already supported by the source. No claim is made that an unconnected Potassium client or a specific executor build was tested in this release.
