-- ModuleScript. Call the returned function from a LocalScript.
return function(KrynoxUI)
    local window = KrynoxUI:CreateWindow({
        Id = "Krynox.Settings", Title = "Pengaturan", Theme = "Krynox", ParentMode = "Auto", ConflictPolicy = "Reject",
    })
    local tab = window:CreateTab({Name = "Tampilan", Icon = "home"})
    local section = tab:CreateSection("Preferensi")
    local controls = {}
    controls.Watermark = section:CreateToggle({Name = "Tampilkan watermark", Flag = "watermark", Default = true})
    local watermark = window:CreateWatermark({Text = "KrynoxUI"})
    controls.Watermark:OnChanged(function(visible) watermark:SetVisible(visible) end)
    return {Window = window, Controls = controls, Destroy = function() window:Destroy() end}
end
