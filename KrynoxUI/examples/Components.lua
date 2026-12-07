local KrynoxUI = require(game:GetService("ReplicatedStorage"):WaitForChild("KrynoxUI"))
local Window = KrynoxUI:Window({Title = "KrynoxUI Feature Gallery", Subtitle = "Controls and widgets", Size = UDim2.fromOffset(860, 620)})

local Main = Window:AddTab({Name = "Controls", Icon = "home"})
local Basic = Main:AddSection("Standard controls")
Basic:AddButton({Title = "Button", Callback = function() print("Activated") end})
Basic:AddToggle({Title = "Toggle", Default = true})
Basic:AddCheckbox({Title = "Checkbox", Default = false})
Basic:AddInput({Title = "Input", Default = "Text"})
Basic:AddTextArea({Title = "Multiline text", Default = "Line one\nLine two", Height = 90})
Basic:AddNumberInput({Title = "Number", Min = 0, Max = 100, Step = 5, Default = 25})
Basic:AddSlider({Title = "Slider", Min = 0, Max = 100, Default = 50})
Basic:AddRangeSlider({Title = "Range slider", Min = 0, Max = 100, Default = {20, 75}})
Basic:AddDropdown({Title = "Dropdown", Options = {"One", "Two", "Three"}, Default = "One"})
Basic:AddMultiDropdown({Title = "Multi dropdown", Options = {"Red", "Green", "Blue"}, Default = {"Red", "Blue"}})
Basic:AddCopyButton({Title = "Copy example", Text = "Copied from KrynoxUI"})
Basic:AddRadioGroup({Title = "Radio group", Options = {"Left", "Center", "Right"}, Default = "Center", Layout = "Horizontal"})
Basic:AddKeybind({Title = "Keybind", Default = "Q", Mode = "Press", OnPressed = function(key) print("Key:", key) end})
Basic:AddKeybind({Title = "Hold keybind", Default = "LeftShift", Mode = "Hold", OnPressed = function(key) print("Down:", key.Name) end, OnReleased = function(key) print("Up:", key.Name) end})
Basic:AddColorPicker({Title = "Color", Default = Color3.fromRGB(180, 140, 255)})

local Display = Main:AddSection("Display widgets")
Display:AddParagraph({Title = "Paragraph", Content = "A paragraph with supporting content."})
Display:AddLabel({Title = "Label text"})
Display:AddDivider({})
Display:AddSpacer({Size = 10})
Display:AddProgressBar({Title = "Progress", Min = 0, Max = 100, Default = 63})
Display:AddTag({Title = "BETA"})
Display:AddStat({Title = "Requests", Value = "1,284", Delta = "+12%"})
Display:AddCard({Title = "Information card", Content = "Cards can display a heading and supporting text."})
Display:AddTable({Title = "Data table", Columns = {"Name", "Status"}, Rows = {{"Alpha", "Ready"}, {"Beta", "Pending"}}})

local Advanced = Main:AddSection("Advanced widgets")
Advanced:AddTooltip({Title = "What is this?", Text = "Tooltip content shown on hover or activation."})
Advanced:AddContextMenu({Title = "Actions", Options = {
    {Title = "Print one", Callback = function() print("One") end},
    {Title = "Print two", Callback = function() print("Two") end},
    {Title = "Disabled action", Disabled = true},
}})
Advanced:AddCode({Title = "Code viewer", Code = "local value = 42\nprint(value)", ShowLineNumbers = true, Height = 110})
Advanced:AddImage({Title = "Image preview", Image = "rbxasset://textures/ui/GuiImagePlaceholder.png", Height = 100})
Advanced:AddPlayerList({Title = "Players", Height = 120, Callback = function(player) print(player.Name) end})

Advanced:AddInfoIcon({Title = "Help", Text = "Component information"})
Advanced:AddVideo({Title = "Video", AutoPlay = false})
Advanced:AddViewport({Title = "Model preview"})

return Window
