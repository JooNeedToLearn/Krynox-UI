local ui = require(game:GetService("ReplicatedStorage"):WaitForChild("KrynoxUI"))
local window = ui:CreateWindow({Id = "Krynox.Notifications", Title = "Pesan"})
window:SetNotificationPosition("BottomRight")
local section = window:CreateTab({Name = "Pesan"}):CreateSection("Antrean")
section:CreateButton({Name = "Kirim empat notifikasi", Callback = function()
    for _, kind in ipairs({"Info", "Success", "Warning", "Error"}) do
        window:Notify({Title = kind, Type = kind, Content = "Contoh tampilan pesan.", Duration = 5})
    end
end})
section:CreateButton({Name = "Pesan dengan tindakan", Callback = function()
    window:Notify({Title = "Preferensi", Content = "Kembalikan jendela ke tengah?", Duration = 0,
        Actions = {{Title = "Pusatkan", Callback = function() window:Center() end}}})
end})
return window
