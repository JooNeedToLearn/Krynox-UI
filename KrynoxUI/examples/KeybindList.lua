local ui = require(game:GetService("ReplicatedStorage"):WaitForChild("KrynoxUI"))
local w = ui:CreateWindow({Id = "Krynox.Bindings", Title = "Pintasan", ConflictPolicy = "Reject"})
local s = w:CreateTab({Name = "Pintasan"}):CreateSection("Kontrol")
local overlay = w:CreateKeybindList({Title = "Pintasan aktif", Key = "K", OnlyActive = true, Position = "TopRight"})
s:CreateToggle({Name = "Mode baca", Flag = "reading", Keybind = {Default = "R", Flag = "readingKey"}})
s:CreateKeybind({Name = "Tahan untuk pratinjau", Default = "MouseButton2", Mode = "Hold",
    OnPressed = function() print("Pratinjau dimulai") end, OnReleased = function() print("Pratinjau selesai") end})
s:CreateKeybind({Name = "Pusatkan jendela", Default = "C", Mode = "Press", OnPressed = function() w:Center() end})
s:CreateKeybind({Name = "Status tetap", Default = "F8", Mode = "Always"})
s:CreateToggle({Name = "Hanya yang aktif", Default = true, Callback = function(on) overlay:SetOnlyActive(on) end})
return w
