local KrynoxUI = require(game:GetService("ReplicatedStorage"):WaitForChild("KrynoxUI"))
local Window = KrynoxUI:Window({Title = "Layout Demo", Size = UDim2.fromOffset(780, 540)})
local Tab = Window:AddTab({Name = "Layout"})
local Section = Tab:AddSection("Containers")

local group = Section:AddGroupbox({Title = "Groupbox"})
group:AddToggle({Title = "Inside group", Default = true})
group:AddNumberInput({Title = "Group number", Min = 0, Max = 10, Default = 5})

local tabs = Section:AddTabbox({Title = "Subtabs"})
local first = tabs:AddTab("First")
first:AddButton({Title = "First page button", Callback = function() print("First") end})
local second = tabs:AddTab("Second")
second:AddCheckbox({Title = "Second page checkbox", Default = true})

local row = Section:AddHStack({Title = "Horizontal actions", Gap = 8})
row:AddButton({Title = "Left", Callback = function() print("Left") end})
row:AddButton({Title = "Right", Callback = function() print("Right") end})

local grid = Section:AddGrid({Title = "Grid", Columns = 2, CellHeight = 90})
grid:AddCard({Title = "Card A", Content = "Grid cell A"})
grid:AddCard({Title = "Card B", Content = "Grid cell B"})

return Window
