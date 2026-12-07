# KrynoxUI 0.18.1-rc.1

Framework UI Luau untuk Roblox client dan executor. Redesign Black & Crimson berbasis 0.18.0-rc.1, dengan arsitektur modular dan tema Classic untuk palet lama.

## Mulai menggunakan

`dist/KrynoxUI.lua` adalah bundle satu file. Muat source melalui loader yang memang tersedia pada runtime Anda, atau gunakan ModuleScript dari `dist/KrynoxUI.rbxmx` bila workflow Anda memakai model Roblox. Tidak ada persyaratan untuk mengembangkan library melalui Roblox Studio.

```lua
-- Contoh bila runtime menyediakan loadstring dan readfile.
local KrynoxUI = loadstring(readfile("KrynoxUI.lua"))()

local Window = KrynoxUI:CreateWindow({
    Id = "Krynox.Main",
    Title = "Krynox Hub",
    Theme = "Krynox",
    ParentMode = "Auto",
    Searchable = true,
})

local Tab = Window:CreateTab({Name = "Main", Icon = "home"})
local Section = Tab:CreateSection("Controls")
local Enabled = Section:AddToggle({Title = "Enabled", Default = true})

Window:RegisterCommand({
    Id = "toggle-enabled",
    Name = "Toggle Enabled",
    Description = "Change the main toggle state",
    Category = "Controls",
    Icon = "toggle-right",
    Shortcut = "Ctrl+Alt+T",
    Callback = function()
        Enabled:SetValue(not Enabled:GetValue())
    end,
})

-- Ctrl+Shift+P opens the dedicated command palette.
```

> Loader example di atas mengasumsikan `loadstring` dan `readfile` tersedia. Jika runtime tidak menyediakan keduanya, gunakan cara pemuatan yang didukung runtime tersebut. Jangan menganggap semua executor memiliki fungsi global yang sama.

## GitHub distribution

Extract the ZIP and upload the `KrynoxUI` directory into the repository root. The canonical raw path after committing to `main` is:

`https://raw.githubusercontent.com/JooNeedToLearn/Krynox-UI/refs/heads/main/KrynoxUI/dist/KrynoxUI.lua`

For an owned Roblox experience, import `dist/KrynoxUI.rbxmx` as a ModuleScript and require it from a LocalScript. Review the library before loading remote code; pin a commit for reproducible builds.

## Redesign

- `Theme = "Krynox"`: black/crimson; `"Classic"`: previous violet preset.
- `AddTab({Name = "Home", Columns = 2, ColumnRatio = 0.56})` and `AddSection({Title = "Status", Column = 2})` provide responsive two-column layout.
- `Window:OnDestroy(callback)` (alias `OnUnloaded`) registers a disconnectable, one-shot cleanup listener.
- `examples/Dashboard.lua` showcases the new interface; `tests/Smoke_Test.client.lua` is the additional runtime smoke test. Neither is automatically executed by the library.
- See `docs/REDESIGN_AUDIT.md` for changes and validation limits.

## GUI parenting

```lua
local Window = KrynoxUI:CreateWindow({
    Id = "Krynox.Main",
    ParentMode = "Auto", -- gethui → CoreGui → PlayerGui, berdasarkan kemampuan yang berhasil
})

local capabilities = KrynoxUI:GetRuntimeCapabilities()
print(capabilities.GUIParenting.SelectedParentName)
print(capabilities.GUIParenting.FallbackUsed)
```

`Parent` eksplisit selalu mengalahkan `ParentMode`. Mode yang tersedia: `Auto`, `PlayerGui`, `ProtectedGui`, `GetHui`, dan `CoreGui`. Parent berhak istimewa tetap bergantung pada runtime; resolver menguji assignment ScreenGui dan melanjutkan ke fallback ketika assignment gagal.

Gunakan `Id` stabil untuk mengganti UI lama saat script dieksekusi ulang. Tanpa ID, beberapa window dapat hidup berdampingan.

## Isi paket

| Lokasi | Kegunaan |
|---|---|
| `src/parts/` | Unit Luau modular; seluruh unit digabung dalam satu lingkup leksikal. |
| `dist/` | Bundle Luau dan model ModuleScript dengan source identik. |
| `templates/` | Starter aplikasi minimal. |
| `examples/` | Basic, Advanced, Components, Layouts, Dependencies, Configuration, KeybindList, Notifications, CommandPalette, ThemeEditor, DataTable, Dashboard. |
| `docs/` | API, komponen, tema, kompatibilitas, arsitektur, audit, dan pengujian. |
| `tests/` | Regression, manager, control, model klien, dan artifact checks. |

## Build dan pengujian

Build distribusi:

```bash
python build/build.py
python tests/static_audit.py
```

`static_audit.py` memeriksa keseimbangan blok secara leksikal, sinkronisasi bundle/model, versi, dan wiring API. Pemeriksaan ini bukan parser Luau. Runner penuh memerlukan `luau-compile`, `luau-analyze`, dan `lune` pada PATH:

```bash
python tests/run.py
```

Jangan menafsirkan static checks sebagai pengujian executor. Status compiler, Lune, renderer, dan Potassium dicatat secara terpisah pada `docs/TEST_RESULTS.txt`.
