local KrynoxUI = require(game:GetService("ReplicatedStorage"):WaitForChild("KrynoxUI"))
local Window = KrynoxUI:Window({Title = "Dependencies Demo"})
local Tab = Window:AddTab({Name = "Main"})
local Section = Tab:AddSection("Conditional controls")

local enabled = Section:AddToggle({Title = "Enable advanced controls", Default = false})
local mode = Section:AddDropdown({Title = "Mode", Options = {"Basic", "Advanced"}, Default = "Basic"})
local advanced = Section:AddSlider({Title = "Advanced amount", Min = 0, Max = 100, Default = 25})
advanced:SetDependencies({
    {Control = enabled, Value = true},
    {Control = mode, Value = "Advanced"},
}, "All")

local either = Section:AddCheckbox({Title = "Show when enabled OR advanced mode", Default = false})
either:SetDependencies({
    {Control = enabled, Value = true},
    {Control = mode, Value = "Advanced"},
}, "Any")

return Window
