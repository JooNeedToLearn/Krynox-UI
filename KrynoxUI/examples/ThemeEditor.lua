local KrynoxUI = require(game:GetService("ReplicatedStorage"):WaitForChild("KrynoxUI"))
local Window = KrynoxUI:CreateWindow({Id = "Krynox.ThemeEditor", Title = "Theme Editor", Theme = "Krynox"})
local Tab = Window:CreateTab({Name = "Appearance", Icon = "palette"})
local EditorSection = Tab:CreateSection("Live theme")
local manager = Window:CreateThemeManager(EditorSection, {Scope = "Window"})
EditorSection:AddButton({Title = "Export current theme", Callback = function()
    print(manager:Export())
end})
return Window
