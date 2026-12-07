> Core API reference from the previous release; see [OBSIDIAN_V8_AUDIT.md](OBSIDIAN_V8_AUDIT.md) for current visual defaults and additions.

# KrynoxUI Public API 0.18.1-rc.1

Referensi inti KrynoxUI. Contoh yang dapat dijalankan tersedia di direktori examples. COMPONENTS.md membahas state kontrol dan callback, THEMES.md mencakup styling, dan COMPATIBILITY.md merinci persistensi dan kesalahan adapter.

## Library

| Method | Description |
|---|---|
| `KrynoxUI:Window(config)` | Create a window. |
| `KrynoxUI:CreateWindow(config)` | Alias for `Window`. |
| `KrynoxUI:Notify(config)` / `AddNotification` | Show a notification. |
| `KrynoxUI:SetTheme(nameOrTokens)` | Change the global theme. |
| `KrynoxUI:GetThemes()` | Return theme preset names. |
| `KrynoxUI:GetThemeTokens()` | Return a copy of the current global semantic color tokens. |
| `KrynoxUI:GetVersion()` | Return `0.18.1-rc.1`. |
| `KrynoxUI:GetCapabilities()` | Return implemented capability groups. |
| `KrynoxUI:GetRuntimeCapabilities()` | Inspect optional filesystem, clipboard, and GUI-parent capabilities. |
| `KrynoxUI:RegisterIcon(name, glyph)` | Register a one-glyph or text icon alias. |
| `KrynoxUI:GetIcon(name)` / `GetIcons()` | Read registered icon mappings. |
| `KrynoxUI:RegisterLocale(name, dictionary)` | Register translation strings. |
| `KrynoxUI:SetLocale(name)` | Set the active locale for built-in translated strings. |
| `KrynoxUI:Translate(key, fallback)` | Resolve a translation key. |
| `KrynoxUI:CreateConfigManager(window, adapter)` | Create adapter-backed control configuration persistence. |
| `KrynoxUI.CreateFilesystemAdapter(root)` | Create optional UNC/Potassium-style filesystem adapter. |
| `KrynoxUI.CreateUNCFilesystemAdapter(root)` | Alias for filesystem adapter. |
| `KrynoxUI.CreatePotassiumAdapter(root)` | Create the optional filesystem/clipboard adapter used by the existing ConfigManager. |

## Window

Constructor fields include `Id`, `Theme`, `Logo`, `HeaderActions`, `Blur`, `ConflictPolicy`, `OnTabSelected`, `Title`, `Subtitle`, `Parent`, `ParentMode`, `Size`, `Searchable`, `Draggable`, `Resizable`, `Footer`, and `MinimizeKey`. `Parent` has priority over `ParentMode`.

Methods:

- `AddTab({Name, Icon})`, `AddTabSection({Name, Icon})`
- `GetControl(flag)`, `GetFlags()`, `GetControls(includeNested)`, `FindControls(query)`, `GetTabs()`
- `SetTitle(text)`, `SetSubtitle(text)`, `SetSize(Vector2 | UDim2)`, `SetPosition(Vector2 | UDim2)` (clamped to viewport), `GetPosition()`, `Center()`, `SetTheme(theme)` (per-window), `UseGlobalTheme()`, `GetTheme()`
- `SetVisible(boolean)`, `IsVisible()`, `Show()`, `Hide()`, `Close()`, `Toggle()`
- `SetMinimizeKey(keyCode)`, `SetTheme(theme)`, `SetTransparency(0..1)`, `GetTransparency()`, `ToggleUI()`
- `OpenSearch(initial)`, `CloseSearch()`, `ToggleSearch()`
- `RegisterCommand(config)`, `UnregisterCommand(idOrHandle)`, `GetCommands()`, `GetRecentCommands()`, `ExecuteCommand(id)`
- `OpenCommandPalette(initialQuery?)`, `CloseCommandPalette()`, `MoveCommandSelection(delta)`, `ExecuteSelectedCommand()`
- `Dialog(config)`, `ExportConfig()`, `ImportConfig(jsonOrTable)`, `CreateWatermark(config)`, `CreateKeybindList(config)`, `CreateBackground(config)`
- `CreateInterfaceManager(adapter)`, `CreateThemeManager(section, config?)`, `CreateConfigPanel(section, manager, config?)`, `BuildSettingsTab(config)`
- `Minimize()`, `Restore()`, `Destroy()`

## Navigation, gestures and window actions

