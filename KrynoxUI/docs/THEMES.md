> Core API reference from the previous release; see [OBSIDIAN_V8_AUDIT.md](OBSIDIAN_V8_AUDIT.md) for current visual defaults and additions.

# Themes and motion — 0.18.1-rc.1

The Krynox preset now uses a black and crimson identity. The Classic preset retains the previous violet palette. The custom violet palette below is an example, not the new default. The theme palette now exposes semantic color tokens while preserving the original six-token API.

## Color tokens

| Token | Purpose |
|---|---|
| `Background` | Main window background |
| `Surface` | Base surface |
| `SurfaceSecondary` | Secondary surface / rail |
| `SurfaceElevated` | Elevated input surface |
| `Rail` | Navigation rail and grouped controls |
| `Field` | Input and field surface |
| `Border` | Component outlines |
| `Divider` | Section separators |
| `Text` | Primary text |
| `TextSecondary` | Secondary text |
| `Muted` | Muted text and inactive detail |
| `Accent` | Primary accent |
| `AccentHover` | Hover accent |
| `AccentPressed` | Pressed accent |
| `Selected` | Selected surface |
| `Focus` | Focus indicator |
| `Disabled` | Disabled state |
| `Success`, `Warning`, `Error`, `Info` | Semantic status colors |

All token values are `Color3`. The original tokens `Background`, `Rail`, `Field`, `Text`, `Muted`, and `Accent` remain valid. Custom themes may provide only those six; missing semantic values use the palette defaults. Explicit semantic token values override those fallbacks.

```lua
KrynoxUI:RegisterTheme("KrynoxCustom", {
    Background = Color3.fromRGB(20, 20, 24),
    Rail = Color3.fromRGB(29, 29, 35),
    Field = Color3.fromRGB(42, 41, 49),
    Text = Color3.fromRGB(241, 243, 249),
    Muted = Color3.fromRGB(157, 164, 183),
    Accent = Color3.fromRGB(174, 148, 255),
    Border = Color3.fromRGB(61, 59, 72),
    Selected = Color3.fromRGB(58, 49, 82),
})
Window:SetTheme("KrynoxCustom")
Window:SetAccent(Color3.fromRGB(158, 137, 226))
local tokens = Window:GetTheme().Tokens
```

## Scope

- `KrynoxUI:SetTheme(theme)` changes the global default and updates windows that follow the global scope.
- `Window:SetTheme(theme)` applies a per-window palette.
- `Window:UseGlobalTheme()` reconnects a window to the global palette.
- `Window:GetTheme()` returns `{Name, Scope, Tokens}`.
- `KrynoxUI:GetThemeTokens()` returns a copy of the global tokens.

## Theme Manager / Editor

```lua
local editor = Window:CreateThemeManager(SettingsSection, {Scope = "Window"})
editor:SetToken("Accent", Color3.fromRGB(174, 148, 255))
local json = editor:Export()
local ok, message = editor:Import(json)
editor:Reset()
```

The UI provides preset selection, live color pickers for Accent, Background, Field, Text, and Muted, plus a JSON text editor for full semantic-token import/export. JSON schema is `1`; each token is a six-digit hexadecimal RGB string. Unknown token names, malformed colors, and unsupported schemas are rejected. `Scope = "Global"` edits the global palette. A window-scoped editor can switch to Global from its preset dropdown.

This editor does not yet expose typography, spacing, shape, shadow, or per-component motion tokens; those remain outside the current implementation and are not advertised as complete.

## Motion

`KrynoxUI:SetAnimations(false)` finishes active transitions and pauses motion helpers. `KrynoxUI:SetAnimations(true, speed)` restores animation with a speed multiplier. Notification duration remains independent. `Window:SetBlur(size)` is optional and affects the client scene behind the window.
