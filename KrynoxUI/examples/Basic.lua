local ui = require(game:GetService("ReplicatedStorage"):WaitForChild("KrynoxUI"))
local window = ui:CreateWindow({Id = "Krynox.Basic", Title = "Preferensi", Theme = "Krynox"})
local section = window:CreateTab({Name = "Tampilan", Icon = "house"}):CreateSection("Antarmuka")
section:CreateToggle({Name = "Animasi", Default = true, Callback = function(on) ui:SetAnimations(on) end})
section:CreateButton({Name = "Uji notifikasi", Callback = function()
    window:Notify({Type = "Info", Title = "Preferensi", Content = "Notifikasi aktif."})
end})
return window
