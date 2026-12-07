local KrynoxUI = require(game:GetService("ReplicatedStorage"):WaitForChild("KrynoxUI"))
local Window = KrynoxUI:CreateWindow({Id = "Krynox.DataTable", Title = "DataTable", Theme = "Krynox"})
local Section = Window:CreateTab({Name = "Records", Icon = "table"}):CreateSection("Session records")
local records = Section:AddDataTable({
    Title = "Request log",
    Columns = {
        {Name = "Endpoint", Key = "endpoint", Width = 2},
        {Name = "Status", Key = "status"},
        {Name = "Latency", Key = "latency"},
    },
    Rows = {
        {"/v1/profile", "200", 34},
        {"/v1/config", "304", 12},
        {"/v1/session", "500", 81},
        {"/v1/assets", "200", 22},
    },
    PageSize = 3,
    Searchable = true,
    Selectable = true,
    MultiSelect = true,
    Callback = function(selectedRows)
        print("Selected rows:", #selectedRows)
    end,
})
Section:AddButton({Title = "Sort latency descending", Callback = function() records:SetSort("Latency", false) end})
Section:AddButton({Title = "Clear table filter", Callback = function() records:SetSearch("") end})
return Window