| Call | Behavior |
|---|---|
| `w:AddTabSection(name)` followed by `group:CreateTab({Name=...})` | Create a navigation header and child pages. Group Destroy disposes its pages. |
| `w:CreateTab({Name, Icon, Badge, Description, Visible, OnSelected})` | Create an independent page. The callback receives the selected tab. |
| `tab:Select()`, `SetTitle(s)`, `SetBadge(v)`, `SetVisible(b)`, `Destroy()` | Manage a page. Hiding the active page selects the next available page. |
| `w:FilterTabs(query)` | Filter sidebar entries and return a match count. Empty text resets the filter. |
| `w:AddHeaderAction({Title="Help",Callback=fn})` | Register an action in the header menu. The returned handle removes it with Destroy. |
| `w:Focus()`, `Maximize()`, `Unmaximize()` | Bring forward, fill the viewport, or recover the previous size and position. |
| `w:SetBlur(size)` | Enable a scene blur of 0–56. False or zero removes it. |
| `w:Notify(cfg)`, `w:SetNotificationPosition(corner)` | Use the window-owned FIFO. See COMPONENTS.md for duration, types, buttons and dismissal. |
| `ui:SetAnimations(enabled, speed?)` | Change library-wide animation state and positive speed multiplier. |
| `w:SetAccent(color)`, `ui:RegisterTheme(name, tokens)` | Set the local accent or register a named theme. |

```lua
local group = w:AddTabSection("Proyek")
local tab = group:CreateTab({Name="Status", Icon="home", Description="Rekap harian", Badge="2"})
local s = tab:CreateSection("Ringkasan")
s:CreateButton({Name="Pusatkan", Callback=function() w:Center() end})
tab:SetBadge("3")
```

## Section lifecycle

`Tab:AddSection({Title, Collapsible, Collapsed, Disabled})` supports an initial disabled state. A disabled Section disables its heading and all descendants, including controls added after the Section was created. Child controls retain their own disabled state when the parent Section is re-enabled.

- `Section:SetEnabled(boolean)` enables/disables the Section and recomputes descendant state.
- `Section:SetDisabled(boolean)` is the inverse convenience method.
- `Section:IsEnabled()` returns false if this Section or any ancestor container is disabled.
- Disabling a Section closes descendant dropdowns, key capture, tooltips, context menus, and releases focused text input where applicable.

## Standard value controls

Existing API retained: `AddButton`, `AddToggle`, `AddInput`, `AddSlider`, `AddDropdown`, `AddKeybind`, `AddColorPicker`, `AddParagraph`.

Additional utility aliases: `AddSearchableDropdown`, `AddToggleSwitch`, `AddCopyButton`, and `AddCopy`.

Additional aliases: `AddSwitch`, `AddCheckbox`, `AddTextBox`, `AddTextbox`, `AddNumberInput`, `AddRangeSlider`, `AddMultiDropdown`, `AddMultiSelect`, `AddSelect`, `AddKeyPicker`, `AddColorpicker`, `AddRadioGroup`, and `AddRadio`. `AddSegmentedControl` is a dedicated component, not a RadioGroup alias.

Value controls expose `GetValue()`, `SetValue(value)`, and `OnChanged(callback)` when the component has a value. Destroyed controls reject new writes/subscriptions; `GetValue()` returns nil after destruction. The returned listener connection exposes `Disconnect()` and `Connected`.

All regular control handles support `SetTitle`, `SetContent` where relevant, `SetVisible`, `SetEnabled`, `SetDependency`, `SetDependencies`, and `Destroy`. Controls accept `Disabled = true` for an initially disabled state. Parent container disabled state propagates to existing and subsequently created descendants without clearing a child's own disabled state.

### Keybind List overlay

`Window:CreateKeybindList(config)` creates a floating, window-owned overlay that lists the window's configured Keybind controls. It is independent of the main panel's visibility, so it remains available when the main window is minimized. Destroying the owning window also destroys every Keybind List it owns.

