-- KrynoxUI 0.18.1-rc.1 | Dashboard example for your own Roblox experience.
-- Store the revised library as a ModuleScript named KrynoxUI in ReplicatedStorage.
-- Run this example as a LocalScript under StarterPlayerScripts.
local KrynoxUI = require(game:GetService("ReplicatedStorage"):WaitForChild("KrynoxUI"))

local Window = KrynoxUI:Window({
    Id = "KrynoxDashboardExample",
    Title = "Krynox Hub",
    Subtitle = "Interface showcase",
    Theme = "Krynox",
    Size = UDim2.fromOffset(1120, 660),
    Searchable = true,
    Draggable = true,
    Resizable = true,
    Footer = "KRYNOX UI  /  " .. KrynoxUI:GetVersion(),
    MinimizeKey = Enum.KeyCode.RightShift,
})

-- Optional two-column layout; collapses to one column on narrow windows.
local Home = Window:AddTab({Name = "Home", Icon = "home", Columns = 2, ColumnRatio = 0.56,
    Description = "Your client-side interface workspace."})
local ControlsTab = Window:AddTab({Name = "Controls", Icon = "sliders", Columns = 2})
local Keybinds = Window:AddTab({Name = "Keybinds", Icon = "keyboard"})
local Settings = Window:BuildSettingsTab({Name = "Settings", Icon = "settings"})

local Welcome = Home:AddSection({Title = "Overview", Column = 1})
Welcome:AddCard({Title = "Welcome to Krynox Hub", Content = "A reusable, red-accented interface library. Create your own tabs, panels, controls and callbacks."})
Welcome:AddStat({Title = "Library version", Value = KrynoxUI:GetVersion(), Delta = "Local library"})
Welcome:AddButton({Title = "Open controls", Callback = function() ControlsTab:Select() end})

local Activity = Home:AddSection({Title = "Activity & status", Column = 1})
local state = Activity:AddParagraph({Title = "Interface status", Content = "Window initialized."})
Activity:AddButton({Title = "Refresh status", Callback = function()
    state:SetContent(string.format("%d tabs • %d controls registered", #Window:GetTabs(), #Window:GetControls(true)))
end})

local Quick = Home:AddSection({Title = "Quick actions", Column = 2})
Quick:AddButton({Title = "Search controls", Callback = function() Window:OpenSearch() end})
Quick:AddButton({Title = "Command palette", Callback = function() Window:OpenCommandPalette() end})
Quick:AddButton({Title = "Test notification", Callback = function()
    Window:Notify({Title = "Krynox Hub", Content = "Notification preview.", Type = "Success", Duration = 3})
end})
Quick:AddButton({Title = "Center window", Callback = function() Window:Center() end})

local Shortcuts = Home:AddSection({Title = "Shortcuts", Column = 2})
Shortcuts:AddLabel({Title = "Right Shift  •  Toggle window"})
Shortcuts:AddLabel({Title = "Ctrl + K  •  Search controls"})
Shortcuts:AddLabel({Title = "Ctrl + Shift + P  •  Commands"})

local General = ControlsTab:AddSection({Title = "General controls", Column = 1})
local Enabled = General:AddToggle({Title = "Enable preview", Default = false, Flag = "Demo.Enabled", Callback = function(value)
    state:SetContent(value and "Preview enabled." or "Preview disabled.")
end})
General:AddCheckbox({Title = "Show details", Default = true, Flag = "Demo.Details"})
General:AddSlider({Title = "Intensity", Min = 0, Max = 100, Step = 1, Default = 40, Flag = "Demo.Intensity"})
General:AddDropdown({Title = "Mode", Options = {"Standard", "Compact", "Detailed"}, Default = "Standard", Flag = "Demo.Mode"})
General:AddButton({Title = "Reset preview", Callback = function() Enabled:SetValue(false) end})

local Appearance = ControlsTab:AddSection({Title = "Appearance", Column = 2})
Appearance:AddColorPicker({Title = "Accent", Default = Color3.fromRGB(245, 36, 61), Callback = function(color) Window:SetAccent(color) end})
Appearance:AddSlider({Title = "Transparency", Min = 0, Max = 0.7, Step = 0.05, Default = 0, Callback = function(value) Window:SetTransparency(value) end})
Appearance:AddButton({Title = "Reset Krynox theme", Callback = function() Window:SetTheme("Krynox") end})

local Bindings = Keybinds:AddSection("Interface shortcuts")
Bindings:AddKeybind({Title = "Preview notification", Default = "J", Mode = "Press", OnPressed = function()
    Window:Notify({Title = "Keybind", Content = "Preview shortcut pressed.", Duration = 2})
end})
local overlay = Window:CreateKeybindList({Title = "KRYNOX / KEYBINDS", Position = "TopRight", Visible = false})
Bindings:AddToggle({Title = "Show keybind list", Default = false, Callback = function(value) overlay:SetVisible(value) end})
local Tools = Settings:AddSection("Window management")
Tools:AddButton({Title = "Destroy interface", Callback = function() Window:Destroy() end})
Window:OnDestroy(function() print("[Krynox] Interface released") end)
Window:RegisterCommand({Id = "krynox.home", Name = "Open Home", Callback = function() Home:Select() end})
Home:Select()
return Window
