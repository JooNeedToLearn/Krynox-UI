local KrynoxUI = require(game:GetService("ReplicatedStorage"):WaitForChild("KrynoxUI"))
local Window = KrynoxUI:CreateWindow({Id = "Krynox.Commands", Title = "Command Palette", Theme = "Krynox", ParentMode = "Auto"})
local Section = Window:CreateTab({Name = "Interface", Icon = "monitor"}):CreateSection("Actions")
local watermark = Window:CreateWatermark({Text = "KrynoxUI", Visible = true})
local enabled = Section:AddToggle({Title = "Watermark", Default = true, Callback = function(value) watermark:SetVisible(value) end})

Window:RegisterCommand({
    Id = "watermark.toggle",
    Name = "Toggle Watermark",
    Description = "Show or hide the status watermark",
    Category = "Interface",
    Icon = "monitor",
    Shortcut = "Ctrl+Alt+W",
    Callback = function() enabled:SetValue(not enabled:GetValue()) end,
})

Window:RegisterCommand({
    Id = "window.center",
    Name = "Center Window",
    Description = "Move the main panel to the center of the viewport",
    Category = "Window",
    Icon = "crosshair",
    Callback = function() Window:Center() end,
})

Section:AddButton({Title = "Open command palette", Callback = function() Window:OpenCommandPalette() end})
return Window