| Option | Type | Default | Description |
|---|---|---|---|
| `Title` | string | `KRYNOX // KEYBINDS` | Overlay heading. |
| `Key` | `Enum.KeyCode` or string | `K` | Keyboard key that shows/hides the overlay; `false` disables the shortcut. Omitting `Key` uses `K`. |
| `Position` | string or `UDim2` | `TopLeft` | `TopLeft`, `TopRight`, `BottomLeft`, `BottomRight`, or a custom position. |
| `Margin` | number | `14` | Pixel offset from the selected screen corner. |
| `Width` | number | `252` | Overlay width, clamped to 180–420 pixels. |
| `MaxVisible` | number | `8` | Maximum rows shown before the list becomes scrollable. |
| `OnlyActive` | boolean | `false` | Shows only bindings currently active. |
| `Visible` | boolean | `true` | Initial visibility. |
| `Draggable` | boolean | `true` | Allows the overlay to be moved by dragging its header. |

The list displays each binding's title, key and `Press`, `Toggle`, `Hold` or `Always` mode. An accent indicator marks active bindings. Press mode uses a short 0.22-second activity pulse; Toggle remains active until toggled off; Hold remains active while the key is held; Always is active by definition. The overlay refreshes when bindings are added, rebound, renamed, removed, or change activation state. The list's toggle key is reserved for showing/hiding the overlay and does not also activate a matching Keybind control. `Ctrl+K` remains available for the window search shortcut.

The returned handle exposes:

- `SetKey(key)` / `GetKey()`
- `SetVisible(bool)` / `IsVisible()` / `Toggle()`
- `SetOnlyActive(bool)` / `GetOnlyActive()`
- `SetPosition(cornerOrUDim2)` / `GetPosition()`
- `SetMargin(number)`, `SetDraggable(bool)`, `SetTitle(string)`
- `SetWidth(number)`, `SetMaxVisible(number)`, `Refresh()`, `Destroy()`

```lua
local KeybindList = Window:CreateKeybindList({
    Key = Enum.KeyCode.K,
    Position = "TopLeft",
    OnlyActive = false,
    Visible = true,
    Draggable = true,
})

KeybindList:SetOnlyActive(true)
KeybindList:SetPosition("BottomRight")
KeybindList:SetKey(Enum.KeyCode.J)
KeybindList:Toggle()
```

Keybind controls accept keyboard KeyCode values, MouseButton1–3 UserInputType values, and their names. The overlay shortcut takes a keyboard key. To disable the overlay shortcut at creation, pass `Key = false`; `Key = nil` or an omitted `Key` uses the default `K`.

### Theme presets

`KrynoxUI:GetThemes()` returns the available preset names: `Krynox`, `Dark`, `Light`, `Midnight`, `Aqua` and `Classic`. `Krynox` is the branded black/crimson palette; `Classic` retains the earlier violet colors. A caller can also pass a custom palette containing `Background`, `Rail`, `Field`, `Text`, `Muted` and `Accent` Color3 tokens.

### ColorPicker alpha and rainbow

`AddColorPicker` keeps the existing `Color3` value contract. Optional `Transparency` is a separate 0..1 alpha/transparency value, where 0 is opaque and 1 is fully transparent. Optional `Rainbow = true` enables hue cycling. Rainbow updates are rate-limited through one shared Heartbeat scheduler across all ColorPicker instances.

```lua
local color = Section:AddColorPicker({
    Title = "Accent", Default = Color3.fromRGB(180, 140, 255),
    Transparency = 0.15, Rainbow = false, RainbowSpeed = 0.18, RainbowRate = 20,
    TransparencyCallback = function(alpha) print(alpha) end,
})
color:SetTransparency(0.25)
color:GetTransparency() -- 0.25
color:OnTransparencyChanged(function(alpha) print(alpha) end)
color:SetRainbow(true)
color:IsRainbow() -- true
```

`GetAlpha` / `SetAlpha` are aliases for `GetTransparency` / `SetTransparency`. `Window:ExportConfig()` stores alpha in an optional `transparencies` object; `ImportConfig()` restores it while remaining backward-compatible with schema-1 configs that do not contain this field. Rainbow animation pauses while the owning window is hidden and is disconnected when the control/window is destroyed.

### NumberInput

```lua
local amount = Section:AddNumberInput({
    Title = "Amount", Min = 1, Max = 500, Step = 1,
    Default = 10, Flag = "Amount",
})
```

### RangeSlider

```lua
local range = Section:AddRangeSlider({
    Title = "Distance", Min = 0, Max = 100, Step = 1,
    Default = {15, 75}, Flag = "Distance",
})
```

Returns `{low, high}`; low is normalized to be no greater than high.

### Dropdown and MultiSelect

```lua
local mode = Section:AddDropdown({Title = "Mode", Options = {"A", "B", "C"}, Default = "A"})
local selected = Section:AddMultiSelect({Title = "Options", Options = {"X", "Y", "Z"}, Default = {"X"}})
```

