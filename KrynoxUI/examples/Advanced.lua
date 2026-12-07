local ui = require(game:GetService("ReplicatedStorage"):WaitForChild("KrynoxUI"))
local w = ui:CreateWindow({Id = "Krynox.Advanced", Title = "Ruang kerja", Subtitle = "Tampilan dan pintasan",
    HeaderActions = {{Title = "Tentang", Callback = function() print(ui:GetVersion()) end}}})
local group = w:AddTabSection("Ruang kerja")
local home = group:CreateTab({Name = "Ringkasan", Icon = "home", Badge = "2"})
local general = home:CreateSection("Aktivitas")
general:CreateRichText({Name = "Status", Text = "Sinkronisasi <b>siap</b>."})
local loading = general:CreateLoadingIndicator({Name = "Sinkronisasi", Default = false})
general:CreateToggle({Name = "Tampilkan aktivitas", Keybind = "T", Callback = function(v) loading:SetValue(v) end})
general:CreateSearchBar({Name = "Filter tab", Placeholder = "Nama tab", Callback = function(query) w:FilterTabs(query) end})
local appearance = group:CreateTab({Name = "Tampilan", Description = "Warna dan ukuran"})
w:CreateThemeManager(appearance:CreateSection("Tema"))
return w
