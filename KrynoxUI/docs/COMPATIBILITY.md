> Core API reference from the previous release; see [OBSIDIAN_V8_AUDIT.md](OBSIDIAN_V8_AUDIT.md) for current visual defaults and additions.

# Executor and client compatibility

KrynoxUI creates a ScreenGui and uses Roblox client services including Players, UserInputService, GuiService, ContextActionService, TweenService, RunService, and HttpService. Executor-specific globals are detected by protected lookup and invoked through `pcall` where capability probing is required.

## GUI parent selection

```lua
local window = KrynoxUI:CreateWindow({
    Id = "Krynox.Main",
    Parent = nil,
    ParentMode = "Auto",
})
local report = KrynoxUI:GetRuntimeCapabilities()
```

`Parent` always takes priority when supplied. Otherwise:

| ParentMode | Candidate order | Notes |
|---|---|---|
| `Auto` | gethui → CoreGui → PlayerGui | Each candidate must accept a temporary ScreenGui parent assignment. |
| `PlayerGui` | PlayerGui | Client fallback; requires LocalPlayer and PlayerGui. |
| `ProtectedGui` | gethui → CoreGui | Uses protected GUI first, then CoreGui. |
| `GetHui` | gethui | Explicitly requests the gethui candidate only. |
| `CoreGui` | CoreGui | Access can be denied by the runtime. |

If no candidate can accept the ScreenGui, construction fails with the collected capability errors. Use an explicit valid `Parent` or `ParentMode = "PlayerGui"` when the runtime restricts protected parenting. The resolver does not claim that a function exists merely because an executor name is recognized; it checks the callable and the actual assignment.

`window.runtimeReport` includes the requested mode, detected environment label, capability checks, failed checks, selected parent name/reference, and fallback flag. `GetRuntimeCapabilities().GUIParenting` returns available candidates and the latest live window's selection. This is diagnostic data, not proof of compatibility with every executor.

## Re-execution and lifecycle

Use a stable `Id` for a window that should be replaced when the same script runs again. KrynoxUI checks its local live-window list, the selected parent, and a shared executor environment registry when that registry can be accessed. Windows without IDs remain independent. Destroying the ScreenGui externally triggers cleanup. `Destroy()` releases window-owned controls, keybind lists, notifications, command registry, input action, and signal connections.

## Potassium and optional APIs

Potassium documents `gethui(): Instance` as a hidden GUI container and provides `get_hidden_gui` as an alias. The optional filesystem adapter uses the documented runtime functions already consumed by the source: `readfile`, `writefile`, `listfiles`, `makefolder`, `isfile`, `isfolder`, `delfile`, `getcustomasset`, and clipboard writer aliases `setclipboard` / `toclipboard`. Missing capabilities return an error instead of being assumed. `CreatePotassiumAdapter()` does not introduce a second persistence manager; it wraps the existing ConfigManager adapter contract.

Official references: [gethui](https://docs.potassium.pro/api-reference/Instance%20Library/gethui), [readfile](https://docs.potassium.pro/api-reference/FileSystem%20Library/readfile), [writefile](https://docs.potassium.pro/api-reference/FileSystem%20Library/writefile), [setclipboard](https://docs.potassium.pro/api-reference/Miscellaneous%20Library/setclipboard). This source was prepared to be used with Potassium-facing executor APIs. A live Potassium client was not available during this release pass, so runtime execution, persistence, clipboard behavior, and protected parenting are **NOT TESTED** here. Do not interpret the adapter name as a successful runtime test.

## Persistence contract

Adapters expose `Write(name, json)` and `Read(name)`. Optional operations are `List`, `Exists`, `Delete`, and atomic `Rename`. Memory adapter operations are available without executor filesystem functions. ConfigManager also exposes JSON `Export`, schema-checked `Import`, `Duplicate`, and `GetAutoload`.

## Media and renderer constraints

Image, Video, and Viewport controls create native Roblox GUI instances. Actual asset permission, decoding, video playback, GPU rendering, clipping, ZIndex ordering, text metrics, and touch behavior must be checked on a real client. The Lune model validates source-level behavior and object/property contracts; it does not render pixels.
