# Krynox UI 0.19.0-rc.5 — Obsidian / Floating Launcher

A reusable Roblox client UI library. The approved V8 prototype has been translated into the existing library renderer, not substituted for the API. No game-specific functionality is included.

## Quick start
Import `dist/KrynoxUI.rbxmx` as a ModuleScript named KrynoxUI in ReplicatedStorage in a test experience. Use a LocalScript:

```lua
local UI = require(game:GetService("ReplicatedStorage"):WaitForChild("KrynoxUI"))
local Window = UI:Window({Title="KRYNOX UI", Subtitle="Interface library", Theme="Obsidian", ParentMode="PlayerGui"})
local Main = Window:AddTab({Name="Main", Icon="home"})
local Left = Main:AddSection({Title="General", Icon="sliders", Column=1, Collapsible=true})
Left:AddToggle({Title="Enabled", Default=false})
Left:AddButton({Title="Apply", Primary=true, Callback=function() Window:SetStatus("Applied") end})
```

`templates/KrynoxUI_Template.lua` and `examples/Obsidian.lua` return functions taking the library. They are not automatically executed. For a standalone local gallery run `dist/KrynoxUI_Demo.lua`. For a self-contained editable starting point use `dist/KrynoxUI_Starter.lua`. The library itself never auto-mounts. The template factory accepts an optional configuration table.

## Design
- 800 × 490 default, 150 px sidebar, rounded 16 px window, neutral black/graphite and Racing Red (#E02222).
- `Theme="Obsidian"` or `Theme="Krynox"` selects the new palette; other named themes remain.
- Two columns by default, responsive single column when narrow; explicitly pass `Columns=1` for the previous default. `ColumnRatio=0.5` defaults to equal width.
- Footer is enabled by default; `Footer=false` or `Footer=""` hides it. `Window:SetStatus(text)` updates feedback without blocking controls. Existing Notify queue/actions remain unchanged.
- `QuickTools=false` hides the sidebar search/command shortcuts. Search still uses the original global search view, not V8's inline filter.
- `Section:AddButton({Title=..., Primary=true})` adds the solid accent style. `Tab:AddSection({Icon="sliders"})` accepts named image icons; known tab icons use reference asset IDs and unsupported names retain glyph fallback where available. The `KrynoxUI.Icons` glyph API remains unchanged.
- Compact core widgets are redesigned; advanced widgets retain their existing implementations and inherit theme/base component styling.

## Repository
Upload the `KrynoxUI/` directory to the existing repository root. `dist/KrynoxUI.lua`, `src/KrynoxUI.lua`, and the ModuleScript source are generated from `src/parts/` with `python build/build.py`. The existing raw URL remains unchanged after commit.

See `docs/RC5_AUDIT.md` for current findings, gaps and testing limitations. Historical V8 integration details remain in `docs/OBSIDIAN_V8_AUDIT.md`.

### New in rc.2
`Section:AddStepper({Title="Quantity", Min=0, Max=10, Step=1, Default=1})`; `Tab:SetColumns(2, 0.5)`; `Section:SetColumn(2)`; `Tab:SetDescription("Description")`; `dropdown:SetDisabledOptions({"Unavailable"})`; `Window:Notify({Mode="Status", Content="Saved", Duration=3})`; `Window:GetStatus()`. For text entry that commits when focus leaves, set `CommitOnBlur=true`.

### Branding and floating launcher (rc.5)
`Title` is the application name; the default library brand is `Krynox UI`. The library attempts to load the official PNG from `KrynoxUI.Brand.LogoURL` by default where the runtime provides the required custom-image capabilities. Set `UseBrandLogo=false` to opt out, or provide `Logo="rbxassetid://..."` for an approved image asset. If the PNG cannot load, native marks remain visible. `Window:SetLogo(uri)` updates both header and launcher; `Window:SetLogo(nil)` restores fallback marks. `Window:GetLogo()` returns the selected URI, not a rendering guarantee.

The minimized window now uses a 54 px square floating launcher. Tap/click to restore, drag with mouse/touch to move. The last dragged position is retained per window (not across sessions), including temporary viewport shrinking. `RestoreDraggable=false` disables movement; `RestoreButtonSize=54` accepts 40–80 px (rounded). No extra global input listeners or polling loops are added. Keyboard/gamepad restore remains available.

For new projects use the existing library as a ModuleScript and the reusable `templates/KrynoxUI_Template.lua` factory. The standalone starter is for local preview only; do not embed copies of the distribution in every project if using a shared library. Consumers pinned to older builds must update their dependency; embedded copies must be replaced separately.