`Multi = true` is also supported on `AddDropdown`. Dropdown handles support `SetOptions(values)` / `SetValues(values)`. MultiSelect supports Shift-click range selection and pointer drag selection across visible options.

### Dependencies

```lua
advanced:SetDependency(masterToggle, true)
advanced:SetDependencies({
    {Control = masterToggle, Value = true},
    {Control = mode, Value = "Advanced"},
}, "All")
```

`SetDependencies` accepts an array of `{Control = handle, Value = expected}` or `{Parent = handle, Expected = expected}` records. Mode is `All` (default) or `Any`.

## Additional controls

| Method | Important fields / methods |
|---|---|
| `KrynoxUI:AddBounce(guiObject, scaleFactor?)` / `Window:AddBounce(guiObject, scaleFactor?)` | Attach an optional mouse/touch press bounce to a GuiObject; returns a handle with `Destroy()`. Standard `AddButton` also accepts `Bounce = true` and optional `BounceScale`. |
| `AddCopyButton` | `Text` or `Value`, `Title`, optional `Callback`; uses an injected clipboard adapter or Potassium `setclipboard` / `toclipboard`. Returns a normal Button handle. |
| `AddRadioGroup` | `Title`, `Options`, `Default`, `Layout = "Horizontal"`, `Callback`, `Flag`; `GetValue`, `SetValue`, `OnChanged`, `SetVisible`, `SetEnabled`, `SetDependencies`. |
| `AddTextArea` | `Title`, `Default`, `Placeholder`, `Height`, `Editable`, `Wrap`, `Callback`, `Flag`; `GetValue`, `SetValue`, `OnChanged`, `SetVisible`, `SetEnabled`, `SetDependencies`. Alias `AddMultilineInput`. |
| `AddImage` | `Title`, `Image`, `Height`, `ScaleType`, `ImageTransparency`; handle `SetImage`, `SetHeight`. |
| `AddVideo` | `Title`, `Video` or `Asset`, `Height`, `Looped`, `Volume`, `AutoPlay`; handle `Play`, `Pause`, `Stop`, `SetVideo`. |
| `AddViewport` | `Title`, `Model`, `Height`, `FieldOfView`, lighting tokens; handle `SetModel`, `SetCamera`, `SetFieldOfView`. |
| `AddCode` | `Title`, `Code`, `Editable`, `Wrap`, `Height`, `TextSize`, `ShowLineNumbers`, `Callback`; handle `GetCode`, `SetCode`, `SetEditable`. Alias `AddCodeBlock`. |
| `AddTooltip` | `Title`, `Text` or `Content`; hover and activation reveal help text. |
| `AddInfoIcon` / `AddInfo` | Compact information icon with hover/tap popup; `Text`, `Content`, `Icon`, `Width`, `Hover`; handle `Open`, `Close`, `Toggle`, `SetText`. |
| `AddContextMenu` | `Title`, `Options = {{Title, Callback, Disabled}}`; handle `Open`, `Close`, `SetOptions`. |
| `AddTable` | `Title`, `Columns`, `Rows`; handle `SetRows`, `GetRows`. Alias `AddDataTable`. |
| `AddStat` | `Title`, `Value`, `Delta`, `Color`, `DeltaColor`; handle `SetValue`, `SetDelta`. |
| `AddCard` | `Title`, `Content`/`Description`, `BackgroundColor`, `TitleColor`, `TextColor`; handle `SetContent`, `SetColor`. |
| `AddPlayerList` | `Title`, `Height`, `IncludeLocalPlayer`, `Callback`; handle `GetSelected`, `Refresh`. |
| `AddTag` / `AddBadge` | `Title`, `Content`, `Color`, `BackgroundColor`, `Height`; handle `SetText`. |
| `AddProgressBar` | `Title`, `Min`, `Max`, `Default`, `ShowPercent`, `Color`; handle `GetValue`, `SetValue`, `OnChanged`. |
| `AddLabel`, `AddDivider`, `AddSeparator`, `AddSpacer` | Auxiliary visual/layout controls. |

## Layout containers

