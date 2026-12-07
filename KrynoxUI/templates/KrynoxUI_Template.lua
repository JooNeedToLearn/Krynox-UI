-- KrynoxUI 0.19.0-rc.3 / reusable starter template
-- Use in a LocalScript with the KrynoxUI ModuleScript in ReplicatedStorage.
-- This template uses local UI state only. No gameplay logic.
return function(KrynoxUI, config)
    local options = {
        Id = "Krynox.Template",
        Title = "KRYNOX UI",
        UseBrandLogo = false, -- opt in to official PNG where a custom asset loader is available
        Subtitle = "Interface library",
        Theme = "Obsidian",
        ParentMode = "PlayerGui",
        Size = UDim2.fromOffset(800, 490),
        Searchable = true,
        Resizable = true,
        Draggable = true,
        Footer = "Krynox UI",
        QuickTools = true,
    }
    for key,value in pairs(config or {}) do options[key]=value end
    local Window = KrynoxUI:Window(options)
    local Main = Window:AddTab({Name = "Main", Icon = "home", Columns = 2,
        Description = "Configure your workspace."})
    local General = Main:AddSection({Title = "General", Icon = "sliders", Column = 1, Collapsible = true})
    local Options = Main:AddSection({Title = "Options", Icon = "layers", Column = 2, Collapsible = true})
    local Controls = {}
    Controls.Enabled = General:AddToggle({Title = "Enabled", Flag = "enabled", Default = false,
        Callback = function(value) Window:SetStatus(value and "Enabled" or "Disabled") end})
    Controls.Intensity = General:AddSlider({Title = "Intensity", Flag = "intensity", Min = 0, Max = 100, Default = 50,
        Callback = function(value) Window:SetStatus("Intensity: " .. value) end})
    Controls.Preset = Options:AddDropdown({Title = "Preset", Flag = "preset", Options = {"Default", "Compact", "Comfort"}, Default = "Default"})
    Options:AddButton({Title = "Apply", Primary = true, Callback = function() Window:SetStatus("Settings applied") end})
    Controls.Count = Options:AddStepper({Title="Quantity",Flag="quantity",Min=0,Max=10,Step=1,Default=1})
    local Settings = Window:AddTab({Name = "Settings", Icon = "settings", Columns = 1})
    local Layout = Settings:AddSection({Title = "Window", Icon = "monitor"})
    Layout:AddButton({Title = "Center window", Callback = function() Window:Center() end})
    Layout:AddButton({Title = "Unload UI", Callback = function() Window:Destroy() end})
    Window:SetStatus("Ready")
    return {Window = Window, Controls = Controls, Destroy = function() Window:Destroy() end}
end
