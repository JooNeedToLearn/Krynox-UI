local KrynoxUI = require(game:GetService("ReplicatedStorage"):WaitForChild("KrynoxUI"))
local window = KrynoxUI:CreateWindow({Id = "Krynox.Profiles", Title = "Profiles", Theme = "Krynox"})
local section = window:CreateTab({Name = "Profiles", Icon = "folder"}):CreateSection("Saved settings")
section:CreateSlider({Name = "Text size", Flag = "fontSize", Min = 12, Max = 24, Default = 16})
section:CreateToggle({Name = "Compact mode", Flag = "compact", Default = false})
local adapter = KrynoxUI.CreateMemoryAdapter()
local profiles = KrynoxUI:CreateConfigManager(window, adapter)
window:CreateConfigPanel(section, profiles)
return window