- `AddGroupbox(config)` / `AddPanel(config)` / `AddDependencyBox(config)` return a nested control container.
- `AddTabbox({Title, Tabs})` / `AddTabBox` / `AddSubtabs` return a tabbed control container. Use `handle:AddTab(name, icon)` to create pages. Each page supports Section control methods.
- `AddHStack({Gap, ItemSize})`, `AddVStack({Gap})`, and `AddGrid({Columns, Gap, CellHeight, CellSize})` return layout containers. These containers expose common control factories and `AddSection(title)` for a nested Section.
- Groupbox, layout and tabbox nested controls are registered for search and control enumeration. Groupbox handles forward all public Section `Add*` methods and support nested `AddSection(name)`.

## Managers

### ConfigManager

```lua
local manager = KrynoxUI:CreateConfigManager(Window, adapter)
manager:Save("default")
local ok, report = manager:Load("default")
manager:List()   -- optional adapter method
manager:Delete("default") -- optional adapter method
```

Adapter contract: `Write(name, json)` and `Read(name) -> json`; `List()` and `Delete(name)` are optional. Configuration JSON schema is version 1. Use CreateMemoryAdapter or omit the adapter for session storage. SaveDefault, LoadDefault, Rename, SetAutoload and Autoload are documented in COMPATIBILITY.md. The optional appearance block preserves per-window palette and transparency.

### Filesystem adapter

```lua
local adapter = KrynoxUI.CreateFilesystemAdapter("KrynoxUI/Configs")
local manager = KrynoxUI:CreateConfigManager(Window, adapter)
```

### Potassium adapter

```lua
local adapter = KrynoxUI.CreatePotassiumAdapter("KrynoxUI/Configs")
local manager = KrynoxUI:CreateConfigManager(Window, adapter)

local saved, saveError = manager:Save("default")
local listed, namesOrError = manager:List()
local exists = manager:Exists("default")
local deleted, deleteError = manager:Delete("default")
```

`CreatePotassiumAdapter(root)` extends the filesystem adapter with optional `Copy(text)` and `GetCapabilities()` helpers. `adapter:Ensure()` prepares the configured folder and returns an error through `pcall` if the runtime cannot create it. `Window:CreatePotassiumConfigManager(root)` is the convenience form; it returns `manager, adapter` on success or `nil, error` if folder preparation fails.

The adapter uses documented Potassium functions only: `readfile`, `writefile`, `listfiles`, `makefolder`, `isfolder`, `isfile`, `delfile`, `getcustomasset`, `setclipboard` and `toclipboard`, when available. GUI parenting separately detects documented `gethui()` / `get_hidden_gui()`. Optional capabilities are detected independently. `List()` returns sorted configuration names without folder prefixes or `.json` suffixes.

### InterfaceManager

`Window:CreateInterfaceManager(adapter)` returns `Save(name)` and `Load(name)` methods for window size, visibility and locale. Global theme changes update only windows following global scope; `Window:SetTheme()` locks an independent window palette, while `Window:UseGlobalTheme()` opts back into the global palette.

### Localization

`AddThemeSelector({Scope = "Window"})` applies themes only to the owning window; the default scope remains global. `RegisterLocale(name, dictionary)`, `SetLocale(name)`, and `Translate(key, fallback)` provide a small dictionary-based localization service. User-authored control titles are not automatically translated unless the caller uses `Translate` when constructing/updating them.

## Starter template

`templates/KrynoxUI_Template.lua` is the editable starter project based on the original `Window -> Tab -> Section -> AddControl` API pattern. It returns a function accepting the library. The returned application contains Window, Controls and Destroy. See the examples directory for nested layouts, dependencies and configuration.

## Limitations

- Global theme changes update windows following the global scope. `Window:SetTheme` assigns an independent palette; global changes leave those windows untouched. `Window:UseGlobalTheme()` returns a window to the global palette. Controls created later inherit the active window palette.
- The theme system tracks roles and uses color matching for legacy properties. Explicit SetStyle overrides remain in effect across theme changes.
- `AddCode` is a multiline code viewer/editor, not a full syntax-highlighting IDE.
- `AddVideo` depends on Roblox-hosted video asset availability and permissions.
- Keybind supports `Mode = "Press" | "Toggle" | "Hold" | "Always"`, plus `OnPressed`, `OnReleased`, and optional `ActivationCallback`. Press is the backward-compatible default. `GetMode`, `SetMode`, `SetOnPressed`, `SetOnReleased`, `SetActivationCallback`, and `IsActive` are available. The legacy `Callback` remains the key-value-change callback.
- Groupbox accepts `Collapsible = true` and `Collapsed = true`; its handle exposes `SetCollapsed`, `IsCollapsed`, `PopOut`, `Dock`, and `IsPoppedOut`. Pop-out windows use native Roblox GUI and are cleaned up with their owner window.
- `Window:SetTheme(theme)` applies a theme to one window; `KrynoxUI:SetTheme(theme)` changes the global default and updates windows following the global theme. New controls inherit their owning window theme.
- Clipboard support is optional. Potassium documents `setclipboard(text)` and the `toclipboard` alias. `KrynoxUI:SetClipboardAdapter(fn)` can inject another implementation; failure is returned rather than silently claimed as success.
- `AddViewport` clones a Model/BasePart; the object must be Archivable and cloneable.
- Localization is opt-in and does not automatically translate every built-in label.
- The optional Blur setting applies a scene-wide client BlurEffect while the owner window is visible.


### Section and Groupbox visibility ownership

Detached Groupbox panels are owned by their source Section and Tab. They are automatically hidden when the owning tab is inactive, the owning Section or Groupbox is collapsed/disabled, the Groupbox row is hidden, the window is minimized/hidden, or Search/Dialog takes over the workspace. Reopening is limited to the active and enabled owner context.


### Nested Tabbox page state

A Tabbox page is represented by a nested Section. Its `SetEnabled`, `SetDisabled`, and `IsEnabled` methods update the associated Tabbox navigation button. `Tabbox:Select(name)` returns `false` for disabled pages, including programmatic selection attempts. Parent Section disable/enable operations preserve each page's own disabled state.

## Runtime GUI parent resolver — 0.18.0

```lua
local capabilities = KrynoxUI:GetRuntimeCapabilities()
local window = KrynoxUI:CreateWindow({
    Id = "Krynox.Main",
    Parent = nil,             -- explicit Instance overrides ParentMode
    ParentMode = "Auto",     -- Auto | PlayerGui | ProtectedGui | GetHui | CoreGui
})
```

`Auto` tests `gethui` (or Potassium's documented `get_hidden_gui` alias), `CoreGui`, then `PlayerGui`. A candidate is accepted only after a protected ScreenGui parent assignment succeeds. The selected ScreenGui is reused for the actual window. `window.runtimeReport` contains `ParentMode`, `DetectedEnvironment`, `Available`, `FailedChecks`, `SelectedParentName`, `SelectedParent`, and `FallbackUsed`. `GetRuntimeCapabilities().GUIParenting` reports available candidates and the latest live window's selected parent.

Use a stable `Id` when a script may be executed repeatedly. The library destroys a previous same-ID window in the selected parent and also checks the shared executor environment registry when available. Multiple windows without IDs remain supported.

## Command Palette

The command palette is independent of `OpenSearch`. It has its own registry, fuzzy search, recent history, keyboard selection, and callback execution. `Ctrl+Shift+P` opens it; `Ctrl+K` continues to open the tab/control search.

```lua
local command = Window:RegisterCommand({
    Id = "toggle-watermark",
    Name = "Toggle Watermark",
    Description = "Show or hide the watermark",
    Category = "Interface",
    Icon = "monitor",
    Shortcut = "Ctrl+Alt+W", -- display metadata; not auto-bound
    Callback = function(commandInfo)
        watermark:SetVisible(not watermark:IsVisible())
    end,
})

Window:OpenCommandPalette("watermark")
Window:ExecuteCommand("toggle-watermark")
Window:UnregisterCommand(command) -- or command:Destroy()
local commands = Window:GetCommands()
local recent = Window:GetRecentCommands()
```

| Method | Description |
|---|---|
| `RegisterCommand(config)` | Registers a command; requires `Name` and `Callback`. Returns a handle. |
| `UnregisterCommand(idOrHandle)` | Removes a command and its recent-history entries. |
| `GetCommands()` | Returns command metadata and callbacks in registration order. |
| `GetRecentCommands()` | Returns recent command IDs. |
| `ExecuteCommand(id)` | Executes an enabled command under `pcall`; returns `success, result`. |
| `OpenCommandPalette(initialQuery?)` | Opens the dedicated overlay and optionally seeds the query. |
| `CloseCommandPalette()` | Closes the overlay and restores prior focus when possible. |
| `MoveCommandSelection(delta)` | Moves selection with wraparound. |
| `ExecuteSelectedCommand()` | Executes the currently selected enabled command. |

Command configuration fields: `Id` (optional stable string), `Name` (required), `Description`, `Category`, `Icon`, `Shortcut`, `Disabled`, and `Callback` (required). A command handle exposes `SetEnabled`, `IsEnabled`, `SetDescription`, and `Destroy`.

## Searchable Dropdown options

`AddDropdown` now accepts `Searchable`, `SearchAlwaysVisible`, `SearchThreshold`, `FuzzySearch`, `MaxVisibleItems`, `OptionLabels`, and `DisabledOptions`. Search is visible when `Searchable` is true and either `SearchAlwaysVisible` is true or the option count reaches `SearchThreshold` (default 8). `MaxVisibleItems` is clamped to 1–20. Multi-select popups provide Select all and Clear actions. Disabled options are skipped by UI selection and rejected by `SetValue`.

```lua
local mode = Section:AddSearchableDropdown({
    Title = "Mode",
    Options = {"Safe", "Fast", "Experimental"},
    Default = "Safe",
    SearchAlwaysVisible = true,
    FuzzySearch = true,
    SearchThreshold = 4,
    MaxVisibleItems = 8,
    OptionLabels = {Experimental = "Experimental (unstable)"},
    DisabledOptions = {"Experimental"},
})
```

`AddSearchableDropdown` is a semantic wrapper that enables searchable mode. `AddDropdown` remains backward-compatible.

## Segmented Control

`AddSegmentedControl` is no longer an alias to RadioGroup. It has a dedicated horizontal track, animated active indicator, icon/label options, disabled options, horizontal scrolling, dynamic option replacement, and a value/listener API.

```lua
local mode = Section:AddSegmentedControl({
    Title = "Execution mode",
    Default = "safe",
    Options = {
        {Value = "safe", Label = "Safe", Icon = "shield"},
        {Value = "fast", Label = "Fast", Icon = "zap"},
        {Value = "locked", Label = "Locked", Disabled = true},
    },
    Callback = function(value) print(value) end,
})
mode:GetValue()
mode:SetValue("fast")
mode:SetOptions({"One", "Two"})
```

The returned handle exposes `GetValue`, `SetValue`, `SetOptions`, `SetTitle`, `SetVisible`, `SetEnabled`, `SetDependencies`, `SetDependency`, `OnChanged`, and `Destroy`.

## DataTable

`AddTable` / `AddDataTable` accepts string columns or descriptors `{Name, Key, Title, Width, Sortable, Render}`. Rows remain arrays aligned with column order. Built-in behavior includes column sorting, case-insensitive filtering, pagination, optional row selection, multi-selection, loading state, and a string-returning cell formatter.

```lua
local tableView = Section:AddDataTable({
    Title = "Players",
    Columns = {
        {Name = "Player", Key = "player", Width = 2},
        {Name = "Score", Key = "score", Sortable = true},
    },
    Rows = {{"Aster", 120}, {"Mira", 95}},
    PageSize = 10,
    Searchable = true,
    Selectable = true,
    MultiSelect = false,
    Callback = function(selectedRows, sourceIndex, rowValues) end,
})
tableView:SetSort("Score", false)
tableView:SetSearch("aster")
tableView:SetPage(1)
tableView:SetLoading(false)
local selected = tableView:GetSelectedRows()
```

Methods: `SetRows`, `UpdateRow`, `GetRows`, `SetSearch`, `SetPage`, `SetLoading`, `SetVisible`, `SetTitle`, `SetSort`, `GetSelectedRows`, `ClearSelection`, `SetEnabled`, and `Destroy`. This release redraws the visible page when sorting/filtering or updating data; it does not implement virtual scrolling or a per-cell diff renderer.

## Configuration Manager extensions

Existing methods remain available. New methods:

- `Export(name)` returns `success, json`.
- `Import(name, json, overwrite?)` validates the schema/appearance shape and writes the named profile. Existing profiles are protected unless `overwrite == true`.
- `Duplicate(sourceName, targetName, overwrite?)` copies a profile through the active adapter.
- `GetAutoload()` returns `success, profileNameOrNil`.

`Window:CreateConfigPanel(section, manager, config)` now creates a profile list, profile/target inputs, overwrite toggle, save/load/delete/rename/duplicate/autoload/default controls, and JSON import/export editor. Adapter limitations remain visible as operation errors.

## Theme Editor and semantic color tokens

`Window:CreateThemeManager(section, config)` now provides preset selection, live editing for Accent/Background/Field/Text/Muted, JSON import/export, and reset. The palette additionally exposes semantic tokens: `Surface`, `SurfaceSecondary`, `SurfaceElevated`, `Border`, `Divider`, `TextSecondary`, `AccentHover`, `AccentPressed`, `Selected`, `Focus`, `Disabled`, `Success`, `Warning`, `Error`, and `Info`. All tokens are Color3 values; omitted tokens derive from the active default palette. The existing six tokens remain valid.

## Capability status

`KrynoxUI:GetCapabilities()` retains the feature group arrays and adds `Status = {Complete, Partial, Experimental, Unavailable}`. Status is intentionally conservative. In particular, DataTable, ThemeEditor, ConfigPanel, PlayerList, Watermark, and CodeViewer are marked Partial; virtualized tables, syntax highlighting, gamepad navigation, and nested context menus are marked Unavailable.

## Built-in icon catalog

The built-in glyph catalog includes: `activity`, `alert`, `alert-circle`, `arrow-left`, `arrow-right`, `check`, `chevron-down`, `chevron-left`, `chevron-right`, `chevron-up`, `clock`, `code`, `copy`, `crosshair`, `database`, `download`, `external-link`, `file`, `filter`, `folder`, `globe`, `grid`, `heart`, `help-circle`, `home`, `house`, `image`, `info`, `keyboard`, `layout`, `list`, `lock`, `menu`, `monitor`, `moon`, `next`, `palette`, `pause`, `play`, `refresh`, `search`, `settings`, `shield`, `sliders`, `star`, `table`, `terminal`, `toggle-left`, `toggle-right`, `trash`, `unlock`, `user`, `users`, `warning`, and `zap`. These are local text glyphs; custom mappings can be added with `RegisterIcon`.

## 0.18.1 redesign API

- `Window:OnDestroy(callback)` / `OnUnloaded(callback)` returns a disconnectable one-shot destroy subscription. Hiding the window does not invoke it.
- `Window:AddTab({Name, Columns = 2, ColumnRatio = 0.56})` opts into two-column sections; narrow content automatically stacks sections.
- `Tab:AddSection({Title, Column = 1 or 2})` chooses a column; omission alternates.
- See `../examples/Dashboard.lua` for the redesigned dashboard.


## 0.19.0-rc.2 additions

- `Section:AddStepper(config)` uses NumberInput options, including Title, Flag, Min, Max, Step, Default and Callback; returns a standard numeric handle. `CommitOnBlur=true` by default for stepper, false by default for ordinary Input/NumberInput.
- `Tab:SetColumns(columns, ratio?)`: 1 or 2; optional ratio in [0.4,0.6]. Narrow windows automatically fall back to one column.
- `Section:SetColumn(column)`: move a top-level section to column 1 or 2.
- `Tab:SetDescription(text)`: updates the page subtitle and navigation search metadata.
- `dropdown:SetDisabledOptions(values)`: array of strings or string-to-boolean map. Selected disabled values are removed; single-select falls back to first enabled option or nil. `GetDisabledOptions()` returns disabled names in option order.
- `Window:Notify({Mode="Status", Content="...", Duration=3})`: footer feedback when the footer exists and no action buttons are requested; otherwise regular toast. Duration 0 persists. Returns a dismissible handle. `Window:GetStatus()` returns the footer text or nil.
- Starter factory takes `(KrynoxUI, config?)`, allowing override of window title, ID, theme and size.

## Branding and floating launcher (rc.5)
- `KrynoxUI.Brand.Name`, `KrynoxUI.Brand.LogoURL`
- `KrynoxUI:ResolveBrandLogo()` returns a custom image URI or nil and an error. It performs PNG retrieval and local image registration only; automatic loading is enabled by default on supported runtimes.
- `Window({Logo = "rbxassetid://...", UseBrandLogo = false})`
- `Window:SetLogo(uriOrNil)` / `Window:GetLogo()`

### Floating launcher options
- `UseBrandLogo`: defaults to `true`; set `false` to disable automatic logo loading. A valid explicit `Logo` takes precedence.
- `RestoreDraggable`: defaults to `true`; set `false` for a fixed launcher.
- `RestoreButtonSize`: default 54 px; numeric sizes clamped to 40–80 px and rounded; invalid values fall back to 54. A tiny viewport can reduce actual display size.
- Click/tap restores; movement of at least 7 px cancels the click and moves the launcher when enabled. Position is per-window session state. Keyboard/gamepad restore is retained.
- `Window:SetLogo` updates both header and launcher; a native fallback is shown until the relevant image loads.
